// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import 'package:fitness_app/pages/home_page.dart'; // Import Main Page
import 'package:fitness_app/pages/activities.dart'; // Import ActivitiesPage
import 'package:fitness_app/pages/play.dart'; // Import PlayPage
import 'package:fitness_app/pages/leaderboards.dart'; // Import Leaderboards Page
import 'package:fitness_app/pages/account_user.dart'; // Import User Page
import 'package:fitness_app/pages/rewards.dart'; // Import Rewards Page
import 'package:fitness_app/pages/login_page.dart'; // Import LoginPage
import 'package:fitness_app/pages/activities_history.dart'; // Import new Activities History page
import 'package:fitness_app/pages/help_support.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitness_app/pages/points_history.dart'; // Import Points History Page
import 'package:fitness_app/widgets/bottom_nav_bar.dart'; // Import reusable BottomNavBar

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  _AccountPageState createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  int _currentIndex = 4; // Set default page to Account (index 4)
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _deleteAllUserData(String userId, String? studentId) async {
    try {
      print('Starting deletion for user: $userId, studentId: $studentId');
      // Delete leaderboard entries from leaderboards collection
      final leaderboardDocs = await _firestore
          .collection('leaderboards')
          .get();
      for (var doc in leaderboardDocs.docs) {
        final data = doc.data();
        final rawEntries = data['entries'];
        final entries = (rawEntries is List) ? rawEntries : [];
        final updatedEntries = entries.where((entry) =>
          entry is Map<String, dynamic> && entry['studentId'] != studentId
        ).toList();
        if (updatedEntries.length != entries.length) {
          print('Removing entries for studentId: $studentId from leaderboard doc: ${doc.id}');
          await doc.reference.update({'entries': updatedEntries});
        }
      }
      // Delete user points entries
      final pointsEntries = await _firestore
          .collection('user_points')
          .where('userId', isEqualTo: userId)
          .get();
      for (var doc in pointsEntries.docs) {
        await doc.reference.delete();
      }
      // Delete tracking entries (by studentId)
      if (studentId != null) {
        final trackingEntries = await _firestore
            .collection('tracking')
            .where('studentId', isEqualTo: studentId)
            .get();
        print('Found ${trackingEntries.docs.length} tracking entries to delete');
        for (var doc in trackingEntries.docs) {
          await doc.reference.delete();
        }
        // Delete fitness stats
        try {
          await _firestore.collection('fitness_stats').doc(studentId).delete();
        } catch (e) {
          print('No fitness stats found for studentId: $studentId');
        }
      }
      // Delete points history
      final pointsHistoryEntries = await _firestore
          .collection('points_history')
          .where('userId', isEqualTo: userId)
          .get();
      for (var doc in pointsHistoryEntries.docs) {
        await doc.reference.delete();
      }
      // Delete goals
      final goalsEntries = await _firestore
          .collection('goals')
          .where('userId', isEqualTo: userId)
          .get();
      for (var doc in goalsEntries.docs) {
        await doc.reference.delete();
      }
      // Delete redemptions
      final redemptionsEntries = await _firestore
          .collection('redemptions')
          .where('userId', isEqualTo: userId)
          .get();
      for (var doc in redemptionsEntries.docs) {
        await doc.reference.delete();
      }
      // Delete user document
      await _firestore.collection('users').doc(userId).delete();
      print('Successfully deleted all data for user: $userId');
    } catch (e) {
      print('Error deleting user data: $e');
      throw e;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Account', style: TextStyle(fontWeight: FontWeight.bold)),
        automaticallyImplyLeading: false,
        centerTitle: true,
        // Optionally, set system overlay style for status bar
      ),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: _firestore.collection('users').doc(_auth.currentUser?.uid).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Something went wrong'));
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final userData = snapshot.data?.data() as Map<String, dynamic>?;
            if (userData == null) {
              return const Center(child: Text('No user data found'));
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.pinkAccent,
                      backgroundImage: (userData['profilePictureUrl'] != null && userData['profilePictureUrl'].toString().isNotEmpty)
                          ? NetworkImage(userData['profilePictureUrl'])
                          : null,
                      child: (userData['profilePictureUrl'] == null || userData['profilePictureUrl'].toString().isEmpty)
                          ? Text(
                              userData['name']?.substring(0, 1).toUpperCase() ?? '',
                              style: const TextStyle(fontSize: 40, color: Colors.white),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      userData['name'] ?? 'User',
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Center(
                    child: Text(
                      userData['email'] ?? '',
                      style: TextStyle(color: Colors.grey[600], fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 30), // Reduced from 30 to 16
                  _buildSectionTitle('General Settings'),
                  _buildSettingOption(
                    icon: Icons.person,
                    title: 'Your Profile',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const AccountUserPage()),
                      );
                    },
                  ),
                  _buildSettingOption(
                    icon: Icons.history,
                    title: 'Activities History',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ActivitiesHistoryPage()),
                      );
                    },
                  ),
                  _buildSettingOption(
                    icon: Icons.card_giftcard,
                    title: 'Rewards',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const RewardsPage()),
                      );
                    },
                  ),
                  _buildSettingOption(
                    icon: Icons.history_toggle_off,
                    title: 'Points History',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const PointsHistoryPage()),
                      );
                    },
                  ),
                  _buildSettingOption(
                    icon: Icons.help_outline,
                    title: 'Help & Support',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const HelpSupportPage()),
                      );
                    },
                  ),
                  _buildSettingOption(
                    icon: Icons.delete_forever,
                    title: 'Delete Account',
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Delete Account'),
                          content: const Text('Are you sure you want to delete your account?\n\nAll your data (activities, points, leaderboard, goals, and more) will be permanently deleted. This action cannot be undone.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Delete', style: TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        try {
                          final user = _auth.currentUser;
                          if (user != null) {
                            // Show loading indicator
                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (context) => const Center(
                                child: CircularProgressIndicator(),
                              ),
                            );
                            
                            try {
                              final userDoc = await _firestore.collection('users').doc(user.uid).get();
                              final studentId = userDoc.data()?['studentId'] as String?;
                              
                              // Delete all user data from Firestore first
                              await _deleteAllUserData(user.uid, studentId);
                              
                              // Close loading dialog
                              if (mounted) {
                                Navigator.pop(context);
                              }
                              
                              // Delete user from Firebase Auth
                              await user.delete();
                              
                              if (mounted) {
                                // Show success message
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'YOUR ACCOUNT HAS BEEN DELETED',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    backgroundColor: Colors.red,
                                    duration: Duration(seconds: 3),
                                  ),
                                );
                                // Navigate to login page after a short delay
                                Future.delayed(const Duration(seconds: 2), () {
                                  if (mounted) {
                                    Navigator.pushAndRemoveUntil(
                                      context,
                                      MaterialPageRoute(builder: (context) => const LoginPage()),
                                      (route) => false,
                                    );
                                  }
                                });
                              }
                            } catch (authError) {
                              // Close loading dialog
                              if (mounted) {
                                Navigator.pop(context);
                              }
                              
                              // If Firebase Auth deletion fails, show specific error
                              if (authError.toString().contains('requires recent authentication')) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please log out and log in again before deleting your account',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    backgroundColor: Colors.orange,
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to delete account: $authError'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          }
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed to delete account: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildSettingOption( {required IconData icon, required String title, required VoidCallback onTap,}) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.pink),
        title: Text(title),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
