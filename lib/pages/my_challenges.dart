import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitness_app/services/firebase_service.dart';

class MyChallengesPage extends StatefulWidget {
  const MyChallengesPage({super.key});

  @override
  State<MyChallengesPage> createState() => _MyChallengesPageState();
}

class _MyChallengesPageState extends State<MyChallengesPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseService _firebaseService = FirebaseService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _ongoingChallenges = [];
  List<Map<String, dynamic>> _completedChallenges = [];

  @override
  void initState() {
    super.initState();
    _loadChallenges();
  }

  Future<void> _loadChallenges() async {
    setState(() => _isLoading = true);
    final user = _auth.currentUser;
    if (user == null) return;
    final userDocRef = _firestore.collection('users').doc(user.uid);
    final userDoc = await userDocRef.get();
    final joinedChallenges = userDoc.data()?['joinedChallenges'] ?? [];
    final completedChallenges = List<String>.from(userDoc.data()?['completedChallenges'] ?? []);
    final studentId = userDoc.data()?['studentId'];
    if (joinedChallenges.isEmpty || studentId == null) {
      setState(() {
        _ongoingChallenges = [];
        _completedChallenges = [];
        _isLoading = false;
      });
      return;
    }
    // Fetch all joined challenge details
    final challengesSnap = await _firestore
        .collection('challenges')
        .where(FieldPath.documentId, whereIn: joinedChallenges)
        .get();
    // Fetch all tracking data for this student
    final trackingSnap = await _firestore
        .collection('tracking')
        .where('studentId', isEqualTo: studentId)
        .get();
    List<Map<String, dynamic>> ongoing = [];
    List<Map<String, dynamic>> completed = [];
    final joinedChallengeDates = Map<String, dynamic>.from(userDoc.data()?['joinedChallengeDates'] ?? {});
    for (var doc in challengesSnap.docs) {
      final challenge = doc.data();
      final challengeId = doc.id;
      bool isCompleted = false;
      DateTime? joinDate;
      if (joinedChallengeDates.containsKey(challengeId)) {
        final jd = joinedChallengeDates[challengeId];
        if (jd is Timestamp) {
          joinDate = jd.toDate();
        } else if (jd is DateTime) {
          joinDate = jd;
        } else if (jd is String) {
          joinDate = DateTime.tryParse(jd);
        }
      }
      double progress = 0;
      double target = 0;
      double current = 0;
      String type = '';
      if (challenge.containsKey('goalKM')) {
        type = 'distance';
        target = (challenge['goalKM'] as num?)?.toDouble() ?? 0;
        // Sum all tracking distances after join date
        current = 0;
        for (var t in trackingSnap.docs) {
          final tData = t.data();
          final startTime = tData['startTime'] is Timestamp ? tData['startTime'].toDate() : tData['startTime'];
          if (joinDate != null && startTime != null && startTime.isBefore(joinDate)) continue;
          current += (tData['distance'] ?? 0).toDouble();
        }
        if (target > 0) {
          progress = (current / target).clamp(0, 1);
        }
        if (current >= target) {
          isCompleted = true;
        }
      } else if (challenge.containsKey('goalTime')) {
        type = 'time';
        target = (challenge['goalTime'] as num?)?.toDouble() ?? 0;
        // Sum all tracking durations after join date
        current = 0;
        for (var t in trackingSnap.docs) {
          final tData = t.data();
          final startTime = tData['startTime'] is Timestamp ? tData['startTime'].toDate() : tData['startTime'];
          if (joinDate != null && startTime != null && startTime.isBefore(joinDate)) continue;
          current += (tData['duration'] ?? 0) as int;
        }
        if (target > 0) {
          progress = (current / target).clamp(0, 1);
        }
        if (current >= target) {
          isCompleted = true;
        }
      }
      // Award points if completed and not already awarded
      if (isCompleted && !completedChallenges.contains(challengeId)) {
        final points = challenge['points'] ?? 0;
        final challengeName = challenge['name'] ?? challengeId;
        final now = DateTime.now();
        // Update completedChallenges and add completion timestamp
        await userDocRef.update({
          'points': FieldValue.increment(points),
          'completedChallenges': FieldValue.arrayUnion([challengeId]),
          'completedChallengeDates.$challengeId': now,
        });
        completedChallenges.add(challengeId);
        // Add to points_history immediately
        await _firebaseService.addPointsHistory(
          points: points,
          description: "Completed challenge: '$challengeName'",
          type: 'earned',
        );
      }
      final challengeCard = {
        'challenge': challenge,
        'progress': progress,
        'type': type,
        'current': current,
        'target': target,
      };
      if (isCompleted) {
        completed.add(challengeCard);
      } else {
        ongoing.add(challengeCard);
      }
    }
    setState(() {
      _ongoingChallenges = ongoing;
      _completedChallenges = completed;
      _isLoading = false;
    });
  }

  Widget _buildChallengeCard(Map<String, dynamic> data) {
    final challenge = data['challenge'];
    final progress = data['progress'] as double;
    final type = data['type'] as String;
    final current = data['current'] as double;
    final target = data['target'] as double;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(
          color: Colors.pink,
          width: 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              challenge['name'] ?? challenge['title'] ?? 'Challenge',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            if (challenge['description'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  challenge['description'],
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  progress >= 1.0
                      ? 'Completed'
                      : 'Ongoing',
                  style: TextStyle(
                    color: progress >= 1.0 ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                Text(
                  type == 'distance'
                      ? '${current.toStringAsFixed(2)} / ${target.toStringAsFixed(2)} km'
                      : '${current.toStringAsFixed(0)} / ${target.toStringAsFixed(0)} min',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                ),
                Text('${(progress * 100).toStringAsFixed(0)}%', style: const TextStyle(fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text('My Challenges', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : (_ongoingChallenges.isEmpty && _completedChallenges.isEmpty)
              ? const Center(child: Text('No joined challenges yet.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_ongoingChallenges.isNotEmpty) ...[
                      const Text('Ongoing Challenges', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      ..._ongoingChallenges.map(_buildChallengeCard),
                      const SizedBox(height: 24),
                    ],
                    if (_completedChallenges.isNotEmpty) ...[
                      const Text('Completed Challenges', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      ..._completedChallenges.map(_buildChallengeCard),
                    ],
                  ],
                ),
    );
  }
} 
