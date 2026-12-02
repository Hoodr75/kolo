import 'package:flutter/cupertino.dart';

/// Kolo design tokens.
///
/// Warm, quiet surfaces so the 3D art and the numbers carry the screen. Every
/// custom colour has light, dark and increased-contrast variants. Contrast
/// ratios (WCAG) are measured against the canvas and surface.
abstract final class KoloColors {
  // Surfaces ------------------------------------------------------------
  /// Page background: a warm off-white, never pure white. Dark mode is a
  /// warm near-black, never pure black.
  static const background = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFF4F2EF),
    darkColor: Color(0xFF110F0E),
  );

  /// Raised content: cards, sheets, grouped rows.
  static const surface = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF1C1917),
  );

  /// Inset areas: progress tracks, keypad keys, chips.
  static const track = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFEAE5DF),
    darkColor: Color(0xFF2B2623),
  );
  static const keyFill = track;

  static const separator = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE6E0D9),
    darkColor: Color(0xFF2E2925),
  );

  // Text ----------------------------------------------------------------
  /// 15.9:1 on the canvas; dark 16.9:1.
  static const label = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFF1C1714),
    darkColor: Color(0xFFF5F0EB),
    highContrastColor: Color(0xFF000000),
    darkHighContrastColor: Color(0xFFFFFFFF),
  );

  /// 5.3:1 on the canvas, 6.0:1 on white; dark 7.1:1 and 6.6:1.
  static const secondaryLabel = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFF6B625B),
    darkColor: Color(0xFFA69C94),
    highContrastColor: Color(0xFF453E38),
    darkHighContrastColor: Color(0xFFCFC6BE),
  );

  // Brand ---------------------------------------------------------------
  /// Kolo clay. Primary actions and savings. 5.5:1 on the canvas,
  /// 6.1:1 under white text; dark 8.4:1.
  static const clay = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFFA2462A),
    darkColor: Color(0xFFF2946E),
    highContrastColor: Color(0xFF8A3820),
    darkHighContrastColor: Color(0xFFFFB091),
  );

  static const onClay = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF1C1714),
  );

  static const clayWash = CupertinoDynamicColor.withBrightness(
    color: Color(0x1FA2462A),
    darkColor: Color(0x2EF2946E),
  );

  /// The hero card: fired clay, darkest at the bottom. White text is
  /// 14.9:1 at the top and 10.0:1 at the bottom.
  static const heroTop = Color(0xFF3A2117);
  static const heroBottom = Color(0xFF6B321C);
  static const onHero = Color(0xFFFFFFFF);

  /// Secondary text on the hero: 9.4:1 to 6.3:1.
  static const onHeroSoft = Color(0xFFE8C7B5);

  // Signals: always paired with an icon or a word ------------------------
  static const positive = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFF1E7A43),
    darkColor: Color(0xFF4CD07D),
    highContrastColor: Color(0xFF145F33),
    darkHighContrastColor: Color(0xFF7EE2A2),
  );

  static const caution = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFF8F5A00),
    darkColor: Color(0xFFFFB340),
    highContrastColor: Color(0xFF6E4500),
    darkHighContrastColor: Color(0xFFFFCB7A),
  );

  static const negative = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFFC4291C),
    darkColor: Color(0xFFFF6B5E),
    highContrastColor: Color(0xFF9E1F14),
    darkHighContrastColor: Color(0xFFFF9A90),
  );
}

/// Category hues for bars and the spending split. Each sits beside its 3D
/// icon and name, so colour is never the only cue.
abstract final class CategoryHues {
  static const orange = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE07B2A),
    darkColor: Color(0xFFFF9F4A),
  );
  static const amber = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFD9A11E),
    darkColor: Color(0xFFFFD25A),
  );
  static const blue = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF3D7EEA),
    darkColor: Color(0xFF6FA6FF),
  );
  static const purple = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF8B4DF0),
    darkColor: Color(0xFFB98CFF),
  );
  static const indigo = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF5E54E0),
    darkColor: Color(0xFF8F88FF),
  );
  static const pink = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE0457F),
    darkColor: Color(0xFFFF6FA5),
  );
  static const teal = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF169C94),
    darkColor: Color(0xFF4AD3CA),
  );
  static const brown = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFD0563A),
    darkColor: Color(0xFFFF8A6A),
  );
  static const slate = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE25C5C),
    darkColor: Color(0xFFFF8A8A),
  );
}

/// Two-layer, brand-tinted shadows: a tight contact shadow plus a soft
/// ambient one. Used sparingly: the hero card and actionable cards only.
abstract final class KoloShadows {
  static List<BoxShadow> raised(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    if (dark) return const [];
    return const [
      BoxShadow(color: Color(0x0F3A2117), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(
        color: Color(0x143A2117),
        blurRadius: 28,
        offset: Offset(0, 12),
      ),
    ];
  }

  static const hero = [
    BoxShadow(color: Color(0x1F3A2117), blurRadius: 3, offset: Offset(0, 2)),
    BoxShadow(color: Color(0x383A2117), blurRadius: 36, offset: Offset(0, 18)),
  ];
}

/// Typography. Display text (titles, the big numbers) uses Bricolage
/// Grotesque with its optical-size axis set to the point size. Body and
/// controls stay on the system face, which is the most legible at small
/// sizes and matches the platform's own controls.
abstract final class KoloType {
  static const tabular = [FontFeature.tabularFigures()];
  static const display = 'Bricolage';

  static TextStyle _display(
    double size,
    double weight, {
    double tracking = -0.02,
  }) => TextStyle(
    fontFamily: display,
    fontSize: size,
    fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
    fontVariations: [
      FontVariation('wght', weight),
      FontVariation('opsz', size.clamp(12, 96)),
    ],
    letterSpacing: size * tracking,
    height: 1.08,
  );

  static final largeTitle = _display(34, 700);
  static final title1 = _display(28, 700);
  static final title2 = _display(22, 650);
  static final title3 = _display(20, 650, tracking: -0.01);

  /// The one big number per screen.
  static final hero = _display(46, 700, tracking: -0.03);

  static const headline = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.41,
  );
  static const body = TextStyle(fontSize: 17, letterSpacing: -0.41);
  static const callout = TextStyle(fontSize: 16, letterSpacing: -0.32);
  static const subheadline = TextStyle(fontSize: 15, letterSpacing: -0.24);
  static const footnote = TextStyle(fontSize: 13, letterSpacing: -0.08);
  static const caption = TextStyle(fontSize: 12, letterSpacing: 0);

  static const amount = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.41,
    fontFeatures: tabular,
  );
}

abstract final class KoloSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 20.0;
  static const xxl = 28.0;

  /// Space between sections: generous, so groups read without boxes.
  static const section = 36.0;

  static const maxContentWidth = 640.0;

  static const cardRadius = BorderRadius.all(Radius.circular(24));
  static const rowRadius = BorderRadius.all(Radius.circular(16));
}

/// Motion values from crafted fintech apps: ease-out for anything entering,
/// short durations for things people do often.
abstract final class KoloMotion {
  /// Strong ease-out, cubic-bezier(0.23, 1, 0.32, 1).
  static const easeOut = Cubic(0.23, 1, 0.32, 1);
  static const press = Duration(milliseconds: 160);
  static const enter = Duration(milliseconds: 520);
  static const stagger = Duration(milliseconds: 60);
  static const maxStaggered = 8;
  static const countUp = Duration(milliseconds: 650);
  static const pressScale = 0.97;
}

CupertinoThemeData koloTheme() => CupertinoThemeData(
  primaryColor: KoloColors.clay,
  primaryContrastingColor: KoloColors.onClay,
  scaffoldBackgroundColor: KoloColors.background,
  barBackgroundColor: const CupertinoDynamicColor.withBrightness(
    color: Color(0xE6F4F2EF),
    darkColor: Color(0xE6110F0E),
  ),
  applyThemeToAll: true,
  textTheme: CupertinoTextThemeData(
    primaryColor: KoloColors.clay,
    textStyle: const TextStyle(
      inherit: false,
      fontFamily: 'CupertinoSystemText',
      fontSize: 17,
      letterSpacing: -0.41,
      color: KoloColors.label,
      decoration: TextDecoration.none,
    ),
    navLargeTitleTextStyle: KoloType.largeTitle.copyWith(
      inherit: false,
      color: KoloColors.label,
      decoration: TextDecoration.none,
    ),
  ),
);

extension KoloContext on BuildContext {
  Color resolve(Color color) => CupertinoDynamicColor.resolve(color, this);

  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  bool get isAccessibilityText =>
      MediaQuery.textScalerOf(this).scale(17) >= 17 * 1.6;

  /// Horizontal page inset: 20pt on phones, centred column on wide screens.
  double get pageInset {
    final width = MediaQuery.sizeOf(this).width;
    final centred = (width - KoloSpace.maxContentWidth) / 2;
    return centred > KoloSpace.xl ? centred : KoloSpace.xl;
  }
}
