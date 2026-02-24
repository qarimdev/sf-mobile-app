import 'package:flutter/material.dart';
import 'package:fitness_app/pages/add_reward.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ManageRewardsPage extends StatefulWidget {
  final int userPoints;
  final bool isAdmin;

  const ManageRewardsPage({super.key, required this.userPoints, required this.isAdmin});

  @override
  State<ManageRewardsPage> createState() => _ManageRewardsPageState();
}

class _ManageRewardsPageState extends State<ManageRewardsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> rewards = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRewards();
  }

  Future<void> _loadRewards() async {
    setState(() {
      isLoading = true;
    });
    try {
      final snapshot = await _firestore.collection('rewards').where('creatorRole', isEqualTo: 'admin').get();
      rewards = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      print('Error loading rewards: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _addReward() async {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();
    final TextEditingController pointsController = TextEditingController();
    final TextEditingController quantityController = TextEditingController();
    final TextEditingController imageUrlController = TextEditingController();

    await showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Reward Name'),
              ),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              TextField(
                controller: pointsController,
                decoration: const InputDecoration(labelText: 'Points Required'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: quantityController,
                decoration: const InputDecoration(labelText: 'Available Quantity'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: imageUrlController,
                decoration: const InputDecoration(labelText: 'Image URL'),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      if (nameController.text.trim().isEmpty ||
                          descriptionController.text.trim().isEmpty ||
                          pointsController.text.trim().isEmpty ||
                          quantityController.text.trim().isEmpty ||
                          imageUrlController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('All fields are required.')),
                        );
                        return;
                      }
                      if (int.tryParse(pointsController.text) == null || int.parse(pointsController.text) < 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Points must be a non-negative integer.')),
                        );
                        return;
                      }
                      if (int.tryParse(quantityController.text) == null || int.parse(quantityController.text) < 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Quantity must be a non-negative integer.')),
                        );
                        return;
                      }
                      try {
                        await _firestore.collection('rewards').add({
                          'name': nameController.text,
                          'description': descriptionController.text,
                          'pointsRequired': int.parse(pointsController.text),
                          'quantity': int.parse(quantityController.text),
                          'imageUrl': imageUrlController.text,
                          'createdAt': FieldValue.serverTimestamp(),
                          'createdBy': FirebaseAuth.instance.currentUser?.uid,
                          'creatorRole': 'admin',
                        });
                        Navigator.pop(context);
                        _loadRewards();
                      } catch (e) {
                        print('Error adding reward: $e');
                      }
                    },
                    child: const Text('Add'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Future<void> _editReward(Map<String, dynamic> reward) async {
    final TextEditingController nameController = TextEditingController(text: reward['name'] ?? '');
    final TextEditingController descriptionController = TextEditingController(text: reward['description'] ?? '');
    final TextEditingController pointsController = TextEditingController(text: reward['pointsRequired']?.toString() ?? '');
    final TextEditingController quantityController = TextEditingController(text: reward['quantity']?.toString() ?? '');
    final TextEditingController imageUrlController = TextEditingController(text: reward['imageUrl'] ?? '');
    File? _selectedImage;
    bool _isUploading = false;
    final ImagePicker _picker = ImagePicker();

    Future<void> _pickImage(StateSetter setModalState) async {
      final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setModalState(() {
          _selectedImage = File(pickedFile.path);
        });
      }
    }

    Future<String?> uploadImageToCloudinary(File imageFile) async {
      const cloudName = 'dfvgz3rs9';
      const uploadPreset = 'smfaImages';
      final url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      try {
        final request = http.MultipartRequest('POST', url)
          ..fields['upload_preset'] = uploadPreset
          ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));
        final response = await request.send().timeout(const Duration(seconds: 20));
        if (response.statusCode == 200) {
          final respStr = await response.stream.bytesToString();
          final data = json.decode(respStr);
          return data['secure_url'];
        } else {
          final respStr = await response.stream.bytesToString();
          print('Cloudinary upload failed: ${response.statusCode} $respStr');
          return null;
        }
      } catch (e) {
        print('Cloudinary upload error: $e');
        return null;
      }
    }

    await showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: SingleChildScrollView(
            child: Center(
              child: Card(
                margin: const EdgeInsets.all(16),
                elevation: 8,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header
                      Row(
                        children: [
                          const Icon(Icons.card_giftcard, color: Colors.pink, size: 28),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text('Edit Reward', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.pink)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.grey),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      // Image preview only (no edit)
                      if (imageUrlController.text.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            imageUrlController.text,
                            height: 120,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Reward Name',
                          prefixIcon: Icon(Icons.emoji_events, color: Colors.pink),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          prefixIcon: Icon(Icons.description, color: Colors.pink),
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: pointsController,
                        decoration: const InputDecoration(
                          labelText: 'Points Required',
                          prefixIcon: Icon(Icons.star, color: Colors.pink),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: quantityController,
                        decoration: const InputDecoration(
                          labelText: 'Available Quantity',
                          prefixIcon: Icon(Icons.confirmation_number, color: Colors.pink),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 18),
                      _isUploading
                          ? const Center(child: CircularProgressIndicator())
                          : ElevatedButton(
                              onPressed: () async {
                                // Validation
                                if (nameController.text.trim().isEmpty ||
                                    descriptionController.text.trim().isEmpty ||
                                    pointsController.text.trim().isEmpty ||
                                    quantityController.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('All fields are required.')),
                                  );
                                  return;
                                }
                                if (int.tryParse(pointsController.text) == null || int.parse(pointsController.text) < 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Points must be a non-negative integer.')),
                                  );
                                  return;
                                }
                                if (int.tryParse(quantityController.text) == null || int.parse(quantityController.text) < 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Quantity must be a non-negative integer.')),
                                  );
                                  return;
                                }
                                
                                try {
                                  setModalState(() => _isUploading = true);
                                  await _firestore.collection('rewards').doc(reward['id']).update({
                                    'name': nameController.text,
                                    'description': descriptionController.text,
                                    'pointsRequired': int.parse(pointsController.text),
                                    'quantity': int.parse(quantityController.text),
                                  });
                                  if (mounted) Navigator.pop(context, true);
                                } catch (e) {
                                  print('Edit reward error: $e');
                                  if (mounted) setModalState(() => _isUploading = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Failed to update reward: $e')),
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.pink,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text('Save Changes', style: TextStyle(color: Colors.white, fontSize: 16)),
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Future<void> _deleteReward(String rewardId) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Reward'),
        content: const Text('Are you sure you want to delete this reward?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _firestore.collection('rewards').doc(rewardId).delete();
                Navigator.pop(context);
                _loadRewards();
              } catch (e) {
                print('Error deleting reward: $e');
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Manage Rewards', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        foregroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : rewards.isEmpty
              ? const Center(child: Text('There is no reward added', style: TextStyle(fontSize: 18, color: Colors.grey)))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: rewards.length,
                  itemBuilder: (context, index) {
                    final reward = rewards[index];
                    return InkWell(
                      onTap: () async {
                        await _editReward(reward);
                        _loadRewards();
                      },
                      onLongPress: () {
                        _deleteReward(reward['id']);
                      },
                      child: Card(
                        elevation: 4,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Stack(
                            children: [
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: _buildRewardImage(reward['imageUrl']),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Flexible(
                                    child: Text(
                                      reward['name'] ?? '',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.pink,
                                        fontSize: 16,
                                      ),
                                      textAlign: TextAlign.center,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 2,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                ],
                              ),
                              Positioned(
                                top: 10,
                                right: 10,
                                child: GestureDetector(
                                  onTap: () {
                                    _deleteReward(reward['id']);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                    child: const Icon(
                                      Icons.delete,
                                      color: Colors.white,
                                      size: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddRewardPage()),
          );
          if (result == true) {
            _loadRewards();
          }
        },
        backgroundColor: Colors.pink,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

Widget _buildDetailRow(String label, String value) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 100,
        child: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Colors.black87,
          ),
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black54,
          ),
        ),
      ),
    ],
  );
}

class RewardItem extends StatelessWidget {
  final String rewardName;
  final int requiredPoints;
  final String imageUrl;
  final VoidCallback onTap;

  const RewardItem({
    super.key,
    required this.rewardName,
    required this.requiredPoints,
    required this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10),
      elevation: 5,
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            imageUrl,
            width: 70,
            height: 70,
            fit: BoxFit.cover,
          ),
        ),
        title: Text(
          rewardName,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        subtitle: Text('Required Points: $requiredPoints'),
        onTap: onTap,
      ),
    );
  }
}

Widget _buildRewardImage(String? imageUrl) {
  if (imageUrl != null &&
      imageUrl.isNotEmpty &&
      (imageUrl.toString().startsWith('http://') || imageUrl.toString().startsWith('https://')))
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: FadeInImage.assetNetwork(
        placeholder: 'assets/images/placeholder.png',
        image: imageUrl,
        height: 120,
        width: double.infinity,
        fit: BoxFit.cover,
        imageErrorBuilder: (context, error, stackTrace) {
          return Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.pink.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.pink.shade200, width: 1),
            ),
            child: Icon(Icons.card_giftcard, color: Colors.pink, size: 50),
          );
        },
      ),
    );
  else
    return Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.pink.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.pink.shade200, width: 1),
      ),
      child: Icon(Icons.card_giftcard, color: Colors.pink, size: 50),
    );
}
