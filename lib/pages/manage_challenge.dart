import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitness_app/pages/add_challenge.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ManageChallengesPage extends StatefulWidget {
  const ManageChallengesPage({super.key});

  @override
  State<ManageChallengesPage> createState() => _ManageChallengesPageState();
}

class _ManageChallengesPageState extends State<ManageChallengesPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> challenges = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadChallenges();
  }

  Future<void> _loadChallenges() async {
    setState(() {
      isLoading = true;
    });
    try {
      final snapshot = await _firestore.collection('challenges').where('creatorRole', isEqualTo: 'admin').get();
      challenges = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      print('Error loading challenges: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _addChallenge() async {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();
    final TextEditingController pointsController = TextEditingController();
    final TextEditingController distanceController = TextEditingController();

    await showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Challenge Name'),
                ),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                ),
                TextField(
                  controller: pointsController,
                  decoration: const InputDecoration(labelText: 'Points'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: distanceController,
                  decoration: const InputDecoration(labelText: 'Required Distance (km)'),
                  keyboardType: TextInputType.number,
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
                        // Validation
                        if (nameController.text.trim().isEmpty ||
                            descriptionController.text.trim().isEmpty ||
                            pointsController.text.trim().isEmpty ||
                            distanceController.text.trim().isEmpty) {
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
                        if (double.tryParse(distanceController.text) == null || double.parse(distanceController.text) <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Distance must be a positive number.')),
                          );
                          return;
                        }
                        
                        try {
                          await _firestore.collection('challenges').add({
                            'name': nameController.text,
                            'description': descriptionController.text,
                            'points': int.parse(pointsController.text),
                            'goalKM': double.parse(distanceController.text),
                            'createdAt': FieldValue.serverTimestamp(),
                            'createdBy': FirebaseAuth.instance.currentUser?.uid,
                            'creatorRole': 'admin',
                          });
                          Navigator.pop(context);
                          _loadChallenges();
                        } catch (e) {
                          print('Error adding challenge: $e');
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
      ),
      isScrollControlled: true,
    );
  }



  Future<void> _editChallenge(Map<String, dynamic> challenge) async {
    final TextEditingController nameController = TextEditingController(text: challenge['name']);
    final TextEditingController descriptionController = TextEditingController(text: challenge['description']);
    final TextEditingController pointsController = TextEditingController(text: challenge['points'].toString());
    final TextEditingController distanceController = TextEditingController(text: challenge['goalKM']?.toString() ?? '');
    final TextEditingController durationController = TextEditingController(text: challenge['goalTime']?.toString() ?? '');
    bool isActive = challenge['isActive'] ?? true;
    String challengeType = challenge.containsKey('goalKM') ? 'distance' : 'duration';

    await showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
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
                            const Icon(Icons.flag, color: Colors.pink, size: 28),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text('Edit Challenge', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.pink)),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.grey),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Form fields
                        TextField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'Challenge Name',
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
                            labelText: 'Points',
                            prefixIcon: Icon(Icons.star, color: Colors.pink),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Text('Challenge Type: ', style: TextStyle(fontWeight: FontWeight.w500)),
                            const SizedBox(width: 10),
                            DropdownButton<String>(
                              value: challengeType,
                              items: const [
                                DropdownMenuItem(value: 'distance', child: Text('Distance')),
                                DropdownMenuItem(value: 'duration', child: Text('Duration')),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setModalState(() {
                                    challengeType = value;
                                  });
                                }
                              },
                            ),
                          ],
                        ),
                        if (challengeType == 'distance')
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: TextField(
                              controller: distanceController,
                              decoration: const InputDecoration(
                                labelText: 'Required Distance (km)',
                                prefixIcon: Icon(Icons.directions_run, color: Colors.pink),
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        if (challengeType == 'duration')
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: TextField(
                              controller: durationController,
                              decoration: const InputDecoration(
                                labelText: 'Required Duration (minutes)',
                                prefixIcon: Icon(Icons.timer, color: Colors.pink),
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.pink.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: SwitchListTile(
                                  title: const Text('Active', style: TextStyle(fontWeight: FontWeight.w500)),
                                  value: isActive,
                                  activeColor: Colors.pink,
                                  onChanged: (val) => setModalState(() => isActive = val),
                                ),
                              ),
                            ),
                          ],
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
                                // Validation
                                if (nameController.text.trim().isEmpty ||
                                    descriptionController.text.trim().isEmpty ||
                                    pointsController.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Name, description, and points are required.')),
                                  );
                                  return;
                                }
                                if ((challengeType == 'distance' && distanceController.text.trim().isEmpty) ||
                                    (challengeType == 'duration' && durationController.text.trim().isEmpty)) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Distance or duration is required.')),
                                  );
                                  return;
                                }
                                if (int.tryParse(pointsController.text) == null || int.parse(pointsController.text) < 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Points must be a non-negative integer.')),
                                  );
                                  return;
                                }
                                if (challengeType == 'distance') {
                                  if (double.tryParse(distanceController.text) == null || double.parse(distanceController.text) <= 0) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Distance must be a positive number.')),
                                    );
                                    return;
                                  }
                                } else {
                                  if (int.tryParse(durationController.text) == null || int.parse(durationController.text) <= 0) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Duration must be a positive integer.')),
                                    );
                                    return;
                                  }
                                }
                                
                                try {
                                  final updateData = {
                                    'name': nameController.text,
                                    'description': descriptionController.text,
                                    'points': int.parse(pointsController.text),
                                    'isActive': isActive,
                                    'updatedAt': FieldValue.serverTimestamp(),
                                  };
                                  if (challengeType == 'distance') {
                                    updateData['goalKM'] = double.parse(distanceController.text);
                                    updateData.remove('goalTime');
                                  } else {
                                    updateData['goalTime'] = int.parse(durationController.text);
                                    updateData.remove('goalKM');
                                  }
                                  await _firestore.collection('challenges').doc(challenge['id']).update(updateData);
                                  Navigator.pop(context);
                                  _loadChallenges();
                                } catch (e) {
                                  print('Error updating challenge: $e');
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.pink,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              child: const Text('Save'),
                            ),
                          ],
                        ),
                      ],
                    ),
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

  Future<void> _deleteChallenge(String challengeId) async {
    // Fetch the challenge to check its startDate
    final doc = await _firestore.collection('challenges').doc(challengeId).get();
    final data = doc.data();
    DateTime? startDate;
    if (data != null && data['startDate'] != null) {
      if (data['startDate'] is Timestamp) {
        startDate = (data['startDate'] as Timestamp).toDate();
      } else if (data['startDate'] is DateTime) {
        startDate = data['startDate'] as DateTime;
      } else if (data['startDate'] is String) {
        startDate = DateTime.tryParse(data['startDate']);
      }
    }
    final now = DateTime.now();
    if (startDate != null && !now.isBefore(startDate)) {
      // Challenge has started or is in the past
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cannot Delete Challenge'),
          content: const Text('You cannot delete a challenge that has already started.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    await showModalBottomSheet(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Challenge'),
        content: const Text('Are you sure you want to delete this challenge?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _firestore.collection('challenges').doc(challengeId).delete();
                Navigator.pop(context);
                _loadChallenges();
              } catch (e) {
                print('Error deleting challenge: $e');
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, bool isExpired) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label ',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isExpired ? Colors.grey : Colors.pink,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: isExpired ? const TextStyle(color: Colors.grey) : null,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Manage Challenges', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        foregroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : challenges.isEmpty
              ? const Center(child: Text('There is no challenge added', style: TextStyle(fontSize: 18, color: Colors.grey)))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: challenges.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemBuilder: (context, index) {
                    final challenge = challenges[index];
                    DateTime? endDate;
                    if (challenge['endDate'] != null) {
                      if (challenge['endDate'] is Timestamp) {
                        endDate = (challenge['endDate'] as Timestamp).toDate();
                      } else if (challenge['endDate'] is DateTime) {
                        endDate = challenge['endDate'] as DateTime;
                      } else if (challenge['endDate'] is String) {
                        endDate = DateTime.tryParse(challenge['endDate']);
                      }
                    }
                    final now = DateTime.now();
                    final isExpired = endDate != null && now.isAfter(endDate);
                    final imageUrl = challenge['imageUrl'];
                    return InkWell(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            title: Row(
                              children: [
                                Expanded(child: Text(challenge['name'] ?? '')),
                                if (isExpired)
                                  const Icon(Icons.lock_clock, color: Colors.grey),
                              ],
                            ),
                            content: SizedBox(
                              height: MediaQuery.of(context).size.height * 0.6,
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (imageUrl != null && imageUrl.isNotEmpty && (imageUrl.toString().startsWith('http://') || imageUrl.toString().startsWith('https://')))
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: FadeInImage.assetNetwork(
                                          placeholder: 'assets/images/placeholder.png',
                                          image: imageUrl,
                                          height: 140,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    else
                                      Container(
                                        height: 140,
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: Colors.pink.shade50,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: Colors.pink.shade200, width: 1),
                                        ),
                                        child: Icon(Icons.flag, color: Colors.pink, size: 50),
                                      ),
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.grey.shade200, width: 0.5),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          _buildDetailRow('Description:', challenge['description'] ?? '', isExpired),
                                          const SizedBox(height: 8),
                                          _buildDetailRow('Points:', '${challenge['points'] ?? ''}', isExpired),
                                          const SizedBox(height: 8),
                                          _buildDetailRow('Distance:', '${challenge['goalKM'] ?? ''} km', isExpired),
                                          if (endDate != null) ...[
                                            const SizedBox(height: 8),
                                            _buildDetailRow('End Date:', '${endDate.toLocal()}', isExpired),
                                          ],
                                          const SizedBox(height: 8),
                                          _buildDetailRow('Active:', challenge['isActive'] == true ? 'Yes' : 'No', isExpired),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            actions: [
                              OutlinedButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Close', style: TextStyle(color: Colors.grey)),
                              ),
                              if (!isExpired) ...[
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.pink,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _editChallenge(challenge);
                                  },
                                  child: const Text('Edit'),
                                ),
                              ],
                              if (isExpired) ...[
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _deleteChallenge(challenge['id']);
                                  },
                                  child: const Text('Delete'),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                      child: Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        color: Colors.white,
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
                                      child: (imageUrl != null && imageUrl.isNotEmpty && (imageUrl.toString().startsWith('http://') || imageUrl.toString().startsWith('https://')))
                                          ? FadeInImage.assetNetwork(
                                              placeholder: 'assets/images/placeholder.png',
                                              image: imageUrl,
                                              height: 80,
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                            )
                                          : Container(
                                              height: 80,
                                              width: double.infinity,
                                              color: Colors.pink.shade50,
                                              child: Icon(Icons.flag, color: Colors.pink, size: 40),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Flexible(
                                    child: Text(
                                      challenge['name'] ?? '',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isExpired ? Colors.grey : Colors.pink,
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
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: isExpired ? Colors.grey : Colors.pink,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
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
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddChallengePage()),
          );
          _loadChallenges();
        },
        backgroundColor: Colors.pink,
        shape: const CircleBorder(),
        elevation: 2,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
