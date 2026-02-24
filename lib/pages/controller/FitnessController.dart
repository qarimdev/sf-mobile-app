import '../../models/models.dart';
import '../../services/firebase_service.dart';

class FitnessController {
  final FirebaseService _firebaseService = FirebaseService();

  Future<FitnessStatsModel?> getUserFitnessStats() async {
    return await _firebaseService.getUserFitnessStats().first;
  }

  Future<void> updateFitnessStats({
    required double distance,
    required int duration,
    required int caloriesBurned,
    required int pointsEarned,
  }) async {
    await _firebaseService.updateFitnessStats(
      distance: distance,
      duration: duration,
      caloriesBurned: caloriesBurned,
      pointsEarned: pointsEarned,
    );
  }
} 
