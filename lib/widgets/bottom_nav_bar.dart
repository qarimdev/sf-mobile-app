import 'package:flutter/material.dart';
import 'package:fitness_app/pages/home_page.dart';
import 'package:fitness_app/pages/activities.dart';
import 'package:fitness_app/pages/play.dart';
import 'package:fitness_app/pages/leaderboards.dart';
import 'package:fitness_app/pages/account.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int)? onHomeTap;

  const BottomNavBar({
    Key? key,
    required this.currentIndex,
    this.onHomeTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        BottomNavigationBar(
          selectedItemColor: Colors.pink,
          unselectedItemColor: Colors.grey,
          currentIndex: currentIndex,
          type: BottomNavigationBarType.fixed,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          onTap: (index) {
            if (index == 0) {
              // Navigate to Home page
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const MainPage()),
              );
            } else if (index == 1) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const ActivitiesPage()),
              );
            } else if (index == 2) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const PlayPage()),
              );
            } else if (index == 3) {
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
            BottomNavigationBarItem(icon: Icon(Icons.grid_view_rounded), label: ""),
            BottomNavigationBarItem(icon: Icon(Icons.local_fire_department), label: ""),
            BottomNavigationBarItem(
              icon: CircleAvatar(
                backgroundColor: Colors.pink,
                radius: 24,
                child: Icon(Icons.play_arrow, color: Colors.white),
              ),
              label: ""
            ),
            BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: ""),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: ""),
          ],
        ),
        // Line indicator below selected icon
        Positioned(
          left: MediaQuery.of(context).size.width / 5 * currentIndex + MediaQuery.of(context).size.width / 10 - 10,
          bottom: 8,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: 20,
            height: 3,
            decoration: BoxDecoration(
              color: Colors.pink,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ],
    );
  }
} 
