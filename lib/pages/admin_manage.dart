import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitness_app/pages/admin.dart';
import 'package:fitness_app/pages/students_tracking.dart';
import 'package:fitness_app/pages/admin_profile.dart';
import 'package:fitness_app/pages/manage_challenge.dart';
import 'package:fitness_app/pages/manage_rewards.dart';

class AdminManagePage extends StatefulWidget {
  const AdminManagePage({super.key});

  @override
  State<AdminManagePage> createState() => _AdminManagePageState();
}

class _AdminManagePageState extends State<AdminManagePage> {
  int _currentIndex = 2;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> challenges = [];
  List<Map<String, dynamic>> rewards = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      setState(() {
        isLoading = true;
      });

      final challengesSnapshot = await _firestore
          .collection('challenges')
          .orderBy('createdAt', descending: true)
          .limit(3)
          .get();

      challenges = challengesSnapshot.docs
          .map((doc) => {
                'id': doc.id,
                ...doc.data(),
              })
          .toList();

      final rewardsSnapshot = await _firestore
          .collection('rewards')
          .orderBy('createdAt', descending: true)
          .limit(3)
          .get();

      rewards = rewardsSnapshot.docs
          .map((doc) => {
                'id': doc.id,
                ...doc.data(),
              })
          .toList();

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching data: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                        child: Icon(Icons.settings, color: Colors.white),
                      ),
                      SizedBox(width: 10),
                      Text("Manage", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Challenges Section
                          _buildSectionHeader("Challenges", onViewAll: () async {
                            try {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ManageChallengesPage()),
                              );
                              // Refresh data when returning from manage challenges
                              _fetchData();
                            } catch (e) {
                              print('Error navigating to ManageChallengesPage: $e');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          }),
                          const SizedBox(height: 8),
                          challenges.isEmpty
                              ? _buildEmptyPreview(
                                  title: 'No challenges added',
                                  description: 'Add a new challenge to get started.',
                                  isChallenge: true,
                                )
                              : SizedBox(
                                  height: 160,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: challenges.length,
                                    itemBuilder: (context, index) {
                                      final challenge = challenges[index];
                                      return _buildPreviewCard(
                                        imageUrl: challenge['imageUrl'],
                                        title: challenge['name'] ?? 'Challenge',
                                        description: challenge['description'] ?? 'No description',
                                        points: challenge['points']?.toString(),
                                        extra: challenge['requiredDistance'] != null ? '${challenge['requiredDistance']} km' : null,
                                        isChallenge: true,
                                      );
                                    },
                                  ),
                                ),
                          const SizedBox(height: 24),
                          // Rewards Section
                          _buildSectionHeader("Rewards", onViewAll: () async {
                            try {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ManageRewardsPage(userPoints: 0, isAdmin: true),
                                ),
                              );
                              // Refresh data when returning from manage rewards
                              _fetchData();
                            } catch (e) {
                              print('Error navigating to ManageRewardsPage: $e');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          }),
                          const SizedBox(height: 8),
                          rewards.isEmpty
                              ? _buildEmptyPreview(
                                  title: 'No rewards added',
                                  description: 'Add a new reward to get started.',
                                  isChallenge: false,
                                )
                              : SizedBox(
                                  height: 160,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: rewards.length,
                                    itemBuilder: (context, index) {
                                      final reward = rewards[index];
                                      return _buildPreviewCard(
                                        imageUrl: reward['imageUrl'],
                                        title: reward['name'] ?? 'Reward',
                                        description: reward['description'] ?? 'No description',
                                        points: reward['pointsRequired']?.toString(),
                                        extra: reward['quantity'] != null ? 'Qty: ${reward['quantity']}' : null,
                                        isChallenge: false,
                                      );
                                    },
                                  ),
                                ),
                        ],
                      ),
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
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => StudentsTrackingPage()),
            );
          } else if (index == 2) {
            // Stay on current page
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

  Widget _buildSectionHeader(String title, {required VoidCallback onViewAll}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        TextButton(
          onPressed: onViewAll,
          child: const Text(
            'See All',
            style: TextStyle(color: Colors.pink),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewCard({
    required String? imageUrl,
    required String title,
    required String description,
    String? points,
    String? extra,
    required bool isChallenge,
  }) {
    final bool isDefault = imageUrl == null || imageUrl == title;
    return Container(
      width: 140,
      margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.withOpacity(0.2), width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 55,
            decoration: BoxDecoration(
              color: isChallenge ? Colors.pink.withOpacity(0.08) : Colors.purple.withOpacity(0.08),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
            ),
            child: isDefault
                ? Center(
                    child: Icon(
                      isChallenge ? Icons.flag : Icons.card_giftcard,
                      color: isChallenge ? Colors.pink : Colors.purple,
                      size: 24,
                    ),
                  )
                : ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(10),
                      topRight: Radius.circular(10),
                    ),
                    child: Image.network(
                      imageUrl,
                      width: double.infinity,
                      height: 55,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Icon(
                          isChallenge ? Icons.flag : Icons.card_giftcard,
                          color: isChallenge ? Colors.pink : Colors.purple,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (points != null)
                      Text(
                        '$points pts',
                        style: TextStyle(
                          color: isChallenge ? Colors.pink : Colors.purple,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    if (extra != null)
                      Text(
                        extra,
                        style: const TextStyle(color: Colors.grey, fontSize: 10),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPreview({required String title, required String description, required bool isChallenge}) {
    return Container(
      height: 200,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isChallenge ? Icons.flag : Icons.card_giftcard,
            color: isChallenge ? Colors.pink : Colors.purple,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 6),
          Text(description, style: const TextStyle(fontSize: 14, color: Colors.grey)),
        ],
      ),
    );
  }
}
