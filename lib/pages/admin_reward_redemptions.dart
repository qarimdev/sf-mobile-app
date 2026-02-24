import 'package:flutter/material.dart';
import 'package:fitness_app/pages/controller/RedemptionController.dart';
import 'package:fitness_app/models/models.dart';
import 'package:fitness_app/pages/admin.dart';
import 'package:fitness_app/pages/students_tracking.dart';
import 'package:fitness_app/pages/admin_manage.dart';
import 'package:fitness_app/pages/admin_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminRewardRedemptionsPage extends StatefulWidget {
  const AdminRewardRedemptionsPage({super.key});

  @override
  State<AdminRewardRedemptionsPage> createState() => _AdminRewardRedemptionsPageState();
}

class _AdminRewardRedemptionsPageState extends State<AdminRewardRedemptionsPage> {
  String _searchQuery = '';
  String _statusFilter = 'all';
  int _currentIndex = 0; // Set to the 'Manage' index (Challenges & Rewards)
  final RedemptionController _redemptionController = RedemptionController();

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
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.pink),
                        onPressed: () {
                          Navigator.pop(context);
                        },
                      ),
                      const Text(
                        "Reward Redemptions", 
                        style: TextStyle(
                          fontSize: 18, 
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.pink, size: 24),
                    onPressed: () {
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),
            // Search and Filter Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Student ID/Name',
                        prefixIcon: const Icon(Icons.search),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  DropdownButton<String>(
                    value: _statusFilter,
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('All')),
                      DropdownMenuItem(value: 'pending', child: Text('Pending')),
                      DropdownMenuItem(value: 'completed', child: Text('Completed')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _statusFilter = value!;
                      });
                    },
                  ),
                ],
              ),
            ),

            // Redemptions List
            Expanded(
              child: StreamBuilder<List<RedemptionModel>>(
                stream: _redemptionController.getAllRedemptions(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('Something went wrong'));
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  var redemptions = (snapshot.data ?? []).where((redemption) {
                    final status = redemption.status;
                    bool matchesStatus = _statusFilter == 'all' || status == _statusFilter;
                    
                    // For search, we'll check the user data
                    bool matchesSearch = _searchQuery.isEmpty;
                    if (!matchesSearch) {
                      // We'll filter this in the UI since we need to fetch user data
                      matchesSearch = true; // Will be refined below
                    }
                    
                    return matchesStatus;
                  }).toList();

                  if (redemptions.isEmpty) {
                    return const Center(
                      child: Text('No redemptions found'),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    itemCount: redemptions.length,
                    itemBuilder: (context, index) {
                      var redemption = redemptions[index];
                      var docId = redemption.id;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 4),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                          side: const BorderSide(color: Colors.grey, width: 1),
                        ),
                        child: FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance.collection('users').doc(redemption.userId).get(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const ListTile(
                                title: Text('Loading...', style: TextStyle(fontSize: 12)),
                                leading: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              );
                            }
                            
                            final userData = snapshot.data!.data() as Map<String, dynamic>?;
                            final userName = userData?['name'] ?? 'Unknown';
                            final studentId = userData?['studentId'] ?? '-';
                            
                            // Apply search filter
                            if (_searchQuery.isNotEmpty) {
                              final query = _searchQuery.toLowerCase();
                              final nameMatch = userName.toLowerCase().contains(query);
                              final idMatch = studentId.toLowerCase().contains(query);
                              if (!nameMatch && !idMatch) {
                                return const SizedBox.shrink(); // Hide this item
                              }
                            }
                            
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              dense: true,
                              title: Text(
                                redemption.rewardName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Name: $userName',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  Text(
                                    'Student ID: $studentId',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(redemption.status),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: Text(
                                      'Status: ${redemption.status}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              trailing: PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert, size: 18),
                                onSelected: (value) async {
                                  await _redemptionController.updateRedemptionStatus(
                                    redemptionId: docId,
                                    status: value,
                                  );
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'pending',
                                    child: Text('Mark as Pending'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'completed',
                                    child: Text('Mark as Completed'),
                                  ),
                                ],
                              ),
                            );
                          },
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
              MaterialPageRoute(builder: (context) => const AdminDashboard()),
            );
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => StudentsTrackingPage()),
            );
          } else if (index == 2) {
            // Stay on the current screen (AdminManagePage)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const AdminManagePage()),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const AdminProfPage()),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: ''),
        ],
      ),
    );
  }
  
  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'completed':
        return Colors.green;
      case 'verified':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
} 
