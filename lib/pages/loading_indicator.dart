import 'package:flutter/material.dart';
import 'dart:math';
import 'package:lottie/lottie.dart';

class RunningLoadingIndicator extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final double size;
  const RunningLoadingIndicator({
    Key? key,
    required this.progress,
    this.size = 180,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 8.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size(size, size),
                    painter: _ArcPainter(progress: progress, color: Colors.pink, strokeWidth: 10),
                  ),
                  // Add a pink circle behind the animation for contrast
                  Container(
                    width: size * 0.52,
                    height: size * 0.52,
                    decoration: const BoxDecoration(
                      color: Colors.pink,
                      shape: BoxShape.circle,
                    ),
                  ),
                  // Lottie running animation
                  SizedBox(
                    width: size * 0.52,
                    height: size * 0.52,
                    child: Lottie.asset(
                      'assets/animations/lf30_xz9lhzhx.json',
                      repeat: true,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;
  _ArcPainter({required this.progress, required this.color, this.strokeWidth = 8});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final startAngle = -pi / 2;
    final sweepAngle = 2 * pi * progress;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect.deflate(strokeWidth / 2), startAngle, sweepAngle, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
} 
