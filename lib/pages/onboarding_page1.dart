import 'package:flutter/material.dart';
import 'package:fitness_app/pages/onboarding_page2.dart'; // Import OnboardingPage2

class OnboardingPage1 extends StatelessWidget {
  const OnboardingPage1({super.key});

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
              padding: const EdgeInsets.only(top: 10), // Reduced top padding
              child: Image.asset(
                'assets/logoapp.png', // Ensure the logo is in assets folder & pubspec.yaml
                height: 60,
              ),
            ),

            const Spacer(),

            // Main icon
            Image.asset(
              'assets/onboarding1.png',
              width: 200, // Slightly larger icon
              height: 200,
            ),
            const SizedBox(height: 15), // Adjusted spacing

            // Welcome text
            const Text(
              "Welcome to FitM",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 5), // Slightly reduced spacing

            // Subtext
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 30),
              child: Text(
                "Hi there, ready to be as fit as a fiddle?",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 30), // Adjusted space before button

            // Next button
            SizedBox(
              width: 200,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                          // Navigate to OnboardingPage2
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const OnboardingPage2(),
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
                _buildDot(true),  // Active dot
                _buildDot(false), // Inactive dot
                _buildDot(false), // Inactive dot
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
