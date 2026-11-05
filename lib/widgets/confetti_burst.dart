import 'dart:math';
import 'package:flutter/material.dart';

/// Lightweight, 60fps Canvas-based particle explosion celebration widget.
class ConfettiBurst extends StatefulWidget {
  final int particleCount;
  final Duration duration;

  const ConfettiBurst({
    super.key,
    this.particleCount = 55,
    this.duration = const Duration(milliseconds: 2200),
  });

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late List<_Particle> _particles;
  final Random _rng = Random();

  static const List<Color> _palette = [
    Color(0xFFFFC107), // Amber / Gold
    Color(0xFF4ADE80), // Vibrant Green
    Color(0xFFFFB300), // Rich Gold
    Color(0xFF2DD4BF), // Bright Teal
    Color(0xFFFF8F00), // Warm Orange
    Color(0xFF60A5FA), // Soft Blue
    Color(0xFFF472B6), // Pink
  ];

  @override
  void initState() {
    super.initState();
    _particles = List.generate(widget.particleCount, (_) => _createParticle());
    _ctrl = AnimationController(vsync: this, duration: widget.duration)
      ..forward();
  }

  _Particle _createParticle() {
    final angle = _rng.nextDouble() * 2 * pi;
    final speed = 120 + _rng.nextDouble() * 260;
    return _Particle(
      color: _palette[_rng.nextInt(_palette.length)],
      angle: angle,
      speed: speed,
      size: 4 + _rng.nextDouble() * 6,
      isCircle: _rng.nextBool(),
      rotationSpeed: (_rng.nextDouble() - 0.5) * 8,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(
              particles: _particles,
              progress: _ctrl.value,
            ),
          );
        },
      ),
    );
  }
}

class _Particle {
  final Color color;
  final double angle;
  final double speed;
  final double size;
  final bool isCircle;
  final double rotationSpeed;

  const _Particle({
    required this.color,
    required this.angle,
    required this.speed,
    required this.size,
    required this.isCircle,
    required this.rotationSpeed,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1.0) return;

    final center = Offset(size.width / 2, size.height * 0.42);
    final paint = Paint()..style = PaintingStyle.fill;

    // Fade out towards the end
    final alpha = (1.0 - progress).clamp(0.0, 1.0);

    for (final p in particles) {
      // Ease out distance with air drag
      final distance = p.speed * (1 - pow(1 - progress, 2));
      // Add slight gravity
      final gravity = 220 * progress * progress;

      final dx = center.dx + cos(p.angle) * distance;
      final dy = center.dy + sin(p.angle) * distance + gravity;

      paint.color = p.color.withValues(alpha: alpha);

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(p.rotationSpeed * progress * pi);

      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.6,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
