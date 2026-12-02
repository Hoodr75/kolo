import 'package:flutter/cupertino.dart';
import 'package:kolo/features/budgets/domain/period_summary.dart';
import 'package:kolo/shared/design_system/theme.dart';

/// Icon plus word, so status never relies on colour.
class StatusLabel extends StatelessWidget {
  const StatusLabel(this.status, {super.key, this.style = KoloType.footnote});
  final PaceStatus status;
  final TextStyle style;

  static Color colorFor(PaceStatus s) => switch (s) {
        PaceStatus.onTrack || PaceStatus.paid => KoloColors.positive,
        PaceStatus.atRisk => KoloColors.caution,
        PaceStatus.over => KoloColors.negative,
        PaceStatus.upcoming => KoloColors.secondaryLabel,
      };

  static IconData iconFor(PaceStatus s) => switch (s) {
        PaceStatus.onTrack || PaceStatus.paid =>
          CupertinoIcons.checkmark_circle_fill,
        PaceStatus.atRisk => CupertinoIcons.exclamationmark_circle_fill,
        PaceStatus.over => CupertinoIcons.exclamationmark_triangle_fill,
        PaceStatus.upcoming => CupertinoIcons.calendar,
      };

  @override
  Widget build(BuildContext context) {
    final color = context.resolve(colorFor(status));
    final size = MediaQuery.textScalerOf(context).scale(style.fontSize ?? 13);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(iconFor(status), size: size, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            status.label,
            style: style.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
