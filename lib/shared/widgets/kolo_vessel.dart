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
    final fill = context.resolve(KoloColors.clay);
    final track = context.resolve(KoloColors.track);
    final rim = context.resolve(KoloColors.separator);
    final slot = context.resolve(KoloColors.secondaryLabel);

    Widget paint(double value) => CustomPaint(
          size: Size(size, size * 1.15),
          painter: _VesselPainter(
            progress: value,
            fill: fill,
            track: track,
            rim: rim,
            slot: slot,
          ),
        );

    final vessel = context.reduceMotion
        ? paint(clamped)
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: clamped),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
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

class _VesselPainter extends CustomPainter {
  _VesselPainter({
    required this.progress,
    required this.fill,
    required this.track,
    required this.rim,
    required this.slot,
  });

  final double progress;
  final Color fill;
  final Color track;
  final Color rim;
  final Color slot;

  /// A round-bellied pot with a short neck and rolled lip.
  static Path vesselPath(Size s) {
    final w = s.width, h = s.height, cx = w / 2;
    final lip = w * 0.44, neck = w * 0.34;
    return Path()
      ..moveTo(cx - lip / 2, h * 0.02)
      ..quadraticBezierTo(cx, -h * 0.01, cx + lip / 2, h * 0.02)
      ..quadraticBezierTo(cx + lip / 2 + w * 0.02, h * 0.07, cx + neck / 2, h * 0.11)
      ..lineTo(cx + neck / 2, h * 0.16)
      ..cubicTo(cx + neck / 2 + w * 0.05, h * 0.22, w, h * 0.30, w, h * 0.58)
      ..cubicTo(w, h * 0.86, w * 0.78, h, cx, h)
      ..cubicTo(w * 0.22, h, 0, h * 0.86, 0, h * 0.58)
      ..cubicTo(0, h * 0.30, cx - neck / 2 - w * 0.05, h * 0.22, cx - neck / 2, h * 0.16)
      ..lineTo(cx - neck / 2, h * 0.11)
      ..quadraticBezierTo(cx - lip / 2 - w * 0.02, h * 0.07, cx - lip / 2, h * 0.02)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = vesselPath(size);
    canvas.drawPath(path, Paint()..color = track);

    if (progress > 0) {
      // The usable belly runs from the base up to the neck.
      final top = size.height * 0.16;
      final level = size.height - (size.height - top) * progress;
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
          Rect.fromLTRB(0, level, size.width, size.height), Paint()..color = fill);
      // A thin highlight line at the fill level reads as the surface of coins.
      canvas.drawLine(
        Offset(0, level),
        Offset(size.width, level),
        Paint()
          ..color = const Color(0x40FFFFFF)
          ..strokeWidth = size.width * 0.02,
      );
      canvas.restore();
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = rim,
    );

    // The coin slot.
    final slotWidth = size.width * 0.2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height * 0.035),
          width: slotWidth,
          height: size.height * 0.03,
        ),
        Radius.circular(size.height * 0.02),
      ),
      Paint()..color = slot,
    );
  }

  @override
  bool shouldRepaint(_VesselPainter old) =>
      old.progress != progress ||
      old.fill != fill ||
      old.track != track ||
      old.rim != rim;
}
