import 'package:fitness_app/services/firebase_service.dart';
import 'package:fitness_app/models/models.dart';

class RedemptionController {
  final FirebaseService _firebaseService = FirebaseService();

  Future<void> createRedemption({
    required String rewardID,
    required int pointsSpent,
    required String rewardName,
    required String studentName,
    required String studentId,
    required String redemptionCode,
  }) async {
    await _firebaseService.createRedemption(
      rewardID: rewardID,
      pointsSpent: pointsSpent,
      rewardName: rewardName,
      studentName: studentName,
      studentId: studentId,
      redemptionCode: redemptionCode,
    );
  }

  Future<void> updateRedemptionStatus({
    required String redemptionId,
    required String status,
  }) async {
    await _firebaseService.updateRedemptionStatus(
      redemptionId: redemptionId,
      status: status,
    );
  }

  Stream<List<RedemptionModel>> getUserRedemptions() {
    return _firebaseService.getUserRedemptions();
  }

  Stream<List<RedemptionModel>> getAllRedemptions() {
    return _firebaseService.getAllRedemptions();
  }
} 
