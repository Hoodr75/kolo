import 'package:flutter/cupertino.dart';

/// Kolo design tokens.
///
/// Surfaces and text use the iOS semantic colours so the app follows the
/// system appearance (light, dark, increased contrast) with no in-app switch.
/// Custom colours define all four variants. Contrast was measured against
/// white / #F2F2F7 (light) and #1C1C1E / #000000 (dark); WCAG ratios are in
/// the comments.
abstract final class KoloColors {
  // Surfaces --------------------------------------------------------------
  static const background = CupertinoColors.systemGroupedBackground;
  static const surface = CupertinoColors.secondarySystemGroupedBackground;
  static const label = CupertinoColors.label;
  static const separator = CupertinoColors.separator;
  static const track = CupertinoColors.tertiarySystemFill;
  static const keyFill = CupertinoColors.secondarySystemFill;

  /// Secondary text. The system secondaryLabel (~3.4:1 on white) misses WCAG
  /// AA for small text, so a darker variant is used.
  /// 5.23:1 on white, 4.69:1 on #F2F2F7, 6.61:1 on #1C1C1E.
  static const secondaryLabel = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFF6C6C70),
    darkColor: Color(0xFFA1A1A6),
    highContrastColor: Color(0xFF48484C),
    darkHighContrastColor: Color(0xFFC7C7CC),
  );

  // Brand -----------------------------------------------------------------
  /// Kolo clay: the colour of the fired-clay money box the app is named after.
  /// Reserved for primary actions and savings. 6.09:1 with white text; dark
  /// variant 7.48:1 on #1C1C1E.
  static const clay = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFFA2462A),
    darkColor: Color(0xFFF2946E),
    highContrastColor: Color(0xFF8A3820),
    darkHighContrastColor: Color(0xFFFFB091),
  );

  /// Text and glyphs on a clay fill. 6.09:1 (light), 9.24:1 (dark).
  static const onClay = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF000000),
  );

  static const clayWash = CupertinoDynamicColor.withBrightness(
    color: Color(0x1FA2462A),
    darkColor: Color(0x2EF2946E),
  );

  // Signals: always paired with an icon or a word, never colour alone -----
  /// 5.36:1 on white, 8.61:1 on #1C1C1E.
  static const positive = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFF1E7A43),
    darkColor: Color(0xFF4CD07D),
    highContrastColor: Color(0xFF145F33),
    darkHighContrastColor: Color(0xFF7EE2A2),
  );

  /// 5.78:1 on white, 9.54:1 on #1C1C1E.
  static const caution = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFF8F5A00),
    darkColor: Color(0xFFFFB340),
    highContrastColor: Color(0xFF6E4500),
    darkHighContrastColor: Color(0xFFFFCB7A),
  );

  /// 5.70:1 on white, 6.09:1 on #1C1C1E.
  static const negative = CupertinoDynamicColor.withBrightnessAndContrast(
    color: Color(0xFFC4291C),
    darkColor: Color(0xFFFF6B5E),
    highContrastColor: Color(0xFF9E1F14),
    darkHighContrastColor: Color(0xFFFF9A90),
  );
}

/// Category hues, loosely following the Apple Card spending-summary mapping
/// (food orange, shopping yellow, transport blue, entertainment pink,
/// services purple). Each has at least 3:1 graphical contrast on both
/// appearances and always appears beside the category's icon and name.
abstract final class CategoryHues {
  static const orange = CupertinoDynamicColor.withBrightness(
      color: Color(0xFFC75A00), darkColor: Color(0xFFFF9F0A));
  static const amber = CupertinoDynamicColor.withBrightness(
      color: Color(0xFF9A7200), darkColor: Color(0xFFFFD60A));
  static const blue = CupertinoDynamicColor.withBrightness(
      color: Color(0xFF1F63C9), darkColor: Color(0xFF409CFF));
  static const purple = CupertinoDynamicColor.withBrightness(
      color: Color(0xFF7B4BD1), darkColor: Color(0xFFBF8CFF));
  static const indigo = CupertinoDynamicColor.withBrightness(
      color: Color(0xFF4B4FC9), darkColor: Color(0xFF7D7AFF));
  static const pink = CupertinoDynamicColor.withBrightness(
      color: Color(0xFFC2306F), darkColor: Color(0xFFFF5E9C));
  static const teal = CupertinoDynamicColor.withBrightness(
      color: Color(0xFF0B7F86), darkColor: Color(0xFF40C8E0));
  static const brown = CupertinoDynamicColor.withBrightness(
      color: Color(0xFF8A5A35), darkColor: Color(0xFFC99A6E));
  static const slate = CupertinoDynamicColor.withBrightness(
      color: Color(0xFF5A6B7D), darkColor: Color(0xFF98A9BB));
}

/// iOS text styles (points). Colour is inherited from the CupertinoTheme so it
/// resolves for the current appearance; sizes scale with the system text size.
abstract final class KoloType {
  static const tabular = [FontFeature.tabularFigures()];

  static const largeTitle =
      TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: 0.37);
  static const title1 =
      TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: 0.36);
  static const title2 =
      TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 0.35);
  static const title3 =
      TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: 0.38);
  static const headline =
      TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.41);
  static const body = TextStyle(fontSize: 17, letterSpacing: -0.41);
  static const callout = TextStyle(fontSize: 16, letterSpacing: -0.32);
  static const subheadline = TextStyle(fontSize: 15, letterSpacing: -0.24);
  static const footnote = TextStyle(fontSize: 13, letterSpacing: -0.08);
  static const caption = TextStyle(fontSize: 12, letterSpacing: 0);

  /// The one display moment: the safe-to-spend figure.
  static const hero = TextStyle(
    fontSize: 44,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.9,
    height: 1.1,
    fontFeatures: tabular,
  );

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

  /// Content never grows wider than this on tablets and the web.
  static const maxContentWidth = 680.0;

  static const cardRadius = BorderRadius.all(Radius.circular(18));
  static const rowRadius = BorderRadius.all(Radius.circular(12));
}

CupertinoThemeData koloTheme() => const CupertinoThemeData(
      primaryColor: KoloColors.clay,
      primaryContrastingColor: KoloColors.onClay,
      scaffoldBackgroundColor: KoloColors.background,
      applyThemeToAll: true,
    );

extension KoloContext on BuildContext {
  /// Resolves a [CupertinoDynamicColor] for the current appearance.
  Color resolve(Color color) => CupertinoDynamicColor.resolve(color, this);

  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  /// True when the person uses one of the larger accessibility text sizes.
  /// Layouts switch from inline rows to stacked rows at this point.
  bool get isAccessibilityText =>
      MediaQuery.textScalerOf(this).scale(17) >= 17 * 1.6;

  /// Horizontal page inset that centres content on wide screens.
  double get pageInset {
    final width = MediaQuery.sizeOf(this).width;
    final centred = (width - KoloSpace.maxContentWidth) / 2;
    return centred > KoloSpace.l ? centred : KoloSpace.l;
  }
}
