import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitness_app/pages/onboarding_page1.dart';
import 'package:fitness_app/services/email_service.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  bool _isValidStudentEmail(String email) {
    return email.endsWith('@student.uitm.edu.my');
  }

  Future<void> _signUpWithEmail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Validate inputs
    if (_nameController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your name';
        _isLoading = false;
      });
      return;
    }
    if (_studentIdController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your student ID';
        _isLoading = false;
      });
      return;
    }
    if (_courseController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your course';
        _isLoading = false;
      });
      return;
    }
    // Validate course format: must be "CS" followed by exactly 3 numbers
    final courseRegex = RegExp(r'^CS\d{3}$');
    if (!courseRegex.hasMatch(_courseController.text.trim())) {
      setState(() {
        _errorMessage = 'Course must be in format CS### (e.g., CS266, CS242)';
        _isLoading = false;
      });
      return;
    }
    if (_emailController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your email';
        _isLoading = false;
      });
      return;
    }
    if (!_isValidStudentEmail(_emailController.text.trim())) {
      setState(() {
        _errorMessage = 'Please use your student email address (@student.uitm.edu.my)';
        _isLoading = false;
      });
      return;
    }
    if (_passwordController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a password';
        _isLoading = false;
      });
      return;
    }

    try {
      // Check if email or studentId already exists
      final emailQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: _emailController.text.trim())
          .get();
      if (emailQuery.docs.isNotEmpty) {
        setState(() {
          _errorMessage = 'An account already exists with this email. Please login instead.';
          _isLoading = false;
        });
        return;
      }
      final studentIdQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('studentId', isEqualTo: _studentIdController.text.trim())
          .get();
      if (studentIdQuery.docs.isNotEmpty) {
        setState(() {
          _errorMessage = 'An account already exists with this student ID. Please login instead.';
          _isLoading = false;
        });
        return;
      }

      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      final user = userCredential.user;
      if (user != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'name': _nameController.text.trim(),
          'email': user.email,
          'role': 'student',
          'studentId': _studentIdController.text.trim(),
          'course': _courseController.text.trim(),
          'joinedChallenges': [],
          'rewards': [],
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Send welcome email
        try {
          await EmailService.sendWelcomeEmail(
            toEmail: _emailController.text.trim(),
            name: _nameController.text.trim(),
            studentId: _studentIdController.text.trim(),
            course: _courseController.text.trim(),
          );
        } catch (e) {
          print('Error sending welcome email: $e');
          // Don't block registration if email fails
        }
      }
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const OnboardingPage1()),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        switch (e.code) {
          case 'email-already-in-use':
            _errorMessage = 'An account already exists with this email. Please login instead.';
            break;
          case 'invalid-email':
            _errorMessage = 'Please enter a valid email address.';
            break;
          case 'operation-not-allowed':
            _errorMessage = 'Email/password accounts are not enabled. Please contact support.';
            break;
          case 'weak-password':
            _errorMessage = 'Please choose a stronger password (at least 6 characters).';
            break;
          default:
            _errorMessage = 'An error occurred. Please try again.';
        }
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // Title
            const Text(
              'Create Account',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            // Form
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _studentIdController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Student ID',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.badge),
                      hintText: 'Enter numbers only',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _courseController,
                    decoration: const InputDecoration(
                      labelText: 'Course',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.school),
                      hintText: 'e.g., CS266, CS242',
                    ),
                    onChanged: (value) {
                      // Auto-format to uppercase
                      if (value.isNotEmpty && value != value.toUpperCase()) {
                        _courseController.value = TextEditingValue(
                          text: value.toUpperCase(),
                          selection: TextSelection.collapsed(offset: value.length),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: 'Email (@student.uitm.edu.my)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                    obscureText: true,
                  ),
                  const SizedBox(height: 24),
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _signUpWithEmail,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Sign Up', style: TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
