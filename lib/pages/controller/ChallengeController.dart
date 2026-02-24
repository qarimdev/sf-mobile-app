import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChallengeController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<List<Map<String, dynamic>>> fetchChallenges() async {
    final snapshot = await _firestore
        .collection('challenges')
        .where('creatorRole', isEqualTo: 'admin')
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();
  }

  Future<void> addChallenge({
    required String name,
    required String description,
    required int points,
    required double requiredDistance,
  }) async {
    await _firestore.collection('challenges').add({
      'name': name,
      'description': description,
      'points': points,
      'requiredDistance': requiredDistance,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': _auth.currentUser?.uid,
      'creatorRole': 'admin',
      'isActive': true,
    });
  }

  Future<void> editChallenge({
    required String challengeId,
    required String name,
    required String description,
    required int points,
    required double requiredDistance,
  }) async {
    await _firestore.collection('challenges').doc(challengeId).update({
      'name': name,
      'description': description,
      'points': points,
      'requiredDistance': requiredDistance,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteChallenge(String challengeId) async {
    await _firestore.collection('challenges').doc(challengeId).delete();
  }

  Future<void> activateChallenge(String challengeId) async {
    await _firestore.collection('challenges').doc(challengeId).update({
      'isActive': true,
    });
  }
} 
