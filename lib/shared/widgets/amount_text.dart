import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';

/// The display string for an amount inside a sentence (for `Text.rich`, so
/// long lines wrap instead of overflowing). Respects "Hide amounts".
String amountLabel(WidgetRef ref, int kobo, {bool signed = false}) {
  final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
  if (hidden) return Money.masked;
  return signed ? Money.signed(kobo) : Money.format(kobo);
}

/// An amount that respects "Hide amounts". When hidden, sighted people see
/// dots and VoiceOver and TalkBack say "amount hidden", so a screen reader in
/// a public place never reads out a balance either.
class AmountText extends ConsumerWidget {
  const AmountText(
    this.kobo, {
    super.key,
    this.style = KoloType.amount,
    this.signed = false,
    this.color,
    this.semanticPrefix = '',
    this.textAlign,
  });

  final int kobo;
  final TextStyle style;

  /// Shows "+" or "−".
  final bool signed;
  final Color? color;

  /// Context for screen readers, for example "Spent " or "Received ".
  final String semanticPrefix;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    final text = hidden
        ? Money.masked
        : (signed ? Money.signed(kobo) : Money.format(kobo));
    return Semantics(
      label: hidden
          ? '${semanticPrefix}amount hidden'
          : '$semanticPrefix${Money.spoken(kobo)}',
      excludeSemantics: true,
      child: Text(
        text,
        style: style.copyWith(
          color: color == null ? null : context.resolve(color!),
          fontFeatures: KoloType.tabular,
        ),
        textAlign: textAlign,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.fade,
      ),
    );
  }
}
