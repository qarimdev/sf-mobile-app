// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitness_app/pages/home_page.dart';
import 'package:fitness_app/pages/activities.dart';
import 'package:fitness_app/pages/play.dart';
import 'package:fitness_app/pages/account.dart';
import 'package:fitness_app/widgets/bottom_nav_bar.dart'; // Import reusable BottomNavBar
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';

class LeaderboardsPage extends StatefulWidget {
  const LeaderboardsPage({super.key});

  @override
  State<LeaderboardsPage> createState() => _LeaderboardsPageState();
}

class _LeaderboardsPageState extends State<LeaderboardsPage> {
  int _currentIndex = 3;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> students = [];
  bool isLoading = true;
  String filter = 'Total KM';
  double _podiumOpacity = 0.0;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetchStudents();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final currentOffset = _scrollController.position.pixels;
    print('SCROLL OFFSET: $currentOffset'); // DEBUG PRINT
    print('MAX SCROLL: ${_scrollController.position.maxScrollExtent}'); // DEBUG PRINT
    setState(() {
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh leaderboard data when returning to this page
    _fetchStudents();
  }

  Future<void> _fetchStudents() async {
    setState(() {
      isLoading = true;
      _podiumOpacity = 0.0; // Reset opacity before loading new data
    });
    try {
      // Fetch all leaderboard docs ending with _distance or _time
      final suffix = filter == 'Total KM' ? '_distance' : '_time';
      final querySnapshot = await _firestore
        .collection('leaderboards')
        .get();
      // Filter docs by suffix and sort by startDate descending
      final docs = querySnapshot.docs
        .where((doc) => doc.id.endsWith(suffix))
        .toList();
      docs.sort((a, b) {
        final aStart = a.data()['startDate'] is Timestamp ? a.data()['startDate'].toDate() : DateTime.tryParse(a.data()['startDate'].toString()) ?? DateTime(1970);
        final bStart = b.data()['startDate'] is Timestamp ? b.data()['startDate'].toDate() : DateTime.tryParse(b.data()['startDate'].toString()) ?? DateTime(1970);
        return bStart.compareTo(aStart);
      });
      if (docs.isEmpty) {
        print('No leaderboard documents found for $suffix');
        setState(() {
          students = [];
          isLoading = false;
        });
        return;
      }
      final latestDoc = docs.first;
      final data = latestDoc.data();
      print('Using leaderboard doc: ${latestDoc.id}');
      print('Leaderboard doc data: $data');
      final entries = data['entries'] ?? [];
      print('Entries array: $entries');
      
      // Clean up entries with invalid studentIds (deleted users)
      final validEntries = <dynamic>[];
      for (var entry in entries) {
        final studentId = entry['studentId'] ?? '';
        if (studentId.isNotEmpty) {
          // Check if user still exists
          final userQuery = await _firestore
              .collection('users')
              .where('studentId', isEqualTo: studentId)
              .get();
          if (userQuery.docs.isNotEmpty) {
            validEntries.add(entry);
          } else {
            print('Removing entry for deleted user: $studentId');
          }
        }
      }
      
      // Update leaderboard if we removed invalid entries
      if (validEntries.length != entries.length) {
        print('Updating leaderboard doc ${latestDoc.id} with ${validEntries.length} valid entries');
        await latestDoc.reference.update({'entries': validEntries});
      }
      
      // Group by user ID and sum totalDistance and totalTimeSpent
      final Map<String, Map<String, dynamic>> grouped = {};
      for (var entry in validEntries) {
        final id = entry['studentId'] ?? '';
        if (id.isEmpty) continue;
        final name = entry['name'] ?? 'Unknown';
        final course = entry['course'] ?? '-';
        final totalDistance = (entry['totalDistance'] ?? entry['totalDistance'] ?? 0).toDouble();
        final totalTimeSpent = (entry['totalDuration'] ?? entry['totalTime'] ?? 0).toDouble();
        if (!grouped.containsKey(id)) {
          grouped[id] = {
            'id': id,
            'name': name,
            'course': course,
            'totalDistance': totalDistance,
            'totalTimeSpent': totalTimeSpent,
          };
        } else {
          grouped[id]!['totalDistance'] += totalDistance;
          grouped[id]!['totalTimeSpent'] += totalTimeSpent;
        }
      }
      final leaderboardList = grouped.values.toList();
      leaderboardList.sort((a, b) {
        if (filter == 'Total KM') {
          return b['totalDistance'].compareTo(a['totalDistance']);
        } else {
          return b['totalTimeSpent'].compareTo(a['totalTimeSpent']);
        }
      });
      print('Leaderboard list to display: $leaderboardList');
      setState(() {
        students = leaderboardList;
        isLoading = false;
      });
      // Trigger fade-in after data is loaded
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          setState(() {
            _podiumOpacity = 1.0;
          });
        }
      });
    } catch (e) {
      print('Error fetching leaderboard: $e');
      setState(() {
        isLoading = false;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Leaderboards", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                  IconButton(
                    onPressed: _fetchStudents,
                    icon: const Icon(Icons.refresh, color: Colors.black, size: 28),
                  ),
                ],
              ),
            ),
            Text(
              "${_getMonthName(DateTime.now().month)} ${DateTime.now().year}",
              style: const TextStyle(fontSize: 16, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: Colors.pink.shade50,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                children: [
                  _buildToggleButton('Total KM', filter == 'Total KM'),
                  _buildToggleButton('Total Time', filter == 'Total Time'),
                ],
              ),
            ),
                        const SizedBox(height: 18),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  children: [
                    
                                      // Podium
                  if (!isLoading && students.isNotEmpty)
                    _buildPodium(students),
                    const SizedBox(height: 10),
                    // Student cards
                    if (isLoading)
                      const Center(child: CircularProgressIndicator())
                    else
                      ...List.generate(students.length, (index) {
                        final student = students[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                          child: _buildLeaderboardCard(student, index),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
      ),
    );
  }

  Widget _buildToggleButton(String label, bool selected) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            filter = label;
          });
          _fetchStudents();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.pink : Colors.pink.shade50, // Use light pink for unselected
            borderRadius: BorderRadius.circular(30),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.pink,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPodium(List<Map<String, dynamic>> students) {
    final podium = <Widget>[];
    if (students.length >= 2) {
      podium.add(_buildPodiumPlace(students[1], 2));
    }
    podium.add(_buildPodiumPlace(students[0], 1));
    if (students.length >= 3) {
      podium.add(_buildPodiumPlace(students[2], 3));
    }
    return AnimatedOpacity(
      opacity: _podiumOpacity,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeIn,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: podium,
        ),
      ),
    );
  }

  Widget _buildPodiumPlace(Map<String, dynamic> student, int place) {
    final colors = [Colors.pink, Colors.pink.shade300, Colors.pink.shade100];
    final heights = [90.0, 70.0, 60.0];
    final idx = place - 1;
    return Column(
      key: ValueKey('podium_${student['id']}'),
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            FutureBuilder<QuerySnapshot>(
              key: ValueKey('podium_${student['id']}'),
              future: FirebaseFirestore.instance
                  .collection('users')
                  .where('studentId', isEqualTo: student['id'])
                  .get(),
              builder: (context, snapshot) {
                String? profileUrl; // Always reset to null
                if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                  final doc = snapshot.data!.docs.first;
                  final docData = doc.data() as Map<String, dynamic>?;
                  if (docData != null && docData['profilePictureUrl'] != null && (docData['profilePictureUrl'] as String).isNotEmpty) {
                    profileUrl = docData['profilePictureUrl'];
                  }
                }
                return CircleAvatar(
                  radius: 32,
                  backgroundColor: colors[idx],
                  backgroundImage: (profileUrl != null && profileUrl.isNotEmpty)
                      ? NetworkImage(profileUrl, headers: {'Cache-Control': 'no-cache'})
                      : null,
                  child: (profileUrl == null || profileUrl.isEmpty)
                      ? const Icon(Icons.person, color: Colors.white, size: 36)
                      : null,
                );
              },
            ),
            Positioned(
              bottom: -8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 2)],
                ),
                child: Text(
                  place.toString(),
                  style: TextStyle(
                    color: colors[idx],
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: 54,
          height: heights[idx],
          decoration: BoxDecoration(
            color: colors[idx],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                filter == 'Total KM'
                    ? '${student['totalDistance'].toStringAsFixed(1)} KM'
                    : '${(student['totalTimeSpent'] / 60).toStringAsFixed(0)} MIN',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          student['name'],
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        Text(
          student['course'],
          style: const TextStyle(color: Colors.black54, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildLeaderboardCard(Map<String, dynamic> student, int index) {
    final isTop3 = index < 3;
    final cardColor = isTop3
        ? [Colors.pink, Colors.pink.shade300, Colors.pink.shade100][index]
        : Colors.white;
    final textColor = isTop3 ? Colors.white : Colors.black;
    return Container(
      key: ValueKey('card_${student['id']}'),
      margin: const EdgeInsets.only(bottom: 2), // Thinner card
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          if (isTop3)
            BoxShadow(
              color: Colors.pink.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
        ],
        border: Border.all(color: Colors.pink.shade50, width: 2),
      ),
      child: ListTile(
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: FutureBuilder<QuerySnapshot>(
            key: ValueKey('card_${student['id']}'),
            future: FirebaseFirestore.instance
                .collection('users')
                .where('studentId', isEqualTo: student['id'])
                .get(),
            builder: (context, snapshot) {
              String? profileUrl; // Always reset to null
              if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                final doc = snapshot.data!.docs.first;
                final docData = doc.data() as Map<String, dynamic>?;
                if (docData != null && docData['profilePictureUrl'] != null && (docData['profilePictureUrl'] as String).isNotEmpty) {
                  profileUrl = docData['profilePictureUrl'];
                }
              }
              return CircleAvatar(
                radius: 16, // Thinner card avatar
                backgroundColor: Colors.pink.shade100,
                backgroundImage: (profileUrl != null && profileUrl.isNotEmpty)
                    ? NetworkImage(profileUrl, headers: {'Cache-Control': 'no-cache'})
                    : null,
                child: (profileUrl == null || profileUrl.isEmpty)
                    ? const Icon(Icons.person, color: Colors.white, size: 16)
                    : null,
              );
            },
          ),
        ),
        title: Row(
          children: [
            Text(
              (index + 1).toString(),
              style: TextStyle(
                color: isTop3 ? Colors.white : Colors.pink,
                fontWeight: FontWeight.bold,
                fontSize: 14, // Thinner card font
              ),
            ),
            const SizedBox(width: 6), // Thinner card spacing
            Text(
              student['name'],
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 12, // Thinner card font
              ),
            ),
          ],
        ),
        subtitle: Text(
          student['course'],
          style: TextStyle(
            color: isTop3 ? Colors.white70 : Colors.black54,
            fontSize: 10, // Thinner card font
          ),
        ),
        trailing: Text(
          filter == 'Total KM'
              ? '${student['totalDistance'].toStringAsFixed(1)} KM'
              : '${(student['totalTimeSpent'] / 60).toStringAsFixed(0)} MIN',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 12, // Thinner card font
          ),
        ),
      ),
    );
  }
}
