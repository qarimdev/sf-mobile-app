import '../../models/models.dart';
import '../../services/firebase_service.dart';

class TrackingController {
  final FirebaseService _firebaseService = FirebaseService();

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
    await _firebaseService.saveTracking(
      type: type,
      distance: distance,
      duration: duration,
      caloriesBurned: caloriesBurned,
      startTime: startTime,
      endTime: endTime,
      location: location,
      routeData: routeData,
    );
  }

  Stream<List<TrackingModel>> getUserTracking() {
    return _firebaseService.getUserTracking();
  }
} 
