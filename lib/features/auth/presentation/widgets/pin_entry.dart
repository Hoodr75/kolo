import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/domain/pin_policy.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';

/// Six-digit PIN entry with an on-screen keypad.
///
/// The PIN never goes through the system keyboard, so there is no keyboard
/// cache, autocorrect or third-party keyboard exposure (MASVS-PLATFORM-3).
/// Hardware keyboards also work, for the web build and accessibility
/// keyboards.
class PinEntry extends StatefulWidget {
  const PinEntry({
    super.key,
    required this.onCompleted,
    this.enabled = true,
    this.message,
    this.messageIsError = false,
    this.biometricKind = BiometricKind.none,
    this.onBiometric,
  });

  /// Return true to accept; false shakes the dots and clears them.
  final Future<bool> Function(String pin) onCompleted;
  final bool enabled;
  final String? message;
  final bool messageIsError;
  final BiometricKind biometricKind;
  final VoidCallback? onBiometric;

  @override
  State<PinEntry> createState() => PinEntryState();
}

class PinEntryState extends State<PinEntry>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  bool _busy = false;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  void clear() => setState(() => _pin = '');

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  bool get _accepting => widget.enabled && !_busy;

  void _add(String digit) {
    if (!_accepting || _pin.length >= PinPolicy.length) return;
    Haptics.tap();
    setState(() => _pin += digit);
    if (_pin.length == PinPolicy.length) _submit();
  }

  void _delete() {
    if (!_accepting || _pin.isEmpty) return;
    Haptics.tap();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final accepted = await widget.onCompleted(_pin);
    if (!mounted) return;
    if (!accepted) {
      Haptics.error();
      if (!context.reduceMotion) await _shake.forward(from: 0);
      if (!mounted) return;
      _pin = '';
    }
    setState(() => _busy = false);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final char = event.character;
    if (char != null && RegExp(r'^\d$').hasMatch(char)) {
      _add(char);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _delete();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final error = context.resolve(KoloColors.negative);

    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _shake,
            builder: (context, child) {
              final t = _shake.value;
              final dx = math.sin(t * math.pi * 6) * 12 * (1 - t);
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: _Dots(filled: _pin.length, busy: _busy),
          ),
          const SizedBox(height: KoloSpace.m),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Semantics(
              liveRegion: true,
              child: Text(
                widget.message ?? '',
                textAlign: TextAlign.center,
                style: KoloType.footnote.copyWith(
                  color: widget.messageIsError ? error : secondary,
                  fontWeight: widget.messageIsError ? FontWeight.w600 : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: KoloSpace.s),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.35,
            child: _Keypad(
              enabled: _accepting,
              canDelete: _pin.isNotEmpty,
              onDigit: _add,
              onDelete: _delete,
              biometricKind: widget.onBiometric == null
                  ? BiometricKind.none
                  : widget.biometricKind,
              onBiometric: widget.onBiometric,
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.filled, required this.busy});
  final int filled;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final color = context.resolve(KoloColors.label);
    return Semantics(
      label: busy
          ? 'Checking PIN'
          : 'PIN, $filled of ${PinPolicy.length} digits entered',
      liveRegion: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < PinPolicy.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              margin: const EdgeInsets.symmetric(horizontal: 9),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? color : null,
                border: Border.all(color: color, width: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.enabled,
    required this.canDelete,
    required this.onDigit,
    required this.onDelete,
    required this.biometricKind,
    required this.onBiometric,
  });

  final bool enabled;
  final bool canDelete;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final BiometricKind biometricKind;
  final VoidCallback? onBiometric;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 22.0;
        final size = math.min(78.0, (math.min(c.maxWidth, 340) - gap * 2) / 3);
        Widget row(List<Widget> keys) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, k) in keys.indexed) ...[
                if (i > 0) const SizedBox(width: gap),
                SizedBox(width: size, height: size, child: k),
              ],
            ],
          ),
        );
        Widget digit(String d) => _Key(
          label: d,
          semanticLabel: d,
          enabled: enabled,
          onTap: () => onDigit(d),
          child: Text(
            d,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w400,
              fontFeatures: KoloType.tabular,
            ),
          ),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            row([digit('1'), digit('2'), digit('3')]),
            row([digit('4'), digit('5'), digit('6')]),
            row([digit('7'), digit('8'), digit('9')]),
            row([
              biometricKind == BiometricKind.none
                  ? const SizedBox.shrink()
                  : _Key(
                      semanticLabel: 'Unlock with ${biometricKind.label}',
                      enabled: true,
                      plain: true,
                      onTap: onBiometric!,
                      child: BiometricGlyph(kind: biometricKind, size: 34),
                    ),
              digit('0'),
              _Key(
                semanticLabel: 'Delete',
                enabled: enabled && canDelete,
                plain: true,
                onTap: onDelete,
                child: const Icon(CupertinoIcons.delete_left, size: 28),
              ),
            ]),
          ],
        );
      },
    );
  }
}

class _Key extends StatefulWidget {
  const _Key({
    required this.semanticLabel,
    required this.enabled,
    required this.onTap,
    required this.child,
    this.label,
    this.plain = false,
  });

  final String? label;
  final String semanticLabel;
  final bool enabled;
  final VoidCallback onTap;
  final Widget child;

  /// No circular fill (delete and biometric keys).
  final bool plain;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final fill = context.resolve(KoloColors.surface);
    final pressed = context.resolve(KoloColors.track);
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: widget.enabled ? 1 : 0.35,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.plain ? null : (_down ? pressed : fill),
              boxShadow: widget.plain || _down
                  ? null
                  : KoloShadows.raised(context),
            ),
            alignment: Alignment.center,
            child: DefaultTextStyle.merge(
              style: TextStyle(color: context.resolve(KoloColors.label)),
              child: IconTheme.merge(
                data: IconThemeData(color: context.resolve(KoloColors.label)),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The face or fingerprint glyph for the device's biometric.
class BiometricGlyph extends StatelessWidget {
  const BiometricGlyph({
    super.key,
    required this.kind,
    this.size = 28,
    this.color,
  });
  final BiometricKind kind;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c =
        color ??
        IconTheme.of(context).color ??
        context.resolve(KoloColors.label);
    if (kind.isFace) {
      return CustomPaint(size: Size.square(size), painter: _FaceScanPainter(c));
    }
    return Icon(Icons.fingerprint, size: size, color: c);
  }
}

class _FaceScanPainter extends CustomPainter {
  _FaceScanPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round;
    final c = s * 0.28, r = s * 0.12;
    // Corner brackets.
    for (final (x, y, dx, dy) in [
      (0.0, 0.0, 1.0, 1.0),
      (s, 0.0, -1.0, 1.0),
      (0.0, s, 1.0, -1.0),
      (s, s, -1.0, -1.0),
    ]) {
      final path = Path()
        ..moveTo(x, y + dy * c)
        ..lineTo(x, y + dy * r)
        ..quadraticBezierTo(x, y, x + dx * r, y)
        ..lineTo(x + dx * c, y);
      canvas.drawPath(path, p);
    }
    // Eyes, nose, smile.
    canvas.drawLine(Offset(s * 0.36, s * 0.36), Offset(s * 0.36, s * 0.44), p);
    canvas.drawLine(Offset(s * 0.64, s * 0.36), Offset(s * 0.64, s * 0.44), p);
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.5, s * 0.38)
        ..lineTo(s * 0.5, s * 0.55)
        ..lineTo(s * 0.45, s * 0.55),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.35, s * 0.66)
        ..quadraticBezierTo(s * 0.5, s * 0.76, s * 0.65, s * 0.66),
      p,
    );
  }

  @override
  bool shouldRepaint(_FaceScanPainter old) => old.color != color;
}
