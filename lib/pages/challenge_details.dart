import 'package:flutter/material.dart';
import 'package:fitness_app/pages/controller/ChallengeController.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChallengeDetailsPage extends StatefulWidget {
  final String challengeId;
  final String challengeName;
  final String description;
  final String imageUrl;
  final bool isAdmin; // New: Flag to check if the user is admin
  final int points; // Points to be earned upon completion
  final bool isActive;

  const ChallengeDetailsPage({
    super.key,
    required this.challengeId,
    required this.challengeName,
    required this.description,
    required this.imageUrl,
    required this.points, // Pass the points as a parameter
    this.isAdmin = false, // Default to false for students
    required this.isActive,
  });

  @override
  State<ChallengeDetailsPage> createState() => _ChallengeDetailsPageState();
}

class _ChallengeDetailsPageState extends State<ChallengeDetailsPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.pop(context); // Go back to the previous screen
          },
        ),
        title: const Text(
          'Challenge Details',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Challenge Title
                Text(
                  widget.challengeName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                // Challenge Image
                (widget.imageUrl.isNotEmpty && widget.imageUrl.startsWith('http'))
                    ? Container(
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          image: DecorationImage(
                            image: NetworkImage(widget.imageUrl),
                            fit: BoxFit.cover,
                          ),
                        ),
                      )
                    : Container(
                        height: 200,
                        decoration: BoxDecoration(
                          color: Colors.pink.shade100,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Center(
                          child: Text(
                            widget.challengeName.isNotEmpty ? widget.challengeName[0].toUpperCase() : '?',
                            style: const TextStyle(fontSize: 80, fontWeight: FontWeight.bold, color: Colors.pink),
                          ),
                        ),
                      ),
                const SizedBox(height: 20),
                // Challenge Description
                Text(
                  widget.description,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 20),
                // Points Section
                const Text(
                  "Points for Completion:",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${widget.points} points',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 20),
                // Admin: Activate Challenge Button
                if (widget.isAdmin && !widget.isActive)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () async {
                        await ChallengeController().activateChallenge(widget.challengeId);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Challenge activated!')),
                          );
                          Navigator.pop(context);
                        }
                      },
                      child: const Text('Activate this Challenge', style: TextStyle(fontSize: 18, color: Colors.white)),
                    ),
                  ),
                // Action Button (Join or Edit Challenge)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.isAdmin ? Colors.grey : Colors.pink,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: widget.isAdmin
                        ? null
                        : () async {
                            final user = FirebaseAuth.instance.currentUser;
                            if (user == null) return;
                            final userDocRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
                            final userDoc = await userDocRef.get();
                            final joinedChallenges = List<String>.from(userDoc.data()?['joinedChallenges'] ?? []);
                            final joinedChallengeDates = Map<String, dynamic>.from(userDoc.data()?['joinedChallengeDates'] ?? {});
                            if (joinedChallenges.contains(widget.challengeId)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("You have already joined this challenge.")),
                              );
                              return;
                            }
                            joinedChallenges.add(widget.challengeId);
                            joinedChallengeDates[widget.challengeId] = DateTime.now();
                            await userDocRef.update({
                              'joinedChallenges': joinedChallenges,
                              'joinedChallengeDates': joinedChallengeDates,
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("You joined the challenge!")),
                            );
                          },
                    child: Text(
                      widget.isAdmin ? 'ADMIN CANNOT JOIN CHALLENGE' : 'JOIN CHALLENGE',
                      style: const TextStyle(fontSize: 18, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
