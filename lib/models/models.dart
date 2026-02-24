import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String email;
  final String name;
  final String role;
  final int points;
  final DateTime createdAt;
  final String password;
  
  // Student specific fields
  final String? studentId;
  final String? course;
  
  // Admin specific fields
  final String? department;
  final String? position;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.points,
    required this.createdAt,
    required this.password,
    this.studentId,
    this.course,
    this.department,
    this.position,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      email: data['email'] ?? '',
      name: data['name'] ?? '',
      role: data['role'] ?? 'student',
      points: data['points'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      password: data['password'] ?? '',
      // Student fields
      studentId: data['studentId']?.toString(),
      course: data['course']?.toString(),
      // Admin fields
      department: data['department']?.toString(),
      position: data['position']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    final map = {
      'email': email,
      'name': name,
      'role': role,
      'points': points,
      'createdAt': Timestamp.fromDate(createdAt),
      'password': password,
    };

    // Add student fields if role is student
    if (role == 'student') {
      if (studentId != null) map['studentId'] = studentId!;
      if (course != null) map['course'] = course!;
    }

    // Add admin fields if role is admin
    if (role == 'admin') {
      if (department != null) map['department'] = department!;
      if (position != null) map['position'] = position!;
    }

    return map;
  }

  bool get isAdmin => role == 'admin';
  bool get isStudent => role == 'student';
}

class RewardModel {
  final String id;
  final String name;
  final String description;
  final int pointsRequired;
  final String imageUrl;
  final String category;
  final DateTime createdAt;

  RewardModel({
    required this.id,
    required this.name,
    required this.description,
    required this.pointsRequired,
    required this.imageUrl,
    required this.category,
    required this.createdAt,
  });

  factory RewardModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return RewardModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      pointsRequired: data['pointsRequired'] ?? 0,
      imageUrl: data['imageUrl'] ?? '',
      category: data['category'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'pointsRequired': pointsRequired,
      'imageUrl': imageUrl,
      'category': category,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class RedemptionModel {
  final String id;
  final String userId;
  final String rewardID;
  final String rewardName;
  final int pointsSpent;
  final String status;
  final DateTime createdAt;
  final DateTime? approvedAt;
  final String? redemptionCode;

  RedemptionModel({
    required this.id,
    required this.userId,
    required this.rewardID,
    required this.rewardName,
    required this.pointsSpent,
    required this.status,
    required this.createdAt,
    this.approvedAt,
    this.redemptionCode,
  });

  factory RedemptionModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return RedemptionModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      rewardID: data['rewardID'] ?? '',
      rewardName: data['rewardName'] ?? '',
      pointsSpent: data['pointsSpent'] ?? 0,
      status: data['status'] ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      approvedAt: data['approvedAt'] != null
          ? (data['approvedAt'] as Timestamp).toDate()
          : null,
      redemptionCode: data['redemptionCode'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'rewardID': rewardID,
      'rewardName': rewardName,
      'pointsSpent': pointsSpent,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'redemptionCode': redemptionCode,
    };
  }
}

class PointsHistoryModel {
  final String id;
  final String userId;
  final int points;
  final String description;
  final String type;
  final DateTime createdAt;

  PointsHistoryModel({
    required this.id,
    required this.userId,
    required this.points,
    required this.description,
    required this.type,
    required this.createdAt,
  });

  factory PointsHistoryModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return PointsHistoryModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      points: data['points'] ?? 0,
      description: data['description'] ?? '',
      type: data['type'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'points': points,
      'description': description,
      'type': type,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class TrackingModel {
  final String id;
  final String studentId;
  final double distance; // in kilometers
  final int duration; // in minutes
  final int caloriesBurned;
  final DateTime startTime;
  final DateTime endTime;
  final Map<String, dynamic>? routeData; // for storing GPS coordinates
  final int pointsEarned;

  TrackingModel({
    required this.id,
    required this.studentId,
    required this.distance,
    required this.duration,
    required this.caloriesBurned,
    required this.startTime,
    required this.endTime,
    this.routeData,
    required this.pointsEarned,
  });

  factory TrackingModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return TrackingModel(
      id: doc.id,
      studentId: data['studentId'] ?? '',
      distance: (data['distance'] ?? 0).toDouble(),
      duration: (data['duration'] as num?)?.toInt() ?? 0,
      caloriesBurned: (data['caloriesBurned'] as num?)?.toInt() ?? 0,
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: (data['endTime'] as Timestamp).toDate(),
      routeData: data['routeData'] is Map ? data['routeData'] : null,
      pointsEarned: (data['pointsEarned'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'distance': distance,
      'duration': duration,
      'caloriesBurned': caloriesBurned,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'routeData': routeData,
      'pointsEarned': pointsEarned,
    };
  }
}

class FitnessStatsModel {
  final String id;
  final String studentId;
  final int totalTracking;
  final double totalDistance; // in kilometers
  final int totalDuration; // in minutes
  final int totalCaloriesBurned;
  final int totalPointsEarned;
  final DateTime lastUpdated;
  final Map<String, dynamic> weeklyStats;
  final Map<String, dynamic> monthlyStats;

  FitnessStatsModel({
    required this.id,
    required this.studentId,
    required this.totalTracking,
    required this.totalDistance,
    required this.totalDuration,
    required this.totalCaloriesBurned,
    required this.totalPointsEarned,
    required this.lastUpdated,
    required this.weeklyStats,
    required this.monthlyStats,
  });

  factory FitnessStatsModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return FitnessStatsModel(
      id: doc.id,
      studentId: data['studentId'] ?? '',
      totalTracking: data['totalTracking'] ?? 0,
      totalDistance: (data['totalDistance'] ?? 0).toDouble(),
      totalDuration: data['totalDuration'] ?? 0,
      totalCaloriesBurned: data['totalCaloriesBurned'] ?? 0,
      totalPointsEarned: data['totalPointsEarned'] ?? 0,
      lastUpdated: (data['lastUpdated'] as Timestamp).toDate(),
      weeklyStats: data['weeklyStats'] ?? {},
      monthlyStats: data['monthlyStats'] ?? {},
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'totalTracking': totalTracking,
      'totalDistance': totalDistance,
      'totalDuration': totalDuration,
      'totalCaloriesBurned': totalCaloriesBurned,
      'totalPointsEarned': totalPointsEarned,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'weeklyStats': weeklyStats,
      'monthlyStats': monthlyStats,
    };
  }
}

class GoalModel {
  final String id;
  final String userId;
  final String type; // distance, duration, calories, workouts
  final double target;
  final double current;
  final DateTime startDate;
  final DateTime endDate;
  final String status; // active, completed, failed
  final int pointsReward;

  GoalModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.target,
    required this.current,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.pointsReward,
  });

  factory GoalModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return GoalModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      type: data['type'] ?? '',
      target: (data['target'] ?? 0).toDouble(),
      current: (data['current'] ?? 0).toDouble(),
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      status: data['status'] ?? 'active',
      pointsReward: data['pointsReward'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type,
      'target': target,
      'current': current,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'status': status,
      'pointsReward': pointsReward,
    };
  }
}

class ActivityModel {
  final String id;
  final String studentId;
  final String type;
  final double distance;
  final int duration;
  final double caloriesBurned;
  final DateTime startTime;
  final DateTime endTime;
  final dynamic location;
  final List<Map<String, dynamic>> routeData;
  final int pointsEarned;
  final double pace;

  ActivityModel({
    required this.id,
    required this.studentId,
    required this.type,
    required this.distance,
    required this.duration,
    required this.caloriesBurned,
    required this.startTime,
    required this.endTime,
    this.location,
    required this.routeData,
    required this.pointsEarned,
    required this.pace,
  });

  factory ActivityModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ActivityModel(
      id: doc.id,
      studentId: data['studentId'] ?? '',
      type: data['type'] ?? '',
      distance: (data['distance'] is num) ? (data['distance'] as num).toDouble() : 0.0,
      duration: (data['duration'] is num) ? (data['duration'] as num).toInt() : 0,
      caloriesBurned: (data['caloriesBurned'] is num) ? (data['caloriesBurned'] as num).toDouble() : 0.0,
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: (data['endTime'] as Timestamp).toDate(),
      location: data['location'],
      routeData: (data['routeData'] is List)
          ? (data['routeData'] as List)
              .whereType<Map<String, dynamic>>()
              .toList()
          : [],
      pointsEarned: (data['pointsEarned'] is num) ? (data['pointsEarned'] as num).toInt() : 0,
      pace: (data['pace'] is num) ? (data['pace'] as num).toDouble() : 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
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
      'pace': pace,
    };
  }
} 
