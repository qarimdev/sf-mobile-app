import 'package:flutter/material.dart';
import 'package:fitness_app/pages/onboarding_page3.dart'; // Import OnboardingPage3

class OnboardingPage2 extends StatelessWidget {
  const OnboardingPage2({super.key});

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
              'assets/onboarding2.png',
              width: 200,
              height: 200,
            ),
            const SizedBox(height: 15),

            // Title
            const Text(
              "Stay Active & Healthy",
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
                "Track your progress and stay motivated every day!",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 30),

            // Next button
            SizedBox(
              width: 200,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  // Navigate to OnboardingPage3
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const OnboardingPage3(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pink,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text("Next", style: TextStyle(fontSize: 16)),
              ),
            ),
            const Spacer(),

            // Page indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildDot(false), // Page 1
                _buildDot(true),  // Page 2 (Active)
                _buildDot(false), // Page 3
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
