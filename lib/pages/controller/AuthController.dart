import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitness_app/pages/admin.dart'; // Admin Page
import 'package:fitness_app/pages/onboarding_page1.dart'; // Onboarding Page for first-time student login
import 'package:fitness_app/pages/home_page.dart'; // Existing student home page

class AuthController {
  // Function to handle login logic
  static Future<bool> loginUser(BuildContext context, String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      return false;
    }

    try {
      print('Attempting to login with email: $email');
      
      // First authenticate with Firebase Auth
      final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      print('Firebase Auth successful for user: ${userCredential.user?.uid}');

      // Then check the user's role in Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      print('Firestore document exists: ${userDoc.exists}');
      
      if (!userDoc.exists) {
        print('User document does not exist in Firestore');
        // Create the admin user document if it doesn't exist
        if (email.endsWith('@sfma_app.com')) {
          print('Creating admin user document');
          await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
            'email': email,
            'name': 'Admin User',
            'role': 'admin',
            'createdAt': FieldValue.serverTimestamp(),
          });
          
          // Get the document again after creation
          final newUserDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(userCredential.user!.uid)
              .get();
              
          if (newUserDoc.exists) {
            print('Admin user document created successfully');
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const AdminDashboard()),
            );
            return true;
          }
        }
        return false;
      }

      final userData = userDoc.data()!;
      final role = userData['role'] as String;
      
      print('User role from Firestore: $role');

      if (role == 'admin') {
        // Admin login logic
        print('Navigating to admin dashboard');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AdminDashboard()),
        );
        return true;
      } else if (role == 'student') {
        // Student login logic
        print('Navigating to student page');
        // Check onboarding status from Firestore
        final onboardingComplete = userData['onboardingComplete'] == true;

        if (!onboardingComplete) {
          // First-time login → navigate to onboarding
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const OnboardingPage1()),
          );
        } else {
          // Existing student → navigate to home page
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const MainPage()),
          );
        }
        return true;
      } else {
        // Invalid role
        print('Invalid role: $role');
        return false;
      }
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }

  static Future<UserCredential?> signupUser(String email, String password) async {
    try {
      return await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      print('Signup error: $e');
      return null;
    }
  }

  static Future<void> logoutUser() async {
    await FirebaseAuth.instance.signOut();
  }

  static Future<void> resetPassword(String email) async {
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
  }
}
