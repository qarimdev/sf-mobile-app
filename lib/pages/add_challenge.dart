import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AddChallengePage extends StatefulWidget {
  const AddChallengePage({super.key});

  @override
  State<AddChallengePage> createState() => _AddChallengePageState();
}

class _AddChallengePageState extends State<AddChallengePage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _pointsController = TextEditingController();
  final TextEditingController _goalKMController = TextEditingController();
  final TextEditingController _goalTimeController = TextEditingController();
  bool _isLoading = false;
  File? _selectedImage;
  String? _imageUrl;
  final ImagePicker _picker = ImagePicker();
  DateTime? _startDate;
  DateTime? _endDate;
  String _challengeType = 'distance'; // 'distance' or 'duration'

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<String?> uploadImageToCloudinary(File imageFile) async {
    const cloudName = 'dfvgz3rs9';
    const uploadPreset = 'smfaImages';
    final url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
    final request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));
    final response = await request.send();
    if (response.statusCode == 200) {
      final respStr = await response.stream.bytesToString();
      final data = json.decode(respStr);
      return data['secure_url'];
    } else {
      return null;
    }
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(_startDate!)) {
          _endDate = null;
        }
      });
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? (_startDate ?? DateTime.now()),
      firstDate: _startDate ?? DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
    }
  }

  Future<void> _addChallenge() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields with valid values.')),
      );
      return;
    }
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select start and end date.')),
      );
      return;
    }
    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date must be after start date.')),
      );
      return;
    }
    if (_nameController.text.trim().isEmpty ||
        _descriptionController.text.trim().isEmpty ||
        _pointsController.text.trim().isEmpty ||
        (_challengeType == 'distance' && _goalKMController.text.trim().isEmpty) ||
        (_challengeType == 'duration' && _goalTimeController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All fields are required.')),
      );
      return;
    }
    if (int.tryParse(_pointsController.text) == null || int.parse(_pointsController.text) < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Points must be a non-negative integer.')),
      );
      return;
    }
    if (_challengeType == 'distance' && (double.tryParse(_goalKMController.text) == null || double.parse(_goalKMController.text) <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Distance must be a positive number.')),
      );
      return;
    }
    if (_challengeType == 'duration' && (int.tryParse(_goalTimeController.text) == null || int.parse(_goalTimeController.text) <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Duration must be a positive integer.')),
      );
      return;
    }
    setState(() {
      _isLoading = true;
    });
    try {
      String? imageUrl;
      if (_selectedImage != null) {
        imageUrl = await uploadImageToCloudinary(_selectedImage!);
        if (imageUrl == null) {
          throw Exception('Image upload failed');
        }
      } else {
        imageUrl = null;
      }
      final challengeData = {
        'name': _nameController.text,
        'description': _descriptionController.text,
        'points': int.parse(_pointsController.text),
        'imageUrl': imageUrl,
        'startDate': _startDate,
        'endDate': _endDate,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': FirebaseAuth.instance.currentUser?.uid,
        'creatorRole': 'admin',
        'isActive': false,
      };
      if (_challengeType == 'distance') {
        challengeData['goalKM'] = double.parse(_goalKMController.text);
      } else {
        challengeData['goalTime'] = int.parse(_goalTimeController.text);
      }
      await FirebaseFirestore.instance.collection('challenges').add(challengeData);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Challenge added successfully!')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add challenge: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _pointsController.dispose();
    _goalKMController.dispose();
    _goalTimeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2,
        iconTheme: const IconThemeData(color: Colors.pink),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('Add New Challenge', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
            SizedBox(height: 2),
            SizedBox(
              width: 36,
              child: Divider(thickness: 3, color: Colors.pink, height: 0),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              Container(
                width: 6,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.pink,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    bottomLeft: Radius.circular(14),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 10.0),
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        GestureDetector(
                          onTap: _pickImage,
                          child: _selectedImage != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.file(
                                    _selectedImage!,
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Container(
                                  height: 180,
                                  decoration: BoxDecoration(
                                    color: Colors.pink.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.pinkAccent),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(Icons.add_a_photo, color: Colors.pink, size: 40),
                                      SizedBox(height: 8),
                                      Text('Tap to select image (optional)', style: TextStyle(color: Colors.pink)),
                                    ],
                                  ),
                                ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(labelText: 'Challenge Name', border: OutlineInputBorder()),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a challenge name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _descriptionController,
                          decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                          maxLines: 3,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a description';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _pointsController,
                          decoration: const InputDecoration(labelText: 'Points', border: OutlineInputBorder()),
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter points';
                            }
                            if (int.tryParse(value) == null) {
                              return 'Please enter a valid number';
                            }
                            if (int.parse(value) < 0) {
                              return 'Points cannot be negative';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        // Challenge Type Selector
                        Row(
                          children: [
                            const Text('Challenge Type: '),
                            const SizedBox(width: 10),
                            DropdownButton<String>(
                              value: _challengeType,
                              items: const [
                                DropdownMenuItem(value: 'distance', child: Text('Distance')),
                                DropdownMenuItem(value: 'duration', child: Text('Duration')),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _challengeType = value!;
                                });
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_challengeType == 'distance')
                          TextFormField(
                            controller: _goalKMController,
                            decoration: const InputDecoration(labelText: 'Required Distance (km)', border: OutlineInputBorder()),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (_challengeType == 'distance') {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter required distance';
                                }
                                if (double.tryParse(value) == null) {
                                  return 'Please enter a valid number';
                                }
                                if (double.parse(value) <= 0) {
                                  return 'Distance must be greater than 0';
                                }
                              }
                              return null;
                            },
                          ),
                        if (_challengeType == 'duration')
                          TextFormField(
                            controller: _goalTimeController,
                            decoration: const InputDecoration(labelText: 'Required Duration (minutes)', border: OutlineInputBorder()),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (_challengeType == 'duration') {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter required duration';
                                }
                                if (int.tryParse(value) == null) {
                                  return 'Please enter a valid number';
                                }
                                if (int.parse(value) <= 0) {
                                  return 'Duration must be greater than 0';
                                }
                              }
                              return null;
                            },
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _pickStartDate,
                                child: Text(_startDate == null
                                    ? 'Select Start Date'
                                    : 'Start: 	${_startDate!.toLocal().toString().split(' ')[0]}'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _startDate == null ? null : _pickEndDate,
                                child: Text(_endDate == null
                                    ? 'Select End Date'
                                    : 'End: 	${_endDate!.toLocal().toString().split(' ')[0]}'),
                              ),
                            ),
                          ],
                        ),
                        if (_startDate != null && _endDate != null && _endDate!.isBefore(_startDate!))
                          const Padding(
                            padding: EdgeInsets.only(top: 8.0),
                            child: Text('End date must be after start date', style: TextStyle(color: Colors.red)),
                          ),
                        const SizedBox(height: 18),
                        _isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : ElevatedButton(
                                onPressed: _addChallenge,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.pinkAccent,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Add Challenge',
                                  style: TextStyle(color: Colors.white, fontSize: 18),
                                ),
                              ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
