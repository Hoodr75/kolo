import 'package:flutter/cupertino.dart';
import 'package:kolo/shared/design_system/theme.dart';

/// Kolo's signature element: a savings goal drawn as a clay kolo, the money
/// box many Nigerians grew up saving coins in, that fills as the goal grows.
/// It is the only decorative flourish in the app; everything around it uses
/// standard system components.
class KoloVessel extends StatelessWidget {
  const KoloVessel({
    super.key,
    required this.progress,
    this.size = 56,
    this.semanticLabel,
  });

  /// 0-1.
  final double progress;

  /// Width; height is 1.15 times this.
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;

    Widget paint(double value) => CustomPaint(
      size: Size(size, size * 1.15),
      painter: _VesselPainter(progress: value, dark: dark),
    );

    final vessel = context.reduceMotion
        ? paint(clamped)
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: clamped),
            duration: const Duration(milliseconds: 900),
            curve: KoloMotion.easeOut,
            builder: (_, value, _) => paint(value),
          );

    return Semantics(
      image: semanticLabel != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: vessel,
    );
  }
}

/// Painted like the 3D icon set: one light source at the top left, a
/// contact shadow, a darker turned edge and a glossy highlight.
class _VesselPainter extends CustomPainter {
  _VesselPainter({required this.progress, required this.dark});

  final double progress;
  final bool dark;

  // Unfired clay (empty) and fired clay (saved).
  static const _emptyLight = Color(0xFFF7EBDD);
  static const _emptyDark = Color(0xFFD9BFA3);
  static const _emptyLightNight = Color(0xFF4A3A30);
  static const _emptyDarkNight = Color(0xFF2E241E);
  static const _fillLight = Color(0xFFE0754A);
  static const _fillDark = Color(0xFF8E3A20);
  static const _rimShade = Color(0x33000000);

  /// A round-bellied pot with a short neck and rolled lip.
  static Path vesselPath(Size s) {
    final w = s.width, h = s.height, cx = w / 2;
    final lip = w * 0.44, neck = w * 0.34;
    return Path()
      ..moveTo(cx - lip / 2, h * 0.02)
      ..quadraticBezierTo(cx, -h * 0.01, cx + lip / 2, h * 0.02)
      ..quadraticBezierTo(
        cx + lip / 2 + w * 0.02,
        h * 0.07,
        cx + neck / 2,
        h * 0.11,
      )
      ..lineTo(cx + neck / 2, h * 0.16)
      ..cubicTo(cx + neck / 2 + w * 0.05, h * 0.22, w, h * 0.30, w, h * 0.58)
      ..cubicTo(w, h * 0.86, w * 0.78, h, cx, h)
      ..cubicTo(w * 0.22, h, 0, h * 0.86, 0, h * 0.58)
      ..cubicTo(
        0,
        h * 0.30,
        cx - neck / 2 - w * 0.05,
        h * 0.22,
        cx - neck / 2,
        h * 0.16,
      )
      ..lineTo(cx - neck / 2, h * 0.11)
      ..quadraticBezierTo(
        cx - lip / 2 - w * 0.02,
        h * 0.07,
        cx - lip / 2,
        h * 0.02,
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final body = Rect.fromLTWH(0, 0, w, h);
    final path = vesselPath(size);

    // Contact shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.99),
        width: w * 0.8,
        height: h * 0.09,
      ),
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                const Color(0xFF2A1A10).withValues(alpha: dark ? 0.5 : 0.25),
                const Color(0x002A1A10),
              ],
            ).createShader(
              Rect.fromCenter(
                center: Offset(w / 2, h * 0.99),
                width: w * 0.8,
                height: h * 0.09,
              ),
            ),
    );

    // Unfilled clay, lit from the top left.
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.45, -0.35),
          radius: 0.95,
          colors: dark
              ? const [_emptyLightNight, _emptyDarkNight]
              : const [_emptyLight, _emptyDark],
        ).createShader(body),
    );

    if (progress > 0) {
      final top = h * 0.16;
      final level = h - (h - top) * progress;
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
        Rect.fromLTRB(0, level, w, h),
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.2),
            radius: 1.0,
            colors: const [_fillLight, _fillDark],
          ).createShader(body),
      );
      // The surface of the coins: a lighter ellipse at the fill line.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w / 2, level),
          width: w * 1.1,
          height: h * 0.06,
        ),
        Paint()..color = const Color(0x55FFD2B8),
      );
      canvas.restore();
    }

    // Turned edge: darken the right and bottom of the belly.
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.2, -0.6),
          end: Alignment(1, 1),
          colors: [Color(0x00000000), _rimShade],
        ).createShader(body),
    );
    canvas.restore();

    // Gloss.
    final gloss = Rect.fromCenter(
      center: Offset(w * 0.32, h * 0.42),
      width: w * 0.22,
      height: h * 0.3,
    );
    canvas.save();
    canvas.translate(gloss.center.dx, gloss.center.dy);
    canvas.rotate(0.35);
    canvas.translate(-gloss.center.dx, -gloss.center.dy);
    canvas.drawOval(
      gloss,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFFFFF).withValues(alpha: dark ? 0.22 : 0.6),
            const Color(0x00FFFFFF),
          ],
        ).createShader(gloss),
    );
    canvas.restore();

    // The coin slot.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w / 2, h * 0.035),
          width: w * 0.22,
          height: h * 0.035,
        ),
        Radius.circular(h * 0.02),
      ),
      Paint()..color = const Color(0xFF5A2A18),
    );
  }

  @override
  bool shouldRepaint(_VesselPainter old) =>
      old.progress != progress || old.dark != dark;
}
