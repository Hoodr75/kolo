import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/budgets/domain/period_summary.dart';
import 'package:kolo/features/budgets/presentation/widgets/category_badge.dart';
import 'package:kolo/features/budgets/presentation/widgets/status_label.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/row_group.dart';

class CategoryProgressRow extends ConsumerWidget {
  const CategoryProgressRow({super.key, required this.progress, this.onTap});
  final CategoryProgress progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = progress;
    final hidden = ref.watch(preferencesProvider.select((p) => p.hideAmounts));
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final over = p.left < 0;
    final status = p.status;
    final amountWord = over ? 'over' : 'left';
    final spoken = hidden
        ? 'amounts hidden'
        : '${Money.spoken(p.left.abs())} $amountWord of ${Money.spoken(p.budget)}';

    return TapRow(
      onTap: onTap,
      semanticLabel: '${p.category.name}, ${status.label}, $spoken',
      child: Row(
        children: [
          CategoryBadge(p.category, size: 40),
          const SizedBox(width: KoloSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.category.name, style: KoloType.headline),
                const SizedBox(height: 6),
                PaceBar(
                  value: p.ratio,
                  color: StatusLabel.colorFor(status) == KoloColors.secondaryLabel
                      ? p.category.color
                      : StatusLabel.colorFor(status),
                  marker: p.category.isBill ? null : p.elapsed,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: KoloSpace.m,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusLabel(status),
                    Text.rich(
                      TextSpan(
                        style: KoloType.footnote.copyWith(color: secondary),
                        children: [
                          TextSpan(
                            text: amountLabel(ref, p.left.abs()),
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: context.resolve(KoloColors.label)),
                          ),
                          TextSpan(text: ' $amountWord of '),
                          TextSpan(text: amountLabel(ref, p.budget)),
                        ],
                      ),
                      style: const TextStyle(fontFeatures: KoloType.tabular),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onTap != null) const RowChevron(),
        ],
      ),
    );
  }
}
