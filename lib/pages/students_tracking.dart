// ignore_for_file: depend_on_referenced_packages

import 'package:fitness_app/pages/admin.dart';
import 'package:flutter/material.dart';
import 'package:fitness_app/pages/admin_manage.dart';
import 'package:fitness_app/pages/admin_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StudentsTrackingPage extends StatefulWidget {
  const StudentsTrackingPage({super.key});

  @override
  _StudentsTrackingPageState createState() => _StudentsTrackingPageState();
}

class _StudentsTrackingPageState extends State<StudentsTrackingPage> {
  String filter = 'Total Distance';
  int _currentIndex = 1;
  List<Map<String, dynamic>> students = [];
  bool isLoading = true;
  String selectedCourse = 'All';

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  Future<void> _fetchStudents() async {
    try {
      setState(() {
        isLoading = true;
      });

      final studentsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'student')
          .get();

      final List<Map<String, dynamic>> studentsList = [];
      final Set<String> courses = {};
      for (var doc in studentsSnapshot.docs) {
        final studentData = doc.data();
        final course = studentData['course'] ?? '-';
        courses.add(course);
        final studentId = studentData['studentId'] ?? '';
        final profilePictureUrl = studentData['profilePictureUrl'] ?? '';
        final activitiesSnapshot = await FirebaseFirestore.instance
            .collection('tracking')
            .where('studentId', isEqualTo: studentId)
            .get();
        double totalDistance = 0;
        double totalTimeSpent = 0;
        for (var activity in activitiesSnapshot.docs) {
          final activityData = activity.data();
          totalDistance += (activityData['distance'] ?? 0).toDouble();
          totalTimeSpent += (activityData['duration'] ?? 0) as num;
        }
        studentsList.add({
          'id': doc.id,
          'name': studentData['name'] ?? 'Unknown',
          'email': studentData['email'] ?? '',
          'course': course,
          'totalDistance': totalDistance,
          'totalTimeSpent': totalTimeSpent,
          'points': studentData['points'] ?? 0,
          'profilePictureUrl': profilePictureUrl,
        });
      }
      studentsList.sort((a, b) {
        if (filter == 'Total Distance') {
          return b['totalDistance'].compareTo(a['totalDistance']);
        } else {
          return b['totalTimeSpent'].compareTo(a['totalTimeSpent']);
        }
      });
      setState(() {
        students = studentsList;
        isLoading = false;
        _availableCourses = ['All', ...courses.toList()..sort()];
      });
    } catch (e) {
      print('Error fetching students: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  List<String> _availableCourses = ['All'];

  List<Map<String, dynamic>> get filteredStudents {
    if (selectedCourse == 'All') return students;
    return students.where((s) => s['course'] == selectedCourse).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: const [
                      CircleAvatar(
                        backgroundColor: Colors.pinkAccent,
                        child: Icon(Icons.people, color: Colors.white),
                      ),
                      SizedBox(width: 10),
                      Text("Students Tracking", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            // Course Filter Chips
            Container(
              height: 44,
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _availableCourses.length,
                itemBuilder: (context, index) {
                  final course = _availableCourses[index];
                  final isSelected = course == selectedCourse;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(course),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            selectedCourse = course;
                          });
                        }
                      },
                      backgroundColor: Colors.grey[200],
                      selectedColor: Colors.pink,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            ),
            // Filter Dropdown
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  const Text(
                    "Sort by:",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 10),
                  DropdownButton<String>(
                    value: filter,
                    items: const [
                      DropdownMenuItem(
                        value: 'Total Distance',
                        child: Text('Total Distance'),
                      ),
                      DropdownMenuItem(
                        value: 'Total Time Spent',
                        child: Text('Total Time Spent'),
                      ),
                    ],
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        setState(() {
                          filter = newValue;
                        });
                        _fetchStudents();
                      }
                    },
                  ),
                ],
              ),
            ),
            // Students List
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: filteredStudents.length,
                      itemBuilder: (context, index) {
                        final student = filteredStudents[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey, width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            dense: true,
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor: Colors.pinkAccent,
                              backgroundImage: (student['profilePictureUrl'] != null && student['profilePictureUrl'].toString().isNotEmpty)
                                  ? NetworkImage(student['profilePictureUrl'])
                                  : null,
                              child: (student['profilePictureUrl'] == null || student['profilePictureUrl'].toString().isEmpty)
                                  ? Text(
                                      student['name'][0].toUpperCase(),
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                    )
                                  : null,
                            ),
                            title: Text(
                              student['name'],
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(student['email'], style: const TextStyle(fontSize: 11)),
                                Text(student['course'], style: const TextStyle(color: Colors.pink, fontWeight: FontWeight.bold, fontSize: 11)),
                                const SizedBox(height: 2),
                                Text(
                                  filter == 'Total Distance'
                                      ? 'Total Distance: ${student['totalDistance'].toStringAsFixed(2)} km'
                                      : 'Total Time: ${(student['totalTimeSpent'] / 60).toStringAsFixed(0)} minutes',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                Text('Points: ${student['points']}', style: const TextStyle(fontSize: 11)),
                              ],
                            ),
                            trailing: IconButton(
                              iconSize: 20,
                              icon: const Icon(Icons.visibility, color: Colors.pink),
                              onPressed: () {
                                // TODO: Navigate to student details page
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Student details page coming soon')),
                                );
                              },
                            ),
                          ),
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
              MaterialPageRoute(builder: (context) => const AdminDashboard()),
            );
          } else if (index == 1) {
            // Stay on Students Tracking
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => AdminManagePage()),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const AdminProfPage()),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: "",
          ),
        ],
      ),
    );
  }
}
