import 'package:flutter/material.dart';

/// Bas de l'en-tête en forme de vague.
class WaveClipper extends CustomClipper<Path> {
  const WaveClipper();

  @override
  Path getClip(Size s) {
    final p = Path()..lineTo(0, s.height - 34);
    p.quadraticBezierTo(
        s.width * .25, s.height + 6, s.width * .5, s.height - 26);
    p.quadraticBezierTo(
        s.width * .78, s.height - 56, s.width, s.height - 18);
    p
      ..lineTo(s.width, 0)
      ..close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Nuages blancs qui dérivent lentement, à poser derrière un contenu.
class DriftingClouds extends StatefulWidget {
  const DriftingClouds({super.key});

  @override
  State<DriftingClouds> createState() => _DriftingCloudsState();
}

class _DriftingCloudsState extends State<DriftingClouds>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _CloudPainter(_c.value)),
      ),
    );
  }
}

class _CloudPainter extends CustomPainter {
  _CloudPainter(this.t);

  final double t;

  // y (fraction), échelle, vitesse (entière = boucle sans saut), départ, opacité
  static const _clouds = <List<double>>[
    [0.10, 1.0, 1, 0.05, 170],
    [0.34, 0.7, 2, 0.45, 120],
    [0.62, 1.2, 1, 0.70, 110],
    [0.82, 0.8, 2, 0.20, 90],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final c in _clouds) {
      final s = c[1];
      final span = size.width + 240 * s;
      final x = ((c[3] + t * c[2]) % 1) * span - 120 * s;
      final paint = Paint()..color = Colors.white.withAlpha(c[4].round());
      _cloud(canvas, Offset(x, size.height * c[0]), s, paint);
    }
  }

  void _cloud(Canvas canvas, Offset o, double s, Paint p) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: o, width: 120 * s, height: 34 * s),
        Radius.circular(17 * s),
      ),
      p,
    );
    canvas.drawCircle(o + Offset(-28 * s, -12 * s), 24 * s, p);
    canvas.drawCircle(o + Offset(6 * s, -22 * s), 30 * s, p);
    canvas.drawCircle(o + Offset(38 * s, -9 * s), 20 * s, p);
  }

  @override
  bool shouldRepaint(_CloudPainter old) => old.t != t;
}

/// Petit soleil décoratif (accent jaune).
class SunDot extends StatelessWidget {
  const SunDot({super.key, this.size = 14});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFFFFC93C),
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0x66FFC93C), blurRadius: 10)],
      ),
    );
  }
}

/// En-tête bleu ciel avec nuages et vague, commun à tous les écrans internes.
class SkyHeader extends StatelessWidget {
  const SkyHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.trailing,
    this.child,
    this.showBack = true,
  });

  final String title;
  final String? subtitle;
  final Widget? eyebrow; // petit widget au-dessus du titre
  final Widget? trailing; // action en haut à droite
  final Widget? child; // contenu sous le titre (ex : barre de recherche)
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF0B2A43);
    return ClipPath(
      clipper: const WaveClipper(),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE0F2FE), Color(0xFFBAE6FD), Color(0xFF5CC8FA)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: DriftingClouds()),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 8, 62),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (showBack)
                          const BackButton(color: ink)
                        else
                          const SizedBox(height: 48),
                        const Spacer(),
                        if (trailing != null) trailing!,
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 16, right: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (eyebrow != null) ...[
                            eyebrow!,
                            const SizedBox(height: 12),
                          ],
                          Text(
                            title,
                            style: const TextStyle(
                              color: ink,
                              fontSize: 30,
                              height: 1.15,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          if (subtitle != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(subtitle!,
                                  style: const TextStyle(color: ink)),
                            ),
                          if (child != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: child,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
