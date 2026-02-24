import 'package:flutter/material.dart';
import 'package:fitness_app/pages/controller/RedemptionController.dart';
import 'package:fitness_app/models/models.dart';
import 'package:fitness_app/pages/redemption_code_display.dart';

class RedeemedRewardsPage extends StatelessWidget {
  const RedeemedRewardsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final RedemptionController redemptionController = RedemptionController();
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Reward Redemptions', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      backgroundColor: Colors.white,
      body: StreamBuilder<List<RedemptionModel>>(
        stream: redemptionController.getUserRedemptions(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            print('POINTS HISTORY ERROR: ${snapshot.error}');
            return const Center(child: Text('Something went wrong'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final redemptions = snapshot.data ?? [];

          if (redemptions.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 20),
                  Text(
                    'No reward redemptions yet',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Redeem rewards to see them here!',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: redemptions.length,
            itemBuilder: (context, index) {
              final redemption = redemptions[index];
              final createdAt = redemption.createdAt;
              final status = redemption.status;
              final rewardName = redemption.rewardName;
              final pointsCost = redemption.pointsSpent;

              Color statusColor;
              String statusLabel;
              switch (status) {
                case 'pending':
                  statusColor = Colors.orange;
                  statusLabel = 'Pending';
                  break;
                case 'rejected':
                  statusColor = Colors.red;
                  statusLabel = 'Rejected';
                  break;
                case 'completed':
                  statusColor = Colors.green;
                  statusLabel = 'Completed';
                  break;
                default:
                  statusColor = Colors.grey;
                  statusLabel = status;
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 10), // thinner margin
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8), // thinner radius
                  side: BorderSide(
                    color: statusColor,
                    width: 1.2, // thinner border
                  ),
                ),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RedemptionCodeDisplayPage(
                          redemption: redemption,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(10), // thinner padding
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                rewardName,
                                style: const TextStyle(
                                  fontSize: 15, // thinner font
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), // thinner
                              decoration: BoxDecoration(
                                color: statusColor,
                                borderRadius: BorderRadius.circular(14), // thinner
                              ),
                              child: Text(
                                statusLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12, // thinner
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6), // thinner
                        Text(
                          'Points Cost: $pointsCost',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12, // thinner
                          ),
                        ),
                        const SizedBox(height: 6), // thinner
                        Text(
                          'Requested on:  ${_formatDate(createdAt)}',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 10, // thinner
                          ),
                        ),
                        const SizedBox(height: 6), // thinner
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.qr_code,
                                  color: Colors.pink[600],
                                  size: 14, // thinner
                                ),
                                const SizedBox(width: 4), // thinner
                                Text(
                                  redemption.redemptionCode != null 
                                      ? 'Tap to view code'
                                      : 'No code available',
                                  style: TextStyle(
                                    color: Colors.pink[600],
                                    fontSize: 10, // thinner
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            Icon(
                              Icons.arrow_forward_ios,
                              color: Colors.pink[600],
                              size: 14, // thinner
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
} 
