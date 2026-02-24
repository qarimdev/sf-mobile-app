import 'package:flutter/material.dart';
import 'package:fitness_app/pages/reward_redemption.dart';

class RewardDetailsPage extends StatelessWidget {
  final String rewardName;
  final String imageUrl;
  final int requiredPoints;
  final int userPoints;
  final bool isAdmin; // New parameter to check if the user is an admin
  final String rewardId; // Add rewardId parameter
  final String description; // <-- Add this line

  const RewardDetailsPage({
    super.key,
    required this.rewardName,
    required this.imageUrl,
    required this.requiredPoints,
    required this.userPoints,
    required this.isAdmin, // Initialize the isAdmin flag
    required this.rewardId, // Initialize rewardId
    required this.description, // <-- Add this line
  });

  @override
  Widget build(BuildContext context) {
    final bool canClaim = !isAdmin && userPoints >= requiredPoints; // Admins can't claim rewards

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Reward Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.pink),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: (imageUrl.isNotEmpty && imageUrl.startsWith('http'))
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          imageUrl,
                          width: 250,
                          height: 250,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Container(
                        width: 250,
                        height: 250,
                        decoration: BoxDecoration(
                          color: Colors.purple.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            rewardName.isNotEmpty ? rewardName[0].toUpperCase() : '?',
                            style: const TextStyle(fontSize: 80, fontWeight: FontWeight.bold, color: Colors.purple),
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  rewardName,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Description',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 10),
              Text(
                description,
                style: const TextStyle(color: Colors.black54, fontSize: 16),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Required Points:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '$requiredPoints pts',
                    style: const TextStyle(fontSize: 18, color: Colors.pink, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: canClaim
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => RewardRedemptionPage(
                                rewardName: rewardName,
                                rewardID: rewardId,
                                pointsCost: requiredPoints,
                              ),
                            ),
                          );
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    backgroundColor: canClaim ? Colors.pink : Colors.grey,
                  ),
                  child: Text(
                    canClaim ? 'CLAIM REWARD' : (isAdmin ? 'ADMIN VIEW ONLY' : 'NOT ENOUGH POINTS'),
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
