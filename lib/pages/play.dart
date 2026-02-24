import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';
import 'package:fitness_app/pages/home_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firebase_service.dart';
import '../services/leaderboard_service.dart';
import 'package:fitness_app/pages/activities_history.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart' as perm_handler;

class PlayPage extends StatefulWidget {
  const PlayPage({super.key});

  @override
  State<PlayPage> createState() => _PlayPageState();
}

class _PlayPageState extends State<PlayPage> {
  GoogleMapController? _mapController;
  final Location _location = Location();
  final List<LatLng> _routePoints = [];
  StreamSubscription<LocationData>? _locationSubscription;
  Timer? _timer;
  Duration _duration = Duration.zero;
  Duration _activeDuration = Duration.zero;
  bool _isPaused = true; // Start as paused
  bool _isTracking = false; // New flag to track if activity has started
  double _totalDistance = 0.0; // in kilometers
  double _caloriesBurned = 0.0;
  double _pace = 0.0; // minutes per kilometer
  Set<Polyline> _polylines = {};
  bool _isLoading = true;
  String? _errorMessage;
  LatLng? _currentPosition;
  bool _isMapCreated = false;
  final FirebaseService _firebaseService = FirebaseService();
  final LeaderboardService _leaderboardService = LeaderboardService();
  DateTime? _startTime;
  DateTime? _endTime;
  String _activityTitle = 'Running'; // Default activity title
  int _stepsAtStart = 0;
  int _stepsDuringActivity = 0;
  int _lastStepValue = 0; // Store the last step value received
  Stream<StepCount>? _stepCountStream;
  StreamSubscription<StepCount>? _stepCountSubscription;
  bool _wasMovingRecently = false;
  DateTime? _lastLocationTime;

  // Constants for calculations
  final double _averageSpeed = 10.0; // km/h for calorie calculation
  final double _caloriesPerKm = 60.0; // calories burned per km at average speed

  static const String _minimalMapStyle = '''
[
  {"featureType": "poi.business", "stylers": [{"visibility": "off"}]}
]
''';

  @override
  void initState() {
    super.initState();
    _requestActivityRecognitionPermission().then((_) {
      _initializeLocation();
      _initPedometer();
    });
  }

  Future<void> _requestActivityRecognitionPermission() async {
    var status = await perm_handler.Permission.activityRecognition.status;
    if (!status.isGranted) {
      status = await perm_handler.Permission.activityRecognition.request();
      if (!status.isGranted) {
        print('Activity Recognition permission not granted!');
      } else {
        print('Activity Recognition permission granted!');
      }
    } else {
      print('Activity Recognition permission already granted!');
    }
  }

  void _initPedometer() {
    _stepCountStream = Pedometer.stepCountStream;
    _stepCountSubscription = _stepCountStream?.listen(_onStepCount);
  }

  void _onStepCount(StepCount event) {
    print('Step event received: steps= [32m${event.steps}, time=${event.timeStamp}');
    _lastStepValue = event.steps;
    if (_isTracking && !_isPaused) {
      if (_stepsAtStart == 0) {
        _stepsAtStart = event.steps;
        print('Set _stepsAtStart to  [32m${_stepsAtStart}');
      }
      setState(() {
        _stepsDuringActivity = event.steps - _stepsAtStart;
        print('Updated _stepsDuringActivity:  [32m$_stepsDuringActivity');
        if (_stepsDuringActivity > 0) {
          _wasMovingRecently = true;
        }
      });
    }
  }

  Future<void> _initializeLocation() async {
    try {
      // Configure location settings
      await _location.changeSettings(
        accuracy: LocationAccuracy.high,
        interval: 1000, // Update every 1 second
        distanceFilter: 3, // Update if moved 3 meters
      );

      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          setState(() {
            _errorMessage = "Location services are disabled";
            _isLoading = false;
          });
          return;
        }
      }

      var permission = await _location.hasPermission();
      if (permission == perm_handler.PermissionStatus.denied) {
        permission = await _location.requestPermission();
        if (permission != perm_handler.PermissionStatus.granted) {
          setState(() {
            _errorMessage = "Location permission denied";
            _isLoading = false;
          });
          return;
        }
      }

      // Get initial location
      LocationData initialLocation = await _location.getLocation();
      if (initialLocation.latitude != null && initialLocation.longitude != null) {
        _currentPosition = LatLng(initialLocation.latitude!, initialLocation.longitude!);
        _routePoints.add(_currentPosition!);
        _updatePolylines();
      }
      
      setState(() {
        _isLoading = false;
      });

      // Initialize location tracking but don't start timer yet
      _startTracking();
    } catch (e) {
      setState(() {
        _errorMessage = "Error initializing location: $e";
        _isLoading = false;
      });
    }
  }

  void _startActivity() {
    if (!_isTracking) {
      setState(() {
        _isTracking = true;
        _isPaused = false;
        _startTime = DateTime.now();
        _routePoints.clear(); // Clear previous route if any
        _totalDistance = 0.0;
        _caloriesBurned = 0.0;
        _duration = Duration.zero;
        _activeDuration = Duration.zero;
        _stepsAtStart = _lastStepValue; // Set to last known step value
        _stepsDuringActivity = 0;
        _wasMovingRecently = false;
        if (_currentPosition != null) {
          _routePoints.add(_currentPosition!);
        }
      });
      _startTimer();
    }
  }

  void _startTracking() {
    _locationSubscription = _location.onLocationChanged.listen(
      (LocationData currentLocation) {
        if (_isTracking && !_isPaused && mounted) {
          if (currentLocation.latitude != null && currentLocation.longitude != null) {
            LatLng latLng = LatLng(currentLocation.latitude!, currentLocation.longitude!);
            DateTime currentTime = DateTime.now();
            print('Location updated:  [32m$latLng [0m');
            if (_routePoints.isEmpty || _calculateDistance(_routePoints.last, latLng) > 0.00005) {
              setState(() {
                if (_routePoints.isNotEmpty) {
                  double distance = _calculateDistance(_routePoints.last, latLng); // in km
                  double timeHours = 0;
                  if (_lastLocationTime != null) {
                    timeHours = currentTime.difference(_lastLocationTime!).inSeconds / 3600.0;
                  }
                  double speed = (timeHours > 0) ? (distance / timeHours) : 0; // km/h
                  const double minSpeedKmh = 1.0;
                  const double maxSpeedKmh = 50.0;
                  if (speed >= minSpeedKmh && speed <= maxSpeedKmh) {
                    _totalDistance += distance;
                    _caloriesBurned = _totalDistance * _caloriesPerKm;
                    if (_totalDistance > 0) {
                      _pace = (_duration.inMinutes / _totalDistance);
                    }
                    if (distance > 0.00010) {
                      _wasMovingRecently = true;
                    }
                  } else {
                    // Ignore this segment (likely vehicle or GPS error)
                    print('Ignored segment: speed=$speed km/h');
                  }
                }
                _routePoints.add(latLng);
                _updatePolylines();
                _currentPosition = latLng;
                _lastLocationTime = currentTime;
                // Animate camera to follow the user
                if (_isMapCreated && _mapController != null) {
                  print('Animating camera to new position');
                  _mapController!.animateCamera(
                    CameraUpdate.newLatLng(latLng),
                  );
                }
              });
            }
          }
        }
      },
      onError: (e) {
        if (mounted) {
          setState(() {
            _errorMessage = "Error tracking location: $e";
          });
        }
      },
    );
  }

  void _updatePolylines() {
    if (_routePoints.length >= 2) {
      _polylines = {
        Polyline(
          polylineId: const PolylineId("route"),
          color: Colors.pink,
          width: 8,
          points: _routePoints,
          patterns: [PatternItem.dash(30), PatternItem.gap(10)],
          geodesic: true,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
        )
      };
    }
  }

  // Calculate distance between two points in kilometers
  double _calculateDistance(LatLng start, LatLng end) {
    const double earthRadius = 6371; // Earth's radius in kilometers
    double lat1 = start.latitude * pi / 180;
    double lat2 = end.latitude * pi / 180;
    double lon1 = start.longitude * pi / 180;
    double lon2 = end.longitude * pi / 180;

    double dLat = lat2 - lat1;
    double dLon = lon2 - lon1;

    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isPaused && mounted) {
        setState(() => _duration += const Duration(seconds: 1));
        if (_wasMovingRecently) {
          _activeDuration += const Duration(seconds: 1);
        }
        _wasMovingRecently = false;
      }
    });
  }

  void _togglePause() {
    if (_isTracking) {
      setState(() {
        _isPaused = !_isPaused;
        if (!_isPaused) {
          // When resuming, set _stepsAtStart to current step value minus steps already counted
          _stepsAtStart = _lastStepValue - _stepsDuringActivity;
          print('Resumed: _stepsAtStart set to $_stepsAtStart');
        }
      });
    }
  }

  Future<void> _finishActivity() async {
    String? title = await showDialog<String>(
      context: context,
      builder: (context) {
        String tempTitle = _activityTitle;
        return AlertDialog(
          title: const Text('Enter Activity Title'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(hintText: 'e.g. Night Walk, Morning Run'),
            onChanged: (value) => tempTitle = value,
            controller: TextEditingController(text: _activityTitle),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(tempTitle.isEmpty ? 'Running' : tempTitle),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    if (title == null) return; // User cancelled
    setState(() {
      _activityTitle = title;
    });
    try {
      print('FINISH button pressed');
      await _saveActivity();
      print('Activity save attempted, proceeding to snackbar and navigation');
      if (mounted) {
        print('Widget is mounted, showing snackbar');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your tracking has been saved'),
            backgroundColor: Colors.green,
          ),
        );
        await Future.delayed(const Duration(seconds: 1));
        print('Navigating to ActivitiesHistoryPage');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ActivitiesHistoryPage()),
        );
      } else {
        print('Widget not mounted, cannot show snackbar or navigate');
      }
      setState(() {
        _isTracking = false;
        _isPaused = true;
        _timer?.cancel();
        _timer = null;
        _stepsAtStart = 0;
        _stepsDuringActivity = 0;
      });
    } catch (e, stack) {
      print('Error in _finishActivity: $e');
      print(stack);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save tracking: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<bool> _checkConnectivity() async {
    var connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult != ConnectivityResult.none;
  }

  Future<void> _saveActivity() async {
    print('Entering _saveActivity');
    if (!await _checkConnectivity()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No internet connection. Please try again when online.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    if (_startTime == null) {
      print('Start time is null, aborting save');
      return;
    }

    _endTime = DateTime.now();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      print('User is null, aborting save');
      return;
    }

    // Get user data to get studentId
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    
    if (!userDoc.exists) {
      print('User doc does not exist, aborting save');
      return;
    }
    final userData = userDoc.data() as Map<String, dynamic>;
    final studentId = userData['studentId'] as String;

    // Calculate points based on distance and duration
    final pointsEarned = (_totalDistance * 10).round(); // 10 points per km

    // Calculate pace (minutes per kilometer)
    final pace = _totalDistance > 0 ? (_duration.inSeconds / 60.0) / _totalDistance : 0.0;

    print('Saving activity to Firestore...');
    print('DEBUG: _stepsDuringActivity before save:  [32m${_stepsDuringActivity} [0m');
    final activityData = {
      'studentId': studentId,
      'type': _activityTitle.isEmpty ? 'Running' : _activityTitle,
      'distance': _totalDistance,
      'duration': _duration.inSeconds,
      'caloriesBurned': _caloriesBurned,
      'startTime': _startTime ?? DateTime.now(),
      'endTime': _endTime ?? DateTime.now(),
      'location': _currentPosition != null ? GeoPoint(_currentPosition!.latitude, _currentPosition!.longitude) : null,
      'routeData': _routePoints.map((point) => GeoPoint(point.latitude, point.longitude)).toList(),
      'pointsEarned': pointsEarned,
      'pace': pace,
      'steps': _stepsDuringActivity,
    };
    print('Activity data to save:');
    print(activityData);
    try {
      await FirebaseFirestore.instance.collection('tracking').add(activityData);
      print('Activity saved to Firestore');

      // Update monthly leaderboard
      await _leaderboardService.updateMonthlyLeaderboard();

      // Update bi-weekly leaderboards
      await _leaderboardService.updateLeaderboard(studentId, _totalDistance, _duration.inSeconds, showKm: true);
      await _leaderboardService.updateLeaderboard(studentId, _totalDistance, _duration.inSeconds, showKm: false);

      // Update user's points
      await _firebaseService.updateUserPoints(pointsEarned);

      // Show success message with pace
      if (mounted) {
        print('Showing success snackbar for points and pace');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Activity saved! Earned $pointsEarned points\nPace: ${pace.toStringAsFixed(1)} min/km'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error saving activity: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save activity: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    print('Exiting _saveActivity');
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _initializeLocation,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          Builder(
            builder: (context) {
              print('_currentPosition:  [32m$_currentPosition [0m');
              return const SizedBox.shrink();
            },
          ),
          if (_currentPosition != null)
            GoogleMap(
              key: const ValueKey('google_map'),
              initialCameraPosition: CameraPosition(
                target: _currentPosition!,
                zoom: 17,
              ),
              polylines: _polylines,
              markers: {
                Marker(
                  markerId: const MarkerId('current'),
                  position: _currentPosition!,
                ),
              },
              onMapCreated: (controller) {
                print('GoogleMap created');
                setState(() {
                  _mapController = controller;
                  _isMapCreated = true;
                });
              },
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
            )
          else
            Center(
              child: Text(
                'Waiting for location... Please enable location services.',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          Positioned(
            top: 100,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 24,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.pink,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Your Route',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () async {
                      if (_isTracking) {
                        await _finishActivity();
                      } else if (_totalDistance > 0) {
                        await _saveActivity();
                      }
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const MainPage()),
                      );
                    },
                    child: const CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(Icons.arrow_back, color: Colors.black),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text(
                    "Tracker",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 10,
            left: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.pink.shade400, Colors.pink.shade200],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.pink.withOpacity(0.15),
                    blurRadius: 16,
                    offset: const Offset(0, -8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_isTracking)
                    Center(
                      child: ElevatedButton(
                        onPressed: _startActivity,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pink,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 18),
                          textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          elevation: 0,
                        ),
                        child: const Text('START'),
                      ),
                    ),
                  if (_isTracking)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _togglePause,
                          icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
                          label: Text(_isPaused ? "RESUME" : "PAUSE"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.pink,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: _finishActivity,
                          icon: const Icon(Icons.stop),
                          label: const Text("FINISH"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.pink,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn("Distance", "${_totalDistance.toStringAsFixed(2)} km", Icons.directions_run),
                      Container(
                        height: 40,
                        width: 1,
                        color: Colors.white24,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      _buildStatColumn("Active Time", _formatDuration(_activeDuration), Icons.timer),
                      Container(
                        height: 40,
                        width: 1,
                        color: Colors.white24,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      _buildStatColumn("Pace", _totalDistance > 0 ? "${_pace.toStringAsFixed(1)} min/km" : "0.0 min/km", Icons.speed),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _locationSubscription?.cancel();
    _stepCountSubscription?.cancel();
    if (_mapController != null) {
      _mapController!.dispose();
    }
    super.dispose();
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return "${twoDigits(d.inHours)} : ${twoDigits(d.inMinutes % 60)} : ${twoDigits(d.inSeconds % 60)}";
  }

  Widget _buildStatColumn(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
