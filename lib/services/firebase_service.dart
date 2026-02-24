import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/models.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // User Collection
  Future<void> createStudentUser({
    required String email,
    required String name,
    required String studentId,
    required String course,
  }) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('users').doc(user.uid).set({
        'email': email,
        'name': name,
        'role': 'student',
        'studentId': studentId,
        'course': course,
        'points': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> createAdminUser({
    required String email,
    required String name,
    required String department,
    required String position,
  }) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('users').doc(user.uid).set({
        'email': email,
        'name': name,
        'role': 'admin',
        'department': department,
        'position': position,
        'points': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<UserModel?> getUserData() async {
    final user = _auth.currentUser;
    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
    }
    return null;
  }

  Future<void> updateUserPoints(int points) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('users').doc(user.uid).update({
        'points': FieldValue.increment(points),
      });
    }
  }

  Future<void> updateUserPointsAndHistory(int points, String description) async {
    await updateUserPoints(points);
    await addPointsHistory(
      points: points,
      description: description,
      type: points > 0 ? 'earned' : 'spent',
    );
  }

  // Rewards Collection
  Future<void> createReward({
    required String name,
    required String description,
    required int pointsRequired,
    required String imageUrl,
    required String category,
  }) async {
    await _firestore.collection('rewards').add({
      'name': name,
      'description': description,
      'pointsRequired': pointsRequired,
      'imageUrl': imageUrl,
      'category': category,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<RewardModel>> getRewards() {
    return _firestore
        .collection('rewards')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => RewardModel.fromFirestore(doc))
            .toList());
  }

  // Redemptions Collection
  Future<void> createRedemption({
    required String rewardID,
    required int pointsSpent,
    required String rewardName,
    required String studentName,
    required String studentId,
    required String redemptionCode,
  }) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('redemptions').add({
        'userId': user.uid,
        'studentId': studentId,
        'studentName': studentName,
        'rewardID': rewardID,
        'rewardName': rewardName,
        'pointsSpent': pointsSpent,
        'status': 'pending',
        'redemptionCode': redemptionCode,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _firestore.collection('users').doc(user.uid).update({
        'points': FieldValue.increment(-pointsSpent),
      });
      // Decrement reward quantity
      await _firestore.collection('rewards').doc(rewardID).update({
        'quantity': FieldValue.increment(-1),
      });
      // Add to points_history immediately
      await addPointsHistory(
        points: -pointsSpent,
        description: "Redeemed reward: '$rewardName'",
        type: 'spent',
      );
    }
  }

  Future<void> updateRedemptionStatus({
    required String redemptionId,
    required String status,
  }) async {
    await _firestore.collection('redemptions').doc(redemptionId).update({
      'status': status,
      'approvedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<RedemptionModel>> getUserRedemptions() {
    final user = _auth.currentUser;
    if (user != null) {
      return _firestore
          .collection('redemptions')
          .where('userId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => RedemptionModel.fromFirestore(doc))
              .toList());
    }
    return Stream.value([]);
  }

  Stream<List<RedemptionModel>> getAllRedemptions() {
    return _firestore
        .collection('redemptions')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => RedemptionModel.fromFirestore(doc))
            .toList());
  }

  // Points History Collection
  Future<void> addPointsHistory({
    required int points,
    required String description,
    required String type, // 'earned' or 'spent'
  }) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('points_history').add({
        'userId': user.uid,
        'points': points,
        'description': description,
        'type': type,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Stream<List<PointsHistoryModel>> getPointsHistory() {
    final user = _auth.currentUser;
    if (user != null) {
      return _firestore
          .collection('points_history')
          .where('userId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => PointsHistoryModel.fromFirestore(doc))
              .toList());
    }
    return Stream.value([]);
  }

  /// ADMIN: Backfill points_history for all users' completed challenges
  Future<void> backfillPointsHistoryForCompletedChallenges() async {
    final usersSnapshot = await _firestore.collection('users').get();
    for (final userDoc in usersSnapshot.docs) {
      final userId = userDoc.id;
      final userData = userDoc.data();
      final completedChallenges = List<String>.from(userData['completedChallenges'] ?? []);
      for (final challengeId in completedChallenges) {
        // Fetch challenge details
        final challengeDoc = await _firestore.collection('challenges').doc(challengeId).get();
        if (!challengeDoc.exists) continue;
        final challengeData = challengeDoc.data()!;
        final points = challengeData['points'] ?? 0;
        final challengeName = challengeData['name'] ?? challengeId;
        // Check if a points_history entry exists for this user and challenge name
        final historyQuery = await _firestore
            .collection('points_history')
            .where('userId', isEqualTo: userId)
            .where('description', isEqualTo: "Completed challenge: '$challengeName'")
            .get();
        if (historyQuery.docs.isEmpty) {
          // Add to points_history
          await _firestore.collection('points_history').add({
            'userId': userId,
            'points': points,
            'description': "Completed challenge: '$challengeName'",
            'type': 'earned',
            'createdAt': FieldValue.serverTimestamp(),
          });
          print('Backfilled points history for user $userId, challenge $challengeName');
        }
      }
    }
    print('Backfill complete!');
  }

  /// ADMIN: Backfill points_history for all users (challenges, tracking, redemptions)
  Future<void> backfillAllPointsHistory() async {
    final usersSnapshot = await _firestore.collection('users').get();
    for (final userDoc in usersSnapshot.docs) {
      final userId = userDoc.id;
      final userData = userDoc.data();
      // 1. Completed Challenges
      final completedChallenges = List<String>.from(userData['completedChallenges'] ?? []);
      for (final challengeId in completedChallenges) {
        final challengeDoc = await _firestore.collection('challenges').doc(challengeId).get();
        if (!challengeDoc.exists) continue;
        final challengeData = challengeDoc.data()!;
        final points = challengeData['points'] ?? 0;
        final challengeName = challengeData['name'] ?? challengeId;
        final historyQuery = await _firestore
            .collection('points_history')
            .where('userId', isEqualTo: userId)
            .where('description', isEqualTo: "Completed challenge: '$challengeName'")
            .get();
        if (historyQuery.docs.isEmpty) {
          await _firestore.collection('points_history').add({
            'userId': userId,
            'points': points,
            'description': "Completed challenge: '$challengeName'",
            'type': 'earned',
            'createdAt': FieldValue.serverTimestamp(),
          });
          print('Backfilled challenge for user $userId, challenge $challengeName');
        }
      }
      // 2. Tracking Activities
      final trackingSnap = await _firestore.collection('tracking').where('studentId', isEqualTo: userData['studentId']).get();
      for (final trackDoc in trackingSnap.docs) {
        final trackData = trackDoc.data();
        final points = trackData['pointsEarned'] ?? 0;
        final type = trackData['type'] ?? 'Tracking';
        final createdAt = trackData['createdAt'] ?? FieldValue.serverTimestamp();
        final desc = 'Completed $type tracking';
        final historyQuery = await _firestore
            .collection('points_history')
            .where('userId', isEqualTo: userId)
            .where('description', isEqualTo: desc)
            .where('points', isEqualTo: points)
            .get();
        if (historyQuery.docs.isEmpty && points != 0) {
          await _firestore.collection('points_history').add({
            'userId': userId,
            'points': points,
            'description': desc,
            'type': 'earned',
            'createdAt': createdAt,
          });
          print('Backfilled tracking for user $userId, $desc');
        }
      }
      // 3. Redemptions (Spent)
      final redemptionsSnap = await _firestore.collection('redemptions').where('userId', isEqualTo: userId).get();
      for (final redemptionDoc in redemptionsSnap.docs) {
        final redemptionData = redemptionDoc.data();
        final pointsSpent = redemptionData['pointsSpent'] ?? redemptionData['pointsCost'] ?? 0;
        final rewardName = redemptionData['rewardName'] ?? 'Reward';
        final createdAt = redemptionData['createdAt'] ?? FieldValue.serverTimestamp();
        final desc = "Redeemed reward: '$rewardName'";
        final historyQuery = await _firestore
            .collection('points_history')
            .where('userId', isEqualTo: userId)
            .where('description', isEqualTo: desc)
            .where('points', isEqualTo: -pointsSpent)
            .get();
        if (historyQuery.docs.isEmpty && pointsSpent != 0) {
          await _firestore.collection('points_history').add({
            'userId': userId,
            'points': -pointsSpent,
            'description': desc,
            'type': 'spent',
            'createdAt': createdAt,
          });
          print('Backfilled redemption for user $userId, $desc');
        }
      }
    }
    print('Backfill all points history complete!');
  }

  // Tracking Methods
  Future<void> saveTracking({
    required String type,
    required double distance,
    required int duration,
    required int caloriesBurned,
    required DateTime startTime,
    required DateTime endTime,
    String? location,
    Map<String, dynamic>? routeData,
  }) async {
    final user = _auth.currentUser;
    if (user != null) {
      // Get user data to get studentId
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data();
      final studentId = userData?['studentId'] as String?;

      if (studentId != null) {
        // Calculate points based on tracking metrics
        final pointsEarned = calculateTrackingPoints(distance, duration, caloriesBurned);
        
        // Save tracking
        await _firestore.collection('tracking').add({
          'studentId': studentId,
          'type': type,
          'distance': distance,
          'duration': duration,
          'caloriesBurned': caloriesBurned,
          'startTime': Timestamp.fromDate(startTime),
          'endTime': Timestamp.fromDate(endTime),
          'location': location,
          'routeData': routeData,
          'pointsEarned': pointsEarned,
          'createdAt': Timestamp.fromDate(DateTime.now()),
        });

        // Update user points
        await updateUserPoints(pointsEarned);

        // Add points history
        await addPointsHistory(
          points: pointsEarned,
          description: 'Completed $type tracking',
          type: 'earned',
        );

        // Update fitness stats
        await updateFitnessStats(
          distance: distance,
          duration: duration,
          caloriesBurned: caloriesBurned,
          pointsEarned: pointsEarned,
        );
      }
    }
  }

  Stream<List<TrackingModel>> getUserTracking() {
    final user = _auth.currentUser;
    if (user != null) {
      return _firestore
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .asyncMap((userDoc) async {
            final userData = userDoc.data();
            final studentId = userData?['studentId'] as String?;
            
            if (studentId != null) {
              final trackingSnapshot = await _firestore
                  .collection('tracking')
                  .where('studentId', isEqualTo: studentId)
                  .orderBy('startTime', descending: true)
                  .get();
              
              return trackingSnapshot.docs
                  .map((doc) => TrackingModel.fromFirestore(doc))
                  .toList();
            }
            return <TrackingModel>[];
          });
    }
    return Stream.value([]);
  }

  /// Deletes a tracking record and updates all related stats and points
  Future<void> deleteTrackingAndUpdateStats(String trackingId) async {
    final trackingDoc = await _firestore.collection('tracking').doc(trackingId).get();
    if (!trackingDoc.exists) return;

    final data = trackingDoc.data()!;
    final studentId = data['studentId'];
    final points = data['pointsEarned'] ?? 0;
    final distance = (data['distance'] ?? 0).toDouble();
    final duration = (data['duration'] ?? 0) as int;
    final calories = (data['caloriesBurned'] ?? 0) as int;
    final type = data['type'] ?? 'Tracking';
    final createdAt = data['createdAt'];

    // 1. Delete the tracking record
    await _firestore.collection('tracking').doc(trackingId).delete();

    // 2. Subtract points from user
    final userQuery = await _firestore.collection('users').where('studentId', isEqualTo: studentId).get();
    if (userQuery.docs.isNotEmpty) {
      final userDoc = userQuery.docs.first;
      await userDoc.reference.update({'points': FieldValue.increment(-points)});

      // 3. Remove points history entry (if you can identify it)
      final desc = 'Completed $type tracking';
      final historyQuery = await _firestore
          .collection('points_history')
          .where('userId', isEqualTo: userDoc.id)
          .where('description', isEqualTo: desc)
          .where('points', isEqualTo: points)
          .where('createdAt', isEqualTo: createdAt)
          .get();
      for (final doc in historyQuery.docs) {
        await doc.reference.delete();
      }
    }

    // 4. Update fitness stats
    final statsRef = _firestore.collection('fitness_stats').doc(studentId);
    await _firestore.runTransaction((transaction) async {
      final statsDoc = await transaction.get(statsRef);
      if (statsDoc.exists) {
        transaction.update(statsRef, {
          'totalTracking': FieldValue.increment(-1),
          'totalDistance': FieldValue.increment(-distance),
          'totalDuration': FieldValue.increment(-duration),
          'totalCaloriesBurned': FieldValue.increment(-calories),
          'totalPointsEarned': FieldValue.increment(-points),
        });
      }
    });
  }

  // Fitness Stats Methods
  Future<void> updateFitnessStats({
    required double distance,
    required int duration,
    required int caloriesBurned,
    required int pointsEarned,
  }) async {
    final user = _auth.currentUser;
    if (user != null) {
      // Get user data to get studentId
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data();
      final studentId = userData?['studentId'] as String?;

      if (studentId != null) {
        final statsRef = _firestore.collection('fitness_stats').doc(studentId);
        
        await _firestore.runTransaction((transaction) async {
          final statsDoc = await transaction.get(statsRef);
          
          if (!statsDoc.exists) {
            // Create new stats document
            transaction.set(statsRef, {
              'studentId': studentId,
              'totalTracking': 1,
              'totalDistance': distance,
              'totalDuration': duration,
              'totalCaloriesBurned': caloriesBurned,
              'totalPointsEarned': pointsEarned,
              'lastUpdated': FieldValue.serverTimestamp(),
              'weeklyStats': _initializeWeeklyStats(),
              'monthlyStats': _initializeMonthlyStats(),
            });
          } else {
            // Update existing stats
            transaction.update(statsRef, {
              'totalTracking': FieldValue.increment(1),
              'totalDistance': FieldValue.increment(distance),
              'totalDuration': FieldValue.increment(duration),
              'totalCaloriesBurned': FieldValue.increment(caloriesBurned),
              'totalPointsEarned': FieldValue.increment(pointsEarned),
              'lastUpdated': FieldValue.serverTimestamp(),
            });
          }
        });
      }
    }
  }

  Stream<FitnessStatsModel?> getUserFitnessStats() {
    final user = _auth.currentUser;
    if (user != null) {
      return _firestore
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .asyncMap((userDoc) async {
            final userData = userDoc.data();
            final studentId = userData?['studentId'] as String?;
            
            if (studentId != null) {
              final statsDoc = await _firestore
                  .collection('fitness_stats')
                  .doc(studentId)
                  .get();
              
              return statsDoc.exists ? FitnessStatsModel.fromFirestore(statsDoc) : null;
            }
            return null;
          });
    }
    return Stream.value(null);
  }

  // Goals Methods
  Future<void> createGoal({
    required String type,
    required double target,
    required DateTime endDate,
    required int pointsReward,
  }) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('goals').add({
        'userId': user.uid,
        'type': type,
        'target': target,
        'current': 0,
        'startDate': FieldValue.serverTimestamp(),
        'endDate': Timestamp.fromDate(endDate),
        'status': 'active',
        'pointsReward': pointsReward,
      });
    }
  }

  Stream<List<GoalModel>> getUserGoals() {
    final user = _auth.currentUser;
    if (user != null) {
      return _firestore
          .collection('goals')
          .where('userId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'active')
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => GoalModel.fromFirestore(doc))
              .toList());
    }
    return Stream.value([]);
  }

  // Helper Methods
  int calculateWorkoutPoints(double distance, int duration, int caloriesBurned) {
    // Points calculation formula:
    // 1 point per kilometer
    // 1 point per 10 minutes
    // 1 point per 100 calories
    return (distance + (duration / 10) + (caloriesBurned / 100)).round();
  }

  int calculateTrackingPoints(double distance, int duration, int caloriesBurned) {
    // Points calculation formula:
    // 1 point per kilometer
    // 1 point per 10 minutes
    // 1 point per 100 calories
    return (distance + (duration / 10) + (caloriesBurned / 100)).round();
  }

  Map<String, dynamic> _initializeWeeklyStats() {
    return {
      'distance': 0,
      'duration': 0,
      'caloriesBurned': 0,
      'tracking': 0,
      'pointsEarned': 0,
    };
  }

  Map<String, dynamic> _initializeMonthlyStats() {
    return {
      'distance': 0,
      'duration': 0,
      'caloriesBurned': 0,
      'tracking': 0,
      'pointsEarned': 0,
    };
  }
} 
