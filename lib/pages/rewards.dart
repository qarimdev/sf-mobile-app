import 'package:flutter/material.dart';
import 'package:fitness_app/pages/reward_details.dart'; // Import the reward details page
import 'package:fitness_app/pages/redeemed_rewards.dart'; // Import the redeemed rewards page
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  int userPoints = 0;
  int availableRewards = 0;

  @override
  void initState() {
    super.initState();
    _fetchUserPoints();
    _fetchAvailableRewards();
  }

  Future<void> _fetchAvailableRewards() async {
    final rewardsSnapshot = await FirebaseFirestore.instance
        .collection('rewards')
        .where('creatorRole', isEqualTo: 'admin')
        .get();
    int count = 0;
    for (var doc in rewardsSnapshot.docs) {
      final data = doc.data();
      if ((data['quantity'] ?? 0) > 0) {
        count++;
      }
    }
    setState(() {
      availableRewards = count;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fetchUserPoints();
    _fetchAvailableRewards();
  }

  Future<void> _fetchUserPoints() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      setState(() {
        userPoints = doc.data()?['points'] ?? 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Redeem Rewards', 
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RedeemedRewardsPage()),
              );
            },
            icon: const Icon(Icons.history, color: Colors.pink),
            label: const Text('Redeemed', style: TextStyle(color: Colors.pink)),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Row(
              children: [
                Expanded(
                  child: _buildHeaderCard(
                    icon: Icons.directions_walk,
                    iconColor: Colors.pink,
                    value: userPoints.toString(),
                    label: 'Total Points',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildHeaderCard(
                    icon: Icons.card_giftcard,
                    iconColor: Colors.orange,
                    value: availableRewards.toString(),
                    label: 'Available Rewards',
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('rewards')
                  .where('creatorRole', isEqualTo: 'admin')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Something went wrong'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final rewards = snapshot.data?.docs ?? [];
                if (rewards.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.card_giftcard, size: 80, color: Colors.grey[400]),
                        const SizedBox(height: 20),
                        Text(
                          'No rewards yet',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Complete challenges to earn rewards!',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: rewards.length,
                  itemBuilder: (context, index) {
                    final reward = rewards[index].data() as Map<String, dynamic>;
                    final imageUrl = reward['imageUrl'] ?? '';
                    final title = reward['name'] ?? reward['title'] ?? 'Reward';
                    final description = reward['description'] ?? '';
                    final pointsRequired = reward['pointsRequired'] ?? 0;
                    final quantity = reward['quantity'] ?? 0;
                    final canClaim = userPoints >= pointsRequired && quantity > 0;
                    final isOutOfStock = quantity == 0;
                    String buttonText = 'Claim Reward';
                    Color buttonColor = canClaim ? Colors.pink : Colors.grey.shade300;
                    Color textColor = canClaim ? Colors.white : Colors.grey.shade600;
                    
                    if (isOutOfStock) {
                      buttonText = 'Out of Stock';
                      buttonColor = Colors.grey.shade400;
                      textColor = Colors.red;
                    } else if (userPoints < pointsRequired) {
                      buttonText = 'Not enough points';
                      buttonColor = Colors.grey.shade300;
                      textColor = Colors.grey.shade600;
                    }
                    return GestureDetector(
                      onTap: isOutOfStock ? null : () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RewardDetailsPage(
                              rewardName: title,
                              imageUrl: imageUrl,
                              requiredPoints: pointsRequired,
                              userPoints: userPoints,
                              isAdmin: false,
                              rewardId: rewards[index].id,
                              description: description, // Pass the real description
                            ),
                          ),
                        );
                        _fetchUserPoints();
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isOutOfStock ? Colors.grey.shade100 : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isOutOfStock ? Colors.grey.shade300 : (canClaim ? Colors.pink : Colors.grey.shade400),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isOutOfStock ? Colors.grey.withOpacity(0.05) : Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: (imageUrl.isNotEmpty && imageUrl.startsWith('http'))
                                      ? Image.network(
                                          imageUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => _buildAvatar(title),
                                        )
                                      : _buildAvatar(title),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold, 
                                  fontSize: 16,
                                  color: isOutOfStock ? Colors.grey.shade600 : Colors.black,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                              child: Text(
                                description,
                                style: TextStyle(
                                  color: isOutOfStock ? Colors.grey.shade500 : Colors.grey, 
                                  fontSize: 13
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                              child: Text(
                                '$pointsRequired pts',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold, 
                                  fontSize: 14, 
                                  color: isOutOfStock ? Colors.grey.shade500 : Colors.purple
                                ),
                              ),
                            ),
                            Container(
                              height: 40,
                              margin: const EdgeInsets.only(top: 6),
                              decoration: BoxDecoration(
                                color: buttonColor,
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(14),
                                  bottomRight: Radius.circular(14),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  buttonText,
                                  style: TextStyle(
                                    color: textColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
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
    );
  }

  Widget _buildHeaderCard({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            iconColor.withOpacity(0.1),
            iconColor.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: iconColor.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: iconColor.withOpacity(0.2),
            blurRadius: 6,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold, 
              fontSize: 20,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12, 
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String title) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.purple.shade100,
      child: Center(
        child: Text(
          title.isNotEmpty ? title[0].toUpperCase() : '?',
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.purple),
        ),
      ),
    );
  }
}
