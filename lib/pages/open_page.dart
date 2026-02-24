import 'package:flutter/material.dart';
import 'package:fitness_app/pages/loading_page.dart';
import 'package:google_fonts/google_fonts.dart';

class OpenPage extends StatefulWidget {
  const OpenPage({super.key});

  @override
  State<OpenPage> createState() => _OpenPageState();
}

class _OpenPageState extends State<OpenPage> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  String _typedTitle = '';
  final String _fullTitle = 'SFMA';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );
    _slideAnimation = Tween<Offset>(begin: Offset.zero, end: const Offset(-0.06, 0)).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _controller.forward();
    // Start typing after fade and slide
    Future.delayed(const Duration(milliseconds: 1200), _startTyping);
  }

  void _startTyping() async {
    for (int i = 0; i <= _fullTitle.length; i++) {
      await Future.delayed(const Duration(milliseconds: 320)); // slower typing
      if (!mounted) return;
      setState(() {
        _typedTitle = _fullTitle.substring(0, i);
      });
    }
    // After typing is done, wait 1 second, then navigate
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoadingPage()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/logoapp.png',
                          width: 120,
                        ),
                        const SizedBox(width: 12),
                        // Typing title beside logo
                        AnimatedOpacity(
                          opacity: _typedTitle.isNotEmpty ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            _typedTitle,
                            style: GoogleFonts.cabin(
                              fontSize: 44,
                              fontWeight: FontWeight.bold,
                              color: const Color.fromARGB(255, 234, 70, 124),
                              shadows: [
                                Shadow(
                                  blurRadius: 8,
                                  color: Color.fromARGB(120, 214, 79, 117),
                                  offset: Offset(2, 2),
                                ),
                                Shadow(
                                  blurRadius: 12,
                                  color: const Color.fromARGB(66, 234, 97, 168),
                                  offset: Offset(4, 4),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
              child: const SizedBox.shrink(), // child is not used
            ),
          ),
          // Bottom text
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Center(
              child: AnimatedOpacity(
                opacity: _typedTitle == _fullTitle ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                child: const Text(
                  'FSKM Based',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.pink,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
