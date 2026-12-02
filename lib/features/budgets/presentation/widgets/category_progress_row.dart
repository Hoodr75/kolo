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

    final attention = status.needsAttention;
    final tone = context.resolve(
      attention ? StatusLabel.colorFor(status) : KoloColors.label,
    );
    final String word;
    final int figure;
    switch (status) {
      case PaceStatus.over:
        word = 'over';
        figure = -p.left;
      case PaceStatus.paid:
        word = 'paid';
        figure = p.spent;
      case PaceStatus.upcoming:
        word = 'due';
        figure = p.left;
      case PaceStatus.onTrack:
      case PaceStatus.atRisk:
        word = 'left';
        figure = p.left;
    }

    return TapRow(
      onTap: onTap,
      semanticLabel: '${p.category.name}, ${status.label}, $spoken',
      child: Row(
        children: [
          CategoryBadge(p.category, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: KoloSpace.s,
                    children: [
                      Text(
                        p.category.name,
                        style: KoloType.callout.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            if (attention)
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: Icon(
                                    StatusLabel.iconFor(status),
                                    size: 14,
                                    color: tone,
                                  ),
                                ),
                              ),
                            TextSpan(
                              text: amountLabel(ref, figure, short: true),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: tone,
                              ),
                            ),
                            TextSpan(
                              text: ' $word',
                              style: TextStyle(color: secondary),
                            ),
                          ],
                        ),
                        style: KoloType.subheadline.copyWith(
                          fontFeatures: KoloType.tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                PaceBar(
                  value: p.ratio,
                  color: attention
                      ? StatusLabel.colorFor(status)
                      : p.category.color,
                  marker: p.category.isBill ? null : p.elapsed,
                  height: 6,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
