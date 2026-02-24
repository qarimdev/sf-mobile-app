// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import 'package:fitness_app/pages/activities.dart'; // Import ActivitiesPage
import 'package:fitness_app/pages/play.dart'; // Import PlayPage
import 'package:fitness_app/pages/leaderboards.dart'; // Import Leaderboards Page
import 'package:fitness_app/pages/account.dart'; // Import Account Page
import 'package:fitness_app/pages/challenge.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fitness_app/pages/login_page.dart'; // Import LoginPage
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:fitness_app/pages/my_challenges.dart';
import 'package:fitness_app/widgets/bottom_nav_bar.dart';
import 'package:lottie/lottie.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  _MainPageState createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0; // Default set to 0 (first icon will be pink when the page is opened)

  // For the small route map
  GoogleMapController? _miniMapController;
  final Location _location = Location();
  final List<LatLng> _miniRoutePoints = [];
  Set<Polyline> _miniPolylines = {};
  LatLng? _miniCurrentPosition;
  bool _isLoading = true;
  String? _errorMessage;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  double _totalCalories = 0;
  double _totalDistance = 0;
  int _points = 0;
  int _totalDurationMinutes = 0;
  String _userName = 'User';
  String _userLevel = 'Beginner';
  String _fitnessLevel = 'Beginner';
  bool _hasAnyValidActivity = false;
  String? _profileImageUrl;
  
  // PageController for challenges
  final PageController _challengesPageController = PageController();
  
  static const String _minimalMapStyle = '''
[
  {"featureType": "poi.business", "stylers": [{"visibility": "off"}]}
]
''';

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh user data when returning to this page
    _loadUserData();
  }

  Future<bool> _checkConnectivity() async {
    var connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult != ConnectivityResult.none;
  }

  Future<void> _initializeData() async {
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
    if (!mounted) return;
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // Load user data first
      await _loadUserData();
      
      // Then initialize location and map
      await _initMiniMapLocation();
      
      // Finally load today's stats
      await _loadTodayStats();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('Error initializing MainPage: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error loading data. Please try again.';
      });
    }
  }

  Future<void> _loadUserData() async {
    if (!mounted) return;
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          setState(() {
            _userName = userDoc.data()?['name'] ?? 'User';
            _points = userDoc.data()?['points'] ?? 0;
            _profileImageUrl = userDoc.data()?['profilePictureUrl'];
            _fitnessLevel = userDoc.data()?['fitnessLevel'] ?? 'Beginner';
            // Optionally, calculate fitness level based on points if not present
            if (_fitnessLevel == 'Beginner' && _points != null) {
              if (_points >= 1000) {
                _fitnessLevel = 'Expert';
              } else if (_points >= 500) {
                _fitnessLevel = 'Advanced';
              } else if (_points >= 100) {
                _fitnessLevel = 'Intermediate';
              }
            }
          });
        }
      }
    } catch (e) {
      print('Error loading user data: $e');
      rethrow;
    }
  }

  Future<void> _loadTodayStats() async {
    if (!mounted) return;
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        final studentId = userDoc.data()?['studentId'];
        print('DEBUG: Using studentId: $studentId');
        // Fetch all activities for this user
        final allActivitiesSnapshot = await _firestore
            .collection('tracking')
            .where('studentId', isEqualTo: studentId)
            .get();
        print('DEBUG: Found total activities: \'${allActivitiesSnapshot.docs.length}\'');
        bool hasAnyValidActivity = false;
        int validCount = 0;
        for (var doc in allActivitiesSnapshot.docs) {
          final data = doc.data();
          final startTime = data['startTime'] is Timestamp ? (data['startTime'] as Timestamp).toDate() : null;
          final endTime = data['endTime'] is Timestamp ? (data['endTime'] as Timestamp).toDate() : null;
          final duration = (data['duration'] ?? 0) as int;
          if (startTime != null && endTime != null && endTime.isAfter(startTime) && duration > 0) {
            hasAnyValidActivity = true;
            validCount++;
          }
        }
        print('DEBUG: Valid activities found: $validCount');
        // Today's stats (for other cards)
        final today = DateTime.now();
        final startOfDay = DateTime(today.year, today.month, today.day);
        final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);
        final querySnapshot = await _firestore
            .collection('tracking')
            .where('studentId', isEqualTo: studentId)
            .where('startTime', isGreaterThanOrEqualTo: startOfDay)
            .where('startTime', isLessThanOrEqualTo: endOfDay)
            .get();
        double totalDistance = 0;
        int totalDuration = 0;
        double totalCalories = 0;
        int totalPoints = 0;
        for (var doc in querySnapshot.docs) {
          final data = doc.data();
          totalDistance += (data['distance'] ?? 0).toDouble();
          totalDuration += (data['duration'] ?? 0) as int;
          totalCalories += (data['caloriesBurned'] ?? 0).toDouble();
          totalPoints += (data['pointsEarned'] ?? 0) as int;
        }
        setState(() {
          _totalDistance = totalDistance;
          _totalDurationMinutes = totalDuration;
          _totalCalories = totalCalories;
          _points = totalPoints;
          _hasAnyValidActivity = hasAnyValidActivity;
        });
      }
    } catch (e) {
      print('Error loading today stats: $e');
      // Don't throw here, just log the error
    }
  }

  Future<void> _initMiniMapLocation() async {
    if (!mounted) return;
    try {
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          print('Location services are disabled');
          return;
        }
      }

      PermissionStatus permission = await _location.hasPermission();
      if (permission == PermissionStatus.denied) {
        permission = await _location.requestPermission();
        if (permission != PermissionStatus.granted) {
          print('Location permission denied');
          return;
        }
      }

      await _location.changeSettings(
        accuracy: LocationAccuracy.high,
        interval: 2000,
        distanceFilter: 5,
      );

      LocationData initialLocation = await _location.getLocation();
      if (initialLocation.latitude != null && initialLocation.longitude != null) {
        setState(() {
          _miniCurrentPosition = LatLng(initialLocation.latitude!, initialLocation.longitude!);
          _miniRoutePoints.add(_miniCurrentPosition!);
          _updateMiniPolylines();
        });
      }

      _location.onLocationChanged.listen((LocationData currentLocation) {
        if (!mounted) return;
        if (currentLocation.latitude != null && currentLocation.longitude != null) {
          LatLng latLng = LatLng(currentLocation.latitude!, currentLocation.longitude!);
          if (_miniRoutePoints.isEmpty || _calculateMiniDistance(_miniRoutePoints.last, latLng) > 0.00005) {
            setState(() {
              _miniRoutePoints.add(latLng);
              _updateMiniPolylines();
              _miniCurrentPosition = latLng;
            });
          }
        }
      });
    } catch (e) {
      print('Error initializing location: $e');
      // Don't throw here, just log the error
    }
  }

  void _updateMiniPolylines() {
    if (!mounted) return;
    if (_miniRoutePoints.length >= 2) {
      _miniPolylines = {
        Polyline(
          polylineId: const PolylineId("mini_route"),
          color: Colors.pink,
          width: 5,
          points: _miniRoutePoints,
          patterns: [PatternItem.dash(20), PatternItem.gap(8)],
          geodesic: true,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
        )
      };
    }
  }

  double _calculateMiniDistance(LatLng start, LatLng end) {
    if (!mounted) return 0.0;
    const double earthRadius = 6371;
    double lat1 = start.latitude * pi / 180;
    double lat2 = end.latitude * pi / 180;
    double lon1 = start.longitude * pi / 180;
    double lon2 = end.longitude * pi / 180;
    double dLat = lat2 - lat1;
    double dLon = lon2 - lon1;
    double a = (sin(dLat / 2) * sin(dLat / 2)) + (cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2));
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  @override
  Widget build(BuildContext context) {
    if (!mounted) {
      return Scaffold(
        body: Center(
          child: Lottie.asset('assets/animations/lf30_xz9lhzhx.json', width: 120, height: 120, fit: BoxFit.contain),
        ),
      );
    }

    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Lottie.asset('assets/animations/lf30_xz9lhzhx.json', width: 120, height: 120, fit: BoxFit.contain),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_errorMessage!),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _initializeData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.pink,
                        radius: 25,
                        backgroundImage: (_profileImageUrl != null && _profileImageUrl!.isNotEmpty)
                            ? NetworkImage(_profileImageUrl!)
                            : null,
                        child: (_profileImageUrl == null || _profileImageUrl!.isEmpty)
                            ? const Icon(Icons.person, size: 30, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Hello, $_userName!",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            _fitnessLevel,
                            style: const TextStyle(color: Colors.pink),
                          )
                        ],
                      )
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout, size: 30, color: Colors.pink),
                    tooltip: 'Logout',
                    onPressed: () async {
                      await _auth.signOut();
                      if (mounted) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (context) => const LoginPage()),
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 30),
              
              // Summary Section
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                color: Colors.pink.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _summaryStat("Time Spent", (_totalDurationMinutes ~/ 60).toString(), "min"),
                      const VerticalDivider(thickness: 1, color: Colors.grey),
                      _summaryStat("Distance", _totalDistance.toStringAsFixed(1), "km"),
                      const VerticalDivider(thickness: 1, color: Colors.grey),
                      _summaryStat("Points", _points.toString(), "pts"),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 25),
              
              const Text("Your Progress",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 10),
              
              // Progress and Stats
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Container(
                      height: 206,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.pink, width: 1),
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: _miniCurrentPosition == null
                            ? const Center(child: CircularProgressIndicator())
                            : GoogleMap(
                                initialCameraPosition: CameraPosition(
                                  target: _miniCurrentPosition!,
                                  zoom: 15,
                                ),
                                polylines: _miniPolylines,
                                myLocationEnabled: true,
                                myLocationButtonEnabled: false,
                                zoomControlsEnabled: false,
                                mapToolbarEnabled: false,
                                compassEnabled: false,
                                trafficEnabled: false,
                                buildingsEnabled: false,
                                indoorViewEnabled: false,
                                onMapCreated: (controller) {
                                  _miniMapController = controller;
                                  controller.setMapStyle(_minimalMapStyle);
                                },
                                gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                                  Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
                                },
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Column(
                      children: [
                        _statCard(Icons.local_fire_department, _totalCalories.toStringAsFixed(0), "kcal", "Calories", height: 98),
                        const SizedBox(height: 10),
                        _statCard(
                          Icons.favorite,
                          _hasAnyValidActivity ? "Good" : "Weak",
                          "",
                          "Heart Status",
                          height: 98,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              const Text("Challenges",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 10),

              // Challenges Section
              SizedBox(
                height: 200,
                child: Column(
                  children: [
                    Expanded(
                      child: PageView(
                        padEnds: false,
                        pageSnapping: true,
                        controller: _challengesPageController,
                        children: [
                          // Join Challenge Card
                          Card(
                            elevation: 6,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            margin: const EdgeInsets.only(bottom: 15, right: 8),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                gradient: LinearGradient(
                                  colors: [Colors.pink.shade300, Colors.pink.shade100],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.pink.withOpacity(0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Stack(
                                children: [
                                  Positioned(
                                    right: -20,
                                    bottom: -20,
                                    child: Icon(
                                      Icons.emoji_events,
                                      size: 100,
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Text(
                                          "Join Challenges",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        const Text(
                                          "Challenge yourself and win rewards",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        ElevatedButton(
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(builder: (context) => const ChallengePage()),
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.white,
                                            foregroundColor: Colors.pink,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          ),
                                          child: const Text(
                                            "Browse Challenges",
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // My Challenge Card
                          Card(
                            elevation: 6,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            margin: const EdgeInsets.only(bottom: 15, left: 8),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                gradient: LinearGradient(
                                  colors: [Colors.pink.shade300, Colors.pink.shade100],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.pink.withOpacity(0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Stack(
                                children: [
                                  Positioned(
                                    right: -20,
                                    bottom: -20,
                                    child: Icon(
                                      Icons.emoji_events,
                                      size: 100,
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Text(
                                          "My Challenges",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        const Text(
                                          "Track your progress and achievements",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        ElevatedButton(
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(builder: (context) => const MyChallengesPage()),
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.white,
                                            foregroundColor: Colors.pink,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          ),
                                          child: const Text(
                                            "View Progress",
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SmoothPageIndicator(
                      controller: _challengesPageController,
                      count: 2,
                      effect: WormEffect(
                        dotColor: Colors.grey,
                        activeDotColor: Colors.pink,
                        dotHeight: 10,
                        dotWidth: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
      // Bottom Navigation Bar
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
      ),
    );
  }

  @override
  void dispose() {
    _miniMapController?.dispose();
    _challengesPageController.dispose();
    super.dispose();
  }
}

// Summary Card Widget
class _summaryStat extends StatelessWidget {
  final String label, value, unit;
  const _summaryStat(this.label, this.value, this.unit);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.pink)),
        const SizedBox(height: 5),
        Text("$value $unit",
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
        Text(label, style: const TextStyle(fontSize: 12))
      ],
    );
  }
}

// Stat Card Widget
class _statCard extends StatelessWidget {
  final IconData icon;
  final String value, unit, label;
  final double height;

  const _statCard(this.icon, this.value, this.unit, this.label, {this.height = 98});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.pink, width: 1),
        color: Colors.pink.shade50,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.pink, size: 28),
          const SizedBox(height: 3),
          Text("$value $unit",
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          Text(label, style: const TextStyle(fontSize: 12), textAlign: TextAlign.center)
        ],
      ),
    );
  }
}
