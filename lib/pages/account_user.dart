// ignore_for_file: unused_field

import 'package:flutter/material.dart';
import 'package:fitness_app/pages/home_page.dart'; // Import Main Page
import 'package:fitness_app/pages/activities.dart'; // Import ActivitiesPage
import 'package:fitness_app/pages/play.dart'; // Import PlayPage
import 'package:fitness_app/pages/leaderboards.dart'; // Import Leaderboards Page
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firebase_service.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:fitness_app/pages/account.dart'; // Import Account Page
import 'redeemed_rewards.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AccountUserPage extends StatefulWidget {
  const AccountUserPage({super.key});

  @override
  State<AccountUserPage> createState() => _AccountUserPageState();
}

class _AccountUserPageState extends State<AccountUserPage> {
  int _currentIndex = 4; // Set default page to Account (index 4)
  // ignore: duplicate_ignore
  // ignore: unused_field
  final FirebaseService _firebaseService = FirebaseService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _courseController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _imagePicker = ImagePicker();
  File? _profileImage;
  String? _profileImageUrl;
  bool _isEditing = false;
  bool _isLoading = false;
  bool _showPasswordFields = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = _auth.currentUser;
    if (user != null) {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        setState(() {
          _nameController.text = userDoc.data()?['name'] ?? '';
          _courseController.text = userDoc.data()?['course'] ?? '';
          _profileImageUrl = userDoc.data()?['profilePictureUrl'];
        });
      }
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _profileImage = File(pickedFile.path);
      });
    }
  }

  Future<String?> uploadImageToCloudinary(File imageFile) async {
    const cloudName = 'dfvgz3rs9'; // Replace with your Cloudinary cloud name
    const uploadPreset = 'smfaImages'; // Replace with your unsigned upload preset

    print('Starting Cloudinary upload...');
    print('Image file path: ${imageFile.path}');
    print('Cloud name: $cloudName');
    print('Upload preset: $uploadPreset');

    final url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
    final request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    print('Sending request to Cloudinary...');
    final response = await request.send();
    print('Response status code: ${response.statusCode}');
    
    if (response.statusCode == 200) {
      final respStr = await response.stream.bytesToString();
      print('Response body: $respStr');
      final data = json.decode(respStr);
      final imageUrl = data['secure_url'];
      print('Uploaded image URL: $imageUrl');
      return imageUrl; // This is the image URL
    } else {
      final errorBody = await response.stream.bytesToString();
      print('Cloudinary upload failed: ${response.statusCode}');
      print('Error response: $errorBody');
      return null;
    }
  }

  Future<void> _updateProfile() async {
    // Only validate if user is editing text fields
    if (_isEditing && (_nameController.text.isNotEmpty || _courseController.text.isNotEmpty)) {
      if (!_formKey.currentState!.validate()) return;
    }

    setState(() => _isLoading = true);

    try {
      final user = _auth.currentUser;
      if (user != null) {
        String? newProfileImageUrl = _profileImageUrl;
        if (_profileImage != null) {
          print('Profile image selected, attempting upload...');
          newProfileImageUrl = await uploadImageToCloudinary(_profileImage!);
          if (newProfileImageUrl == null) {
            print('Image upload failed');
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Failed to upload image to Cloudinary.')),
            );
            return;
          } else {
            print('Image upload successful: $newProfileImageUrl');
          }
        } else {
          print('No new profile image selected');
        }

        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        final currentName = userDoc.data()?['name'] ?? '';
        final currentCourse = userDoc.data()?['course'] ?? '';
        final currentProfilePic = userDoc.data()?['profilePictureUrl'];

        Map<String, dynamic> updateData = {};
        if (_nameController.text.trim() != currentName) {
          updateData['name'] = _nameController.text.trim();
        }
        if (_courseController.text.trim() != currentCourse) {
          updateData['course'] = _courseController.text.trim();
        }
        if (newProfileImageUrl != currentProfilePic) {
          updateData['profilePictureUrl'] = newProfileImageUrl;
        }
        if (updateData.isEmpty && !_showPasswordFields) {
          setState(() {
            _isEditing = false;
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No changes to save.')),
          );
          return;
        }
        if (updateData.isNotEmpty) {
          print('Updating Firestore with data: $updateData');
          await _firestore.collection('users').doc(user.uid).update(updateData);
          print('Firestore update completed successfully');
        }
        if (_showPasswordFields) {
          // Change password logic
          try {
            final credential = EmailAuthProvider.credential(
              email: user.email!,
              password: _currentPasswordController.text,
            );
            await user.reauthenticateWithCredential(credential);
            await user.updatePassword(_newPasswordController.text);
            _currentPasswordController.clear();
            _newPasswordController.clear();
            _confirmPasswordController.clear();
            setState(() {
              _showPasswordFields = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Password changed successfully')),
            );
          } catch (e) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error changing password: $e')),
            );
            return;
          }
        }
        setState(() {
          _isEditing = false;
          _isLoading = false;
          _profileImageUrl = newProfileImageUrl;
        });
        
        // Show appropriate success message
        if (updateData.isNotEmpty) {
          if (updateData.containsKey('profilePictureUrl') && updateData.length == 1) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile picture updated successfully')),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile updated successfully')),
            );
          }
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating profile: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: const Text(
          'Your Profile',
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Image
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.pink.shade100,
                      backgroundImage: _profileImage != null
                          ? FileImage(_profileImage!)
                          : (_profileImageUrl != null && _profileImageUrl!.isNotEmpty)
                              ? NetworkImage(_profileImageUrl!)
                              : null,
                      child: (_profileImage == null && (_profileImageUrl == null || _profileImageUrl!.isEmpty))
                          ? const Icon(Icons.person, size: 50, color: Colors.pink)
                          : null,
                    ),
                    if (_isEditing)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.pink,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.camera_alt, color: Colors.white),
                            onPressed: _pickImage,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Profile Information
              if (_isEditing) ...[
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _courseController,
                  decoration: const InputDecoration(
                    labelText: 'Course',
                    border: OutlineInputBorder(),
                    hintText: 'e.g., CS266, CS242',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your course';
                    }
                    final course = value.trim().toUpperCase();
                    if (!course.startsWith('CS')) {
                      return 'Course must start with "CS"';
                    }
                    if (course.length != 5) {
                      return 'Course must be CS followed by 3 numbers (e.g., CS266)';
                    }
                    if (!RegExp(r'^CS\d{3}$').hasMatch(course)) {
                      return 'Course must be CS followed by 3 numbers (e.g., CS266)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                if (_showPasswordFields) ...[
                  TextFormField(
                    controller: _currentPasswordController,
                    decoration: const InputDecoration(
                      labelText: 'Current Password',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your current password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _newPasswordController,
                    decoration: const InputDecoration(
                      labelText: 'New Password',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a new password';
                      }
                      if (value.length < 6) {
                        return 'Password must be at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirmPasswordController,
                    decoration: const InputDecoration(
                      labelText: 'Confirm New Password',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value != _newPasswordController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                ],
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _updateProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pink,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text('Save Changes', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                    if (!_showPasswordFields) ...[
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _showPasswordFields = true;
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.pink,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Text('Change Password', style: TextStyle(fontSize: 10)),
                      ),
                    ],
                  ],
                ),
              ] else ...[
                // Display mode
                ListTile(
                  leading: const Icon(Icons.person),
                  title: const Text('Name'),
                  subtitle: Text(_nameController.text),
                ),
                ListTile(
                  leading: const Icon(Icons.school),
                  title: const Text('Course'),
                  subtitle: Text(_courseController.text),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => setState(() => _isEditing = true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Edit Profile', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],

              const SizedBox(height: 32),
              // Badge display for completed challenges
              FutureBuilder<DocumentSnapshot>(
                future: _auth.currentUser != null
                    ? _firestore.collection('users').doc(_auth.currentUser!.uid).get()
                    : Future.value(null),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || !snapshot.data!.exists) {
                    return const SizedBox.shrink();
                  }
                  final data = snapshot.data!.data() as Map<String, dynamic>?;
                  final completedChallenges = data != null && data['completedChallenges'] != null
                      ? List.from(data['completedChallenges'])
                      : [];
                  final badgeCount = completedChallenges.length;
                  return Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.emoji_events, color: Colors.amber, size: 40),
                          const SizedBox(width: 8),
                          Text(
                            badgeCount.toString(),
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Badges',
                            style: TextStyle(fontSize: 18, color: Colors.black54),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  );
                },
              ),
              const Divider(),
              const SizedBox(height: 16),

              // Rewards Section
              ListTile(
                leading: const Icon(Icons.card_giftcard),
                title: const Text('My Rewards'),
                subtitle: const Text('View your redeemed rewards'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RedeemedRewardsPage()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      // Bottom Navigation Bar with profile icon colored
      bottomNavigationBar: BottomNavigationBar(
        selectedItemColor: Colors.pink, // Color of selected icon
        unselectedItemColor: Colors.grey, // Color of unselected icons
        currentIndex: _currentIndex, // Set the current index to highlight the selected page
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        onTap: (index) {
          setState(() {
            _currentIndex = index; // Update the selected index
          });

          // Navigate based on the index
          if (index == 0) {
            // Navigate to Main page
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const MainPage()),
            );
          } else if (index == 1) {
            // Navigate to Activities page
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const ActivitiesPage()),
            );
          } else if (index == 2) {
            // Navigate to Play page
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const PlayPage()),
            );
          } else if (index == 3) {
            // Navigate to Play page
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LeaderboardsPage()),
            );
          } else if (index == 4) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const AccountPage()),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_rounded),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_fire_department),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: CircleAvatar(
              backgroundColor: Colors.pink,
              radius: 24,
              child: Icon(Icons.play_arrow, color: Colors.white),
            ),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: ""
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _courseController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
}
