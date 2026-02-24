import 'package:cloud_firestore/cloud_firestore.dart';

class LeaderboardService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const int TOP_STUDENTS_LIMIT = 30;

  // Collection references
  final CollectionReference _trackingCollection = FirebaseFirestore.instance.collection('tracking');
  final CollectionReference _usersCollection = FirebaseFirestore.instance.collection('users');
  final CollectionReference _leaderboardsCollection = FirebaseFirestore.instance.collection('leaderboards');

  // Get the start date of the current bi-weekly period
  DateTime getCurrentBiWeeklyStart() {
    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    final dayOfMonth = now.day;
    
    // Calculate which bi-weekly period we're in (1-15 or 16-end of month)
    if (dayOfMonth <= 15) {
      return DateTime(now.year, now.month, 1);
    } else {
      return DateTime(now.year, now.month, 16);
    }
  }

  // Get the end date of the current bi-weekly period
  DateTime getCurrentBiWeeklyEnd() {
    final start = getCurrentBiWeeklyStart();
    if (start.day == 1) {
      return DateTime(start.year, start.month, 15, 23, 59, 59);
    } else {
      // Get last day of month
      final lastDay = DateTime(start.year, start.month + 1, 0);
      return DateTime(start.year, start.month, lastDay.day, 23, 59, 59);
    }
  }

  // Get the bi-weekly period ID (format: YYYY-MM-DD_type)
  String getBiWeeklyPeriodId({bool showKm = true}) {
    final start = getCurrentBiWeeklyStart();
    return '${start.toIso8601String()}_${showKm ? 'distance' : 'time'}';
  }

  Future<void> updateLeaderboard(String studentId, double distance, int duration, {bool showKm = true}) async {
    try {
      final periodId = getBiWeeklyPeriodId(showKm: showKm);
      final startDate = getCurrentBiWeeklyStart();
      final endDate = getCurrentBiWeeklyEnd();

      // Get user data
      final userDoc = await _usersCollection
          .where('studentId', isEqualTo: studentId)
          .get();

      if (userDoc.docs.isEmpty) {
        print('User not found for studentId: $studentId');
        return;
      }

      final userData = userDoc.docs.first.data() as Map<String, dynamic>;
      
      // Update or create leaderboard entry
      await _leaderboardsCollection.doc(periodId).set({
        'startDate': startDate,
        'endDate': endDate,
        'type': showKm ? 'distance' : 'time',
        'entries': FieldValue.arrayUnion([{
          'studentId': studentId,
          'name': userData['name'] ?? 'Unknown User',
          'course': userData['course'] ?? 'Unknown Course',
          'totalDistance': distance,
          'totalTime': duration,
          'lastUpdated': DateTime.now(),
        }])
      }, SetOptions(merge: true));
    } catch (e) {
      print('Error updating leaderboard: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getLeaderboardData({bool showKm = true}) async {
    try {
      final startDate = getCurrentBiWeeklyStart();
      final endDate = getCurrentBiWeeklyEnd();

      // Get tracking data for current bi-weekly period
      final trackingSnapshot = await _trackingCollection
          .where('startTime', isGreaterThanOrEqualTo: startDate)
          .where('startTime', isLessThanOrEqualTo: endDate)
          .get();
      
      // Group data by studentId
      Map<String, Map<String, dynamic>> studentData = {};
      
      for (var doc in trackingSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final studentId = data['studentId'] as String;
        
        if (!studentData.containsKey(studentId)) {
          // Get user details
          final userDoc = await _usersCollection
              .where('studentId', isEqualTo: studentId)
              .get();
          
          if (userDoc.docs.isNotEmpty) {
            final userData = userDoc.docs.first.data() as Map<String, dynamic>;
            studentData[studentId] = {
              'name': userData['name'] ?? 'Unknown User',
              'course': userData['course'] ?? 'Unknown Course',
              'totalDistance': 0.0,
              'totalTime': 0,
              'studentId': studentId,
            };
          } else {
            print('Warning: User data not found for studentId: $studentId');
          }
        }

        if (studentData.containsKey(studentId)) {
          studentData[studentId]!['totalDistance'] += data['distance'] ?? 0.0;
          studentData[studentId]!['totalTime'] += data['duration'] ?? 0;
        }
      }

      // Convert to list and sort
      List<Map<String, dynamic>> sortedData = studentData.values.toList();
      sortedData.sort((a, b) => showKm 
          ? (b['totalDistance'] as double).compareTo(a['totalDistance'] as double)
          : (b['totalTime'] as int).compareTo(a['totalTime'] as int));

      // Return only top 30
      return sortedData.take(TOP_STUDENTS_LIMIT).toList();
    } catch (e) {
      print('Error getting leaderboard data: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getTopThree({bool showKm = true}) async {
    try {
      final allData = await getLeaderboardData(showKm: showKm);
      return allData.take(3).toList();
    } catch (e) {
      print('Error getting top three: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getUserRank(String studentId, {bool showKm = true}) async {
    try {
      final allData = await getLeaderboardData(showKm: showKm);
      final userIndex = allData.indexWhere((data) => data['studentId'] == studentId);
      
      if (userIndex == -1) return null;
      
      return {
        'rank': userIndex + 1,
        'data': allData[userIndex],
      };
    } catch (e) {
      print('Error getting user rank: $e');
      rethrow;
    }
  }

  // Get historical leaderboard data for a specific bi-weekly period
  Future<List<Map<String, dynamic>>> getHistoricalLeaderboard({
    required DateTime startDate,
    required DateTime endDate,
    bool showKm = true,
  }) async {
    try {
      final query = await _trackingCollection
          .where('startTime', isGreaterThanOrEqualTo: startDate)
          .where('startTime', isLessThanOrEqualTo: endDate)
          .get();

      // Group by studentId and sum up totals
      Map<String, Map<String, dynamic>> studentTotals = {};
      
      for (var doc in query.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final studentId = data['studentId'] as String;
        
        if (!studentTotals.containsKey(studentId)) {
          // Get user details
          final userDoc = await _usersCollection
              .where('studentId', isEqualTo: studentId)
              .get();
          
          if (userDoc.docs.isNotEmpty) {
            final userData = userDoc.docs.first.data() as Map<String, dynamic>;
            studentTotals[studentId] = {
              'studentId': studentId,
              'name': userData['name'] ?? 'Unknown User',
              'course': userData['course'] ?? 'Unknown Course',
              'totalDistance': 0.0,
              'totalTime': 0,
            };
          } else {
            print('Warning: User data not found for studentId: $studentId');
          }
        }

        if (studentTotals.containsKey(studentId)) {
          studentTotals[studentId]!['totalDistance'] += data['distance'] ?? 0.0;
          studentTotals[studentId]!['totalTime'] += data['duration'] ?? 0;
        }
      }

      // Convert to list and sort
      List<Map<String, dynamic>> sortedData = studentTotals.values.toList();
      sortedData.sort((a, b) => showKm 
          ? (b['totalDistance'] as double).compareTo(a['totalDistance'] as double)
          : (b['totalTime'] as int).compareTo(a['totalTime'] as int));

      // Return only top 30
      return sortedData.take(TOP_STUDENTS_LIMIT).toList();
    } catch (e) {
      print('Error getting historical leaderboard: $e');
      rethrow;
    }
  }

  // Get all bi-weekly periods for the current year
  Future<List<Map<String, dynamic>>> getBiWeeklyPeriods() async {
    final now = DateTime.now();
    final periods = <Map<String, dynamic>>[];
    
    for (int month = 1; month <= 12; month++) {
      // First period (1-15)
      periods.add({
        'startDate': DateTime(now.year, month, 1),
        'endDate': DateTime(now.year, month, 15, 23, 59, 59),
        'label': '${month.toString().padLeft(2, '0')}/01-${month.toString().padLeft(2, '0')}/15'
      });
      
      // Second period (16-end of month)
      final lastDay = DateTime(now.year, month + 1, 0);
      periods.add({
        'startDate': DateTime(now.year, month, 16),
        'endDate': DateTime(now.year, month, lastDay.day, 23, 59, 59),
        'label': '${month.toString().padLeft(2, '0')}/16-${month.toString().padLeft(2, '0')}/${lastDay.day}'
      });
    }
    
    return periods;
  }

  Future<void> updateMonthlyLeaderboard() async {
    final now = DateTime.now();
    final monthKey = "${now.year}-${now.month.toString().padLeft(2, '0')}";
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    final activitiesSnapshot = await _trackingCollection
        .where('startTime', isGreaterThanOrEqualTo: startOfMonth)
        .where('startTime', isLessThanOrEqualTo: endOfMonth)
        .get();
    final Map<String, Map<String, dynamic>> studentStats = {};
    for (var doc in activitiesSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final studentId = data['studentId'] as String?;
      if (studentId == null) continue;
      final distance = (data['distance'] ?? 0).toDouble();
      final duration = (data['duration'] ?? 0) as int;
      final points = (data['pointsEarned'] ?? 0) as int;
      if (!studentStats.containsKey(studentId)) {
        studentStats[studentId] = {
          'studentId': studentId,
          'totalDistance': 0.0,
          'totalDuration': 0,
          'points': 0,
        };
      }
      studentStats[studentId]!['totalDistance'] += distance;
      studentStats[studentId]!['totalDuration'] += duration;
      studentStats[studentId]!['points'] += points;
    }
    // Optionally fetch student names from users collection
    final usersSnapshot = await _firestore.collection('users').get();
    final userMap = <String, String>{};
    for (var doc in usersSnapshot.docs) {
      final data = doc.data();
      final sid = data['studentId'];
      final name = data['name'];
      if (sid != null && name != null) {
        userMap[sid] = name;
      }
    }
    for (var stats in studentStats.values) {
      Map<String, dynamic>? map;
      map = stats.cast<String, dynamic>();
          String sid = '';
      if (map != null && map['studentId'] is String) {
        sid = map['studentId'] as String;
        map['name'] = sid.isNotEmpty ? (userMap[sid] ?? '') : '';
      }
    }
    final entries = studentStats.values.map((stats) {
      String studentId = '';
      String name = '';
      double totalDistance = 0.0;
      int totalDuration = 0;
      int points = 0;
      Map<String, dynamic>? map;
      map = stats.cast<String, dynamic>();
          if (map != null) {
        if (map['studentId'] is String) studentId = map['studentId'] as String;
        if (map['name'] is String) name = map['name'] as String;
        if (map['totalDistance'] is double) totalDistance = map['totalDistance'] as double;
        if (map['totalDuration'] is int) totalDuration = map['totalDuration'] as int;
        if (map['points'] is int) points = map['points'] as int;
      }
      print('LEADERBOARD ENTRY: studentId=$studentId, name=$name, totalDistance=$totalDistance, totalDuration=$totalDuration, points=$points');
      return {
        'studentId': studentId,
        'name': name,
        'totalDistance': totalDistance,
        'totalDuration': totalDuration,
        'points': points,
      };
    }).toList();
    // Save distance leaderboard
    entries.sort((a, b) {
      final aDist = a['totalDistance'] ?? 0.0;
      final bDist = b['totalDistance'] ?? 0.0;
      return (bDist as double).compareTo(aDist as double);
    });
    await _firestore.collection('leaderboards').doc('$monthKey-distance').set({
      'type': 'distance',
      'startDate': startOfMonth,
      'endDate': endOfMonth,
      'entries': entries,
    });
    // Save time leaderboard
    entries.sort((a, b) {
      final aDur = a['totalDuration'] ?? 0;
      final bDur = b['totalDuration'] ?? 0;
      return (bDur as int).compareTo(aDur as int);
    });
    await _firestore.collection('leaderboards').doc('$monthKey-time').set({
      'type': 'time',
      'startDate': startOfMonth,
      'endDate': endOfMonth,
      'entries': entries,
    });
  }
} 
