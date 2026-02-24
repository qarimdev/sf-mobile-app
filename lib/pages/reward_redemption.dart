import 'package:flutter/material.dart';
import 'package:fitness_app/pages/controller/RedemptionController.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RewardRedemptionPage extends StatefulWidget {
  final String rewardName;
  final String rewardID;
  final int pointsCost;

  const RewardRedemptionPage({
    super.key,
    required this.rewardName,
    required this.rewardID,
    required this.pointsCost,
  });

  @override
  State<RewardRedemptionPage> createState() => _RewardRedemptionPageState();
}

class _RewardRedemptionPageState extends State<RewardRedemptionPage> {
  String? _redemptionCode;
  bool _isLoading = true;
  final RedemptionController _redemptionController = RedemptionController();

  @override
  void initState() {
    super.initState();
    _generateRedemptionCode();
  }

  Future<void> _generateRedemptionCode() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Generate a unique code (timestamp + random string)
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final random = (timestamp % 10000).toString().padLeft(4, '0');
      final code = 'RWD-$timestamp-$random';

      // Fetch user data for studentName and studentId
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final userData = userDoc.data() ?? {};
      final studentName = userData['name'] ?? '';
      final studentId = userData['studentId'] ?? '';

      // Save the redemption record using the controller
      await _redemptionController.createRedemption(
        rewardID: widget.rewardID,
        pointsSpent: widget.pointsCost,
        rewardName: widget.rewardName,
        studentName: studentName,
        studentId: studentId,
        redemptionCode: code,
      );

      setState(() {
        _redemptionCode = code;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error generating redemption code')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Reward Redemption',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.pink),
          onPressed: () {
            // Prevent back navigation and show confirmation dialog
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Leave this page?'),
                content: const Text('Your redemption code will be saved in your redemption history. You can view it anytime from the "Redeemed" section.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context); // Close dialog
                      Navigator.pop(context); // Go back
                    },
                    child: const Text('Leave'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.card_giftcard,
                        color: Colors.pink,
                        size: 60,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.rewardName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Your Redemption Code:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.pink.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.pink, width: 1),
                        ),
                        child: Text(
                          _redemptionCode ?? '',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Column(
                          children: const [
                            Text(
                              'For any inquiries:',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Please contact the admin via:',
                              style: TextStyle(fontSize: 13),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'WhatsApp: 012-3456789\nEmail: hep.kppim@uitm.edu.my',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Kindly keep a record of your unique code in case of any issues',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.orange),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.schedule,
                              color: Colors.orange,
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Status: Pending',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
} 
