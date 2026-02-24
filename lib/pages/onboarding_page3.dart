import 'package:flutter/material.dart';
import 'package:fitness_app/pages/home_page.dart'; // Import OnboardingPage3
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OnboardingPage3 extends StatelessWidget {
  const OnboardingPage3({super.key});

  Future<void> _completeOnboarding(BuildContext context) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'onboardingComplete': true,
        });
      }
    } catch (e) {
      // Optionally show an error, but still navigate
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update onboarding status: $e')),
      );
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const MainPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            // Top logo
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Image.asset(
                'assets/logoapp.png',
                height: 60,
              ),
            ),
            const Spacer(),

            // Main icon
            Image.asset(
              'assets/onboarding3.png',
              width: 200,
              height: 200,
            ),
            const SizedBox(height: 15),

            // Title
            const Text(
              "Join the Challenge",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 5),

            // Subtext
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 30),
              child: Text(
                "Test your limits and enjoy the rewards provided.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 30),

            // Get Started button
            SizedBox(
              width: 200,
              height: 50,
              child: ElevatedButton(
                onPressed: () => _completeOnboarding(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pink,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text("Let's Get Started", style: TextStyle(fontSize: 16)),
              ),
            ),
            const Spacer(),

            // Page indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildDot(false), // Page 1
                _buildDot(false), // Page 2
                _buildDot(true),  // Page 3 (active)
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(bool isActive) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: isActive ? 10 : 8,
      height: isActive ? 10 : 8,
      decoration: BoxDecoration(
        color: isActive ? Colors.pink : Colors.grey.shade300,
        shape: BoxShape.circle,
      ),
    );
  }
}
