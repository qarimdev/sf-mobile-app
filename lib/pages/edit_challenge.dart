import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class EditChallengeSheet extends StatefulWidget {
  final String challengeId;
  final String challengeTitle;
  final String description;
  final String requirements;
  final String points;
  final String imageUrl;

  const EditChallengeSheet({
    super.key,
    required this.challengeId,
    required this.challengeTitle,
    required this.description,
    required this.requirements,
    required this.points,
    required this.imageUrl,
  });

  @override
  State<EditChallengeSheet> createState() => _EditChallengeSheetState();
}

class _EditChallengeSheetState extends State<EditChallengeSheet> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _requirementsController;
  late TextEditingController _pointsController;
  File? _selectedImage;
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.challengeTitle);
    _descriptionController = TextEditingController(text: widget.description);
    _requirementsController = TextEditingController(text: widget.requirements);
    _pointsController = TextEditingController(text: widget.points);
    _imageUrl = widget.imageUrl;
  }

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

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title & Close Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Edit Challenge",
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Image picker and preview
                GestureDetector(
                  onTap: _pickImage,
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            _selectedImage!,
                            height: 120,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      : (_imageUrl != null && _imageUrl!.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                _imageUrl!,
                                height: 120,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Container(
                              height: 120,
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
                                  Text('Tap to select image', style: TextStyle(color: Colors.pink)),
                                ],
                              ),
                            )),
                ),
                const SizedBox(height: 20),
                _buildTextField("Challenge Title", Icons.title, controller: _titleController),
                _buildTextField("Description", Icons.description, controller: _descriptionController),
                _buildTextField("Requirements", Icons.list, controller: _requirementsController),
                _buildTextField("Points", Icons.stars, controller: _pointsController, keyboardType: TextInputType.number),
                const SizedBox(height: 20),
                _isUploading
                    ? const Center(child: CircularProgressIndicator())
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.pink,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () async {
                            setState(() => _isUploading = true);
                            String? imageUrl = _imageUrl;
                            if (_selectedImage != null) {
                              final uploadedUrl = await uploadImageToCloudinary(_selectedImage!);
                              if (uploadedUrl != null) {
                                imageUrl = uploadedUrl;
                              } else {
                                setState(() => _isUploading = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Image upload failed.')),
                                );
                                return;
                              }
                            }
                            await FirebaseFirestore.instance.collection('challenges').doc(widget.challengeId).update({
                              'title': _titleController.text,
                              'description': _descriptionController.text,
                              'requirements': _requirementsController.text,
                              'points': int.tryParse(_pointsController.text) ?? 0,
                              'imageUrl': imageUrl ?? '',
                            });
                            if (!mounted) return;
                            Navigator.pop(context, true);
                          },
                          child: const Text("Save Changes", style: TextStyle(fontSize: 16)),
                        ),
                      ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTextField(String label, IconData icon, {required TextEditingController controller, TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
