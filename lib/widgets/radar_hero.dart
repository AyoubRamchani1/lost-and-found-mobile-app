import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'sky_decor.dart';

/// Radar animé : des objets « repérés » qui flottent autour d'une loupe.
class RadarHero extends StatefulWidget {
  const RadarHero({super.key, this.size = 220});

  final double size;

  @override
  State<RadarHero> createState() => _RadarHeroState();
}

class _RadarHeroState extends State<RadarHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _item(IconData icon, double angle, double phase) {
    final radius = widget.size * 0.38;
    final bob = math.sin(_controller.value * 2 * math.pi + phase) * 5;
    return Transform.translate(
      offset: Offset(
        math.cos(angle) * radius,
        math.sin(angle) * radius + bob,
      ),
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: AppColors.softShadow,
        ),
        child: Icon(icon, size: 20, color: AppColors.skyDeep),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) => Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _RadarPainter(_controller.value)),
            ),
            _item(Icons.key_rounded, -2.4, 0),
            _item(Icons.smartphone_rounded, -0.5, 1.6),
            _item(Icons.account_balance_wallet_rounded, 1.0, 3.2),
            _item(Icons.backpack_rounded, 2.6, 4.8),
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: AppColors.softShadow,
              ),
              child: const Icon(
                Icons.search_rounded,
                size: 40,
                color: AppColors.skyDeep,
              ),
            ),
            const Positioned(right: 62, top: 62, child: SunDot(size: 16)),
          ],
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final max = size.width / 2;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Ondes qui s'élargissent.
    for (var i = 0; i < 3; i++) {
      final t = (progress + i / 3) % 1;
      ring.color = Colors.white.withAlpha(((1 - t) * 230).round());
      canvas.drawCircle(center, max * t, ring);
    }

    // Faisceau tournant.
    final beam = Paint()
      ..shader = SweepGradient(
        colors: [Colors.white.withAlpha(0), Colors.white.withAlpha(120)],
        stops: const [0.75, 1],
        transform: GradientRotation(progress * 2 * math.pi),
      ).createShader(Rect.fromCircle(center: center, radius: max));
    canvas.drawCircle(center, max, beam);
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.progress != progress;
}
