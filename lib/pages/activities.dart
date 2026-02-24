// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import 'package:fitness_app/pages/home_page.dart'; // Import Main Page
import 'package:fitness_app/pages/play.dart'; // Import PlayPage
import 'package:fitness_app/pages/leaderboards.dart'; // Import Leaderboards Page
import 'package:fitness_app/pages/account.dart'; // Import Account Page
import 'package:fitness_app/widgets/bottom_nav_bar.dart'; // Import reusable BottomNavBar
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ActivitiesPage extends StatefulWidget {
  const ActivitiesPage({super.key});

  @override
  _ActivitiesPageState createState() => _ActivitiesPageState();
}

class _ActivitiesPageState extends State<ActivitiesPage> {
  int _currentIndex = 1; // Set default page to Activities (index 1)
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isLoading = true;
  int _selectedWeek = 1; // Track selected week
  int _previousSelectedWeek = 1; // For slide direction
  Map<String, dynamic>? _weeklyStats;
  Map<String, dynamic>? _previousWeekStats;
  double _totalDistance = 0;
  int _totalDuration = 0;
  double _totalCalories = 0;
  int _totalPoints = 0;
  int _totalSteps = 0;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now().day;
    if (today >= 1 && today <= 8) {
      _selectedWeek = 1;
    } else if (today >= 9 && today <= 15) {
      _selectedWeek = 2;
    } else if (today >= 16 && today <= 23) {
      _selectedWeek = 3;
    } else {
      _selectedWeek = 4;
    }
    _loadData();
  }

  Future<void> _loadData() async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        // Get user data to get studentId
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        final userData = userDoc.data();
        final studentId = userData?['studentId'] as String?;

        if (studentId != null) {
          // Load current week's data
          await _loadWeeklyData(studentId, _selectedWeek, isCurrent: true);
          // Load previous week's data for comparison
          await _loadWeeklyData(studentId, _selectedWeek - 1, isCurrent: false);
        }
      } catch (e) {
        print('Error loading activities data: $e');
        setState(() {
          _isLoading = false;
        });
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadWeeklyData(String studentId, int weekNumber, {bool isCurrent = true}) async {
    final now = DateTime.now();
    final year = now.year;
    final month = now.month;
    DateTime weekStart, weekEnd;
    if (weekNumber == 1) {
      weekStart = DateTime(year, month, 1);
      weekEnd = DateTime(year, month, 9); // 1-8 inclusive
    } else if (weekNumber == 2) {
      weekStart = DateTime(year, month, 9);
      weekEnd = DateTime(year, month, 16); // 9-15 inclusive
    } else if (weekNumber == 3) {
      weekStart = DateTime(year, month, 16);
      weekEnd = DateTime(year, month, 24); // 16-23 inclusive
    } else if (weekNumber == 4) {
      weekStart = DateTime(year, month, 24);
      final lastDay = DateTime(year, month + 1, 0).day;
      weekEnd = DateTime(year, month, lastDay + 1); // 24 to end of month inclusive
    } else {
      // If weekNumber is out of range, set to empty range
      weekStart = DateTime(year, month, 1);
      weekEnd = DateTime(year, month, 1);
    }
    print('DEBUG: week $weekNumber, weekStart: $weekStart, weekEnd: $weekEnd');

    final activitiesSnapshot = await _firestore
        .collection('tracking')
        .where('studentId', isEqualTo: studentId)
        .where('startTime', isGreaterThanOrEqualTo: weekStart)
        .where('startTime', isLessThan: weekEnd)
        .get();
    double totalDistance = 0;
    int totalDuration = 0;
    double totalCalories = 0;
    int totalPoints = 0;
    int totalSteps = 0;
    for (var doc in activitiesSnapshot.docs) {
      final data = doc.data();
      final startTime = data['startTime'] is Timestamp ? (data['startTime'] as Timestamp).toDate() : data['startTime'];
      print('DEBUG: Activity startTime: $startTime');
      totalDistance += (data['distance'] ?? 0).toDouble();
      totalDuration += (data['duration'] ?? 0) as int;
      totalCalories += (data['caloriesBurned'] ?? 0).toDouble();
      totalPoints += (data['pointsEarned'] ?? 0) as int;
      totalSteps += (data['steps'] ?? 0) as int;
    }
    if (isCurrent) {
      setState(() {
        _totalDistance = totalDistance;
        _totalDuration = totalDuration;
        _totalCalories = totalCalories;
        _totalPoints = totalPoints;
        _totalSteps = totalSteps;
      });
    } else {
      setState(() {
        _previousWeekStats = {
          'distance': totalDistance,
          'duration': totalDuration,
          'calories': totalCalories,
          'points': totalPoints,
          'steps': totalSteps,
        };
      });
    }
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }


  double _calculatePercentageChange(double current, double previous) {
    if (previous == 0) {
      if (current > 0) return 100.0; // If current has value but previous was 0, it's 100% increase
      return 0.0; // Both are zero
    }
    return ((current - previous) / previous) * 100;
  }

  double _calculatePace(double duration, double distance) {
    if (distance == 0) return 0;
    // Pace in minutes per kilometer
    return (duration / 60) / distance;
  }

  Widget _buildComparisonIndicator(double current, double previous, String label) {
    final percentageChange = _calculatePercentageChange(current, previous);
    final isPositive = percentageChange >= 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          current.toStringAsFixed(1),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        if (previous == 0 && current == 0)
          Flexible(
            child: Text(
              'No activity last week',
              style: TextStyle(color: Colors.grey[600], fontSize: 9),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          )
        else if (previous == 0 && current > 0)
          Flexible(
            child: Text(
              'New activity',
              style: TextStyle(color: Colors.green, fontSize: 9, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          )
        else
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                color: isPositive ? Colors.green : Colors.red,
                size: 12,
              ),
              Flexible(
                child: Text(
                  '${percentageChange.abs().toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: isPositive ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
      ],
    );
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

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Your Activities',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Section
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.pink.shade50, Colors.pink.shade100],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.pink.withOpacity(0.2),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                  border: Border.all(
                    color: Colors.pink.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_today,
                          color: Colors.pink,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_getMonthName(DateTime.now().month)} ${DateTime.now().year}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.pink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    // Week Selector with horizontal scroll
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(4, (index) {
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _previousSelectedWeek = _selectedWeek;
                                _selectedWeek = index + 1;
                              });
                              _loadData();
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: _selectedWeek == index + 1
                                    ? Colors.pink
                                    : Colors.white.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: _selectedWeek == index + 1
                                    ? [
                                        BoxShadow(
                                          color: Colors.pink.withOpacity(0.4),
                                          blurRadius: 10,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : [
                                        BoxShadow(
                                          color: Colors.grey.withOpacity(0.2),
                                          blurRadius: 5,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                border: Border.all(
                                  color: _selectedWeek == index + 1
                                      ? Colors.pink.shade300
                                      : Colors.pink.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                'Week ${index + 1}',
                                style: TextStyle(
                                  color: _selectedWeek == index + 1
                                      ? Colors.white
                                      : Colors.pink,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // AnimatedSwitcher for stats section
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  final isForward = _selectedWeek >= _previousSelectedWeek;
                  final offsetTween = Tween<Offset>(
                    begin: isForward ? const Offset(1, 0) : const Offset(-1, 0),
                    end: Offset.zero,
                  );
                  return SlideTransition(
                    position: offsetTween.animate(animation),
                    child: child,
                  );
                },
                child: Column(
                  key: ValueKey(_selectedWeek),
                  children: [
                    // Previous Stats Cards
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Points',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 10,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 5),
                                  _buildComparisonIndicator(
                                    _totalPoints.toDouble(),
                                    _previousWeekStats?['points']?.toDouble() ?? 0,
                                    'Points',
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              height: 50,
                              width: 1,
                              color: Colors.pink.withOpacity(0.3),
                            ),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Steps',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 10,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 5),
                                  _buildComparisonIndicator(
                                    _totalSteps.toDouble(),
                                    0, // No previous steps comparison for now
                                    'Steps',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    // Weekly Stats Grid
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 15,
                      crossAxisSpacing: 15,
                      childAspectRatio: 1.2,
                      children: [
                        _buildStatCard(
                          'Calories',
                          _totalCalories,
                          _previousWeekStats?['calories']?.toDouble() ?? 0,
                          Icons.local_fire_department,
                          Colors.orange,
                        ),
                        _buildStatCard(
                          'Distance',
                          _totalDistance,
                          _previousWeekStats?['distance']?.toDouble() ?? 0,
                          Icons.directions_walk,
                          Colors.blue,
                        ),
                        _buildStatCard(
                          'Time',
                          (_totalDuration / 60),
                          (_previousWeekStats?['duration']?.toDouble() ?? 0) / 60,
                          Icons.access_time,
                          Colors.purple,
                        ),
                        _buildStatCard(
                          'Pace',
                          _calculatePace(
                            _totalDuration.toDouble(),
                            _totalDistance,
                          ),
                          _calculatePace(
                            _previousWeekStats?['duration']?.toDouble() ?? 0,
                            _previousWeekStats?['distance']?.toDouble() ?? 0,
                          ),
                          Icons.speed,
                          Colors.green,
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    double current,
    double previous,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 5),
            Text(
              title,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 5),
            _buildComparisonIndicator(current, previous, title),
          ],
        ),
      ),
    );
  }
}
