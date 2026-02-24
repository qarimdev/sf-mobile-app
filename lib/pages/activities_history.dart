import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/models.dart';
import 'package:fitness_app/pages/home_page.dart'; // Import Main Page
import 'package:fitness_app/pages/activities.dart'; // Import ActivitiesPage
import 'package:fitness_app/pages/play.dart'; // Import PlayPage
import 'package:fitness_app/pages/leaderboards.dart'; // Import Leaderboards Page
import 'package:fitness_app/pages/account.dart'; // Import Account Page
import 'package:fitness_app/services/firebase_service.dart';

class ActivitiesHistoryPage extends StatefulWidget {
  const ActivitiesHistoryPage({super.key});

  @override
  _ActivitiesHistoryPageState createState() => _ActivitiesHistoryPageState();
}

class _ActivitiesHistoryPageState extends State<ActivitiesHistoryPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  int _currentIndex = 4; 

  Stream<List<ActivityModel>> _getUserActivities() {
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
              final activitiesSnapshot = await _firestore
                  .collection('tracking')
                  .where('studentId', isEqualTo: studentId)
                  .orderBy('startTime', descending: true)
                  .get();
              
              return activitiesSnapshot.docs
                  .map((doc) => ActivityModel.fromFirestore(doc))
                  .toList();
            }
            return <ActivityModel>[];
          });
    }
    return Stream.value([]);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds ~/ 60);
    return '$minutes min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.pink),
          onPressed: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const AccountPage()),
            );
          },
        ),
        title: const Text(
          'Activities History',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.pink),
            onPressed: () {
              setState(() {});
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Section Title
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 15, 20, 5),
              child: Row(
                children: const [
                  Icon(Icons.track_changes, color: Colors.pink, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Past Tracking',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<ActivityModel>>(
                stream: _getUserActivities(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Error: ${snapshot.error}'),
                    );
                  }

                  // Improved filter: only show finished activities with valid times and positive duration
                  final activities = (snapshot.data ?? [])
                      .where((activity) =>
                          activity.endTime != null &&
                          activity.endTime.isAfter(activity.startTime) &&
                          activity.duration > 0)
                      .toList();

                  if (activities.isEmpty) {
                    return const Center(
                      child: Text(
                        'No activities recorded yet',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: activities.length,
                    separatorBuilder: (context, index) => const Divider(
                      color: Colors.pinkAccent,
                      thickness: 1.2,
                      height: 16,
                      indent: 10,
                      endIndent: 10,
                    ),
                    itemBuilder: (context, index) {
                      final activity = activities[index];
                      return Card(
                        elevation: 5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Colors.pinkAccent, width: 1.2),
                        ),
                        color: Colors.pink.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(8), // Reduced padding for thinner card
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        activity.type,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _formatDate(activity.startTime),
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Removed delete icon and arrow
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _buildStatColumn('Distance', '${activity.distance.toStringAsFixed(1)} km'),
                                  Container(
                                    height: 32,
                                    width: 1,
                                    color: Colors.pinkAccent.withOpacity(0.4),
                                  ),
                                  _buildStatColumn('Time', _formatDuration(activity.duration)),
                                  Container(
                                    height: 32,
                                    width: 1,
                                    color: Colors.pinkAccent.withOpacity(0.4),
                                  ),
                                  _buildStatColumn('Pace', '${activity.pace.toStringAsFixed(1)} min/km'),
                                  Container(
                                    height: 32,
                                    width: 1,
                                    color: Colors.pinkAccent.withOpacity(0.4),
                                  ),
                                  _buildStatColumn('Calories', '${activity.caloriesBurned.toStringAsFixed(0)} kcal'),
                                ],
                              ),
                              if (activity.routeData.isNotEmpty)
                                Column(
                                  children: [
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: SizedBox(
                                          height: 120,
                                          child: GoogleMap(
                                            initialCameraPosition: CameraPosition(
                                              target: activity.routeData.isNotEmpty
                                                  ? LatLng(
                                                      (activity.routeData.first['latitude'] as num?)?.toDouble() ?? 0.0,
                                                      (activity.routeData.first['longitude'] as num?)?.toDouble() ?? 0.0,
                                                    )
                                                  : const LatLng(0.0, 0.0),
                                              zoom: 15,
                                            ),
                                            polylines: {
                                              Polyline(
                                                polylineId: PolylineId(activity.id),
                                                points: activity.routeData
                                                    .whereType<Map<String, dynamic>>()
                                                    .map((point) => LatLng(
                                                          (point['latitude'] as num?)?.toDouble() ?? 0.0,
                                                          (point['longitude'] as num?)?.toDouble() ?? 0.0,
                                                        ))
                                                    .toList(),
                                                color: Colors.pink,
                                                width: 5,
                                              ),
                                            },
                                            zoomControlsEnabled: false,
                                            mapToolbarEnabled: false,
                                            scrollGesturesEnabled: false,
                                            zoomGesturesEnabled: false,
                                            rotateGesturesEnabled: false,
                                            tiltGesturesEnabled: false,
                                            myLocationButtonEnabled: false,
                                          ),
                                        ),
                                      ),
                                    ],
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        selectedItemColor: Colors.pink,
        unselectedItemColor: Colors.grey,
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });

          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const MainPage()),
            );
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const ActivitiesPage()),
            );
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const PlayPage()),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LeaderboardsPage()),
            );
          } else if (index == 4) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const AccountPage()),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_rounded),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_fire_department),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: CircleAvatar(
              backgroundColor: Colors.pink,
              radius: 24,
              child: Icon(Icons.play_arrow, color: Colors.white),
            ),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: "",
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 14, // Reduced font size for thinner card
            fontWeight: FontWeight.bold,
            color: Colors.pink,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2), // Reduced spacing
        Text(
          label,
          style: const TextStyle(
            fontSize: 10, // Reduced font size for thinner card
            color: Colors.grey,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }
}
