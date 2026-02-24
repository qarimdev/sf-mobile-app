import 'package:flutter/material.dart';

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Help & Support', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Frequently Asked Questions',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.pink,
              ),
            ),
            const SizedBox(height: 12),
            _buildFAQItem(
              question: 'How do I start tracking my activities?',
              answer: 'Tap the play button in the bottom navigation bar to start tracking your activities. Make sure to allow location permissions when prompted.',
            ),
            _buildFAQItem(
              question: 'How are points calculated?',
              answer: 'Points are calculated based on your distance. 1km = 20 points',
            ),
            _buildFAQItem(
              question: 'How do I join challenges?',
              answer: 'Go to the Home page and tap "Browse Challenges" to see available challenges. Select a challenge to view details and join.',
            ),
            _buildFAQItem(
              question: 'How do I redeem rewards?',
              answer: 'Visit the Rewards section in your profile to see available rewards. Tap on a reward to view details and you can redeem once you have enough points.',
            ),
            _buildFAQItem(
              question: 'How do I update my profile information?',
              answer: 'Go to "Your Profile" in the Account section. You can update your name, course, profile picture and password there.',
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.pink.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.pink.shade200, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Contact Support',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.pink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'If you have any inquiries or need assistance, please contact our support team:',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  _buildContactItem(Icons.email, 'smfafskm@gmail.com'),
                  const SizedBox(height: 5),
                  _buildContactItem(Icons.phone, '012-3456789'),
                  const SizedBox(height: 5),
                  _buildContactItem(Icons.access_time, 'Mon-Fri, 9:00 AM - 5:00 PM'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQItem({required String question, required String answer}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(
              answer,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: Colors.pink, size: 20),
        const SizedBox(width: 10),
        Text(
          text,
          style: const TextStyle(fontSize: 13),
        ),
      ],
    );
  }
} 
