import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/motion.dart';

/// The display string for an amount inside a sentence (for `Text.rich`).
/// Respects "Hide amounts". [short] gives "₦18.5k".
String amountLabel(
  WidgetRef ref,
  int kobo, {
  bool signed = false,
  bool short = false,
}) {
  final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
  if (hidden) return short ? '₦•••' : Money.masked;
  final text = short ? Money.short(kobo.abs()) : Money.format(kobo.abs());
  if (!signed || kobo == 0) return kobo < 0 && !signed ? '−$text' : text;
  return '${kobo > 0 ? '+' : '−'}$text';
}

/// An amount that respects "Hide amounts". When hidden, sighted people see
/// dots and screen readers say "amount hidden", so a balance is never read
/// out in public either.
class AmountText extends ConsumerWidget {
  const AmountText(
    this.kobo, {
    super.key,
    this.style = KoloType.amount,
    this.signed = false,
    this.short = false,
    this.color,
    this.semanticPrefix = '',
    this.textAlign,
  });

  final int kobo;
  final TextStyle style;
  final bool signed;
  final bool short;
  final Color? color;
  final String semanticPrefix;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    return Semantics(
      label: hidden
          ? '${semanticPrefix}amount hidden'
          : '$semanticPrefix${Money.spoken(kobo)}',
      excludeSemantics: true,
      child: Text(
        amountLabel(ref, kobo, signed: signed, short: short),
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

/// A headline amount: the ₦ set smaller and raised beside a large number
/// that counts up when it first appears.
class MoneyDisplay extends ConsumerWidget {
  const MoneyDisplay(
    this.kobo, {
    super.key,
    required this.style,
    this.color,
    this.semanticPrefix = '',
    this.animate = true,
  });

  final int kobo;
  final TextStyle style;
  final Color? color;
  final String semanticPrefix;
  final bool animate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    final ink = color ?? style.color ?? context.resolve(KoloColors.label);
    final size = style.fontSize ?? 34;
    final big = style.copyWith(color: ink, fontFeatures: KoloType.tabular);
    final sign = TextStyle(
      fontSize: size * 0.5,
      fontWeight: FontWeight.w600,
      color: ink.withValues(alpha: 0.75),
    );

    Widget number(int value) => Text.rich(
      TextSpan(
        children: [
          if (kobo < 0) TextSpan(text: '−', style: big),
          // The sign sits on the baseline, then lifts to the cap height,
          // the way it's set in print.
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Transform.translate(
              offset: Offset(0, -size * 0.36),
              child: Padding(
                padding: EdgeInsets.only(right: size * 0.05),
                child: Text('₦', style: sign),
              ),
            ),
          ),
          TextSpan(text: hidden ? '••••••' : Money.digits(value), style: big),
        ],
      ),
      maxLines: 1,
    );

    return Semantics(
      label: hidden
          ? '${semanticPrefix}amount hidden'
          : '$semanticPrefix${Money.spoken(kobo)}',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: animate && !hidden
            ? CountUp(value: kobo.abs(), builder: (context, v) => number(v))
            : number(kobo.abs()),
      ),
    );
  }
}
