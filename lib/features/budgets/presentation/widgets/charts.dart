import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/features/budgets/domain/period_summary.dart';
import 'package:kolo/shared/design_system/theme.dart';

/// Spending pace: a solid line for actual everyday spending against a dashed
/// line for an even spend of the budget. Bills are excluded so a bill early in
/// the period doesn't look like overspending. The two series differ by line
/// style as well as colour, and the whole chart has a spoken summary.
class PaceChart extends StatelessWidget {
  const PaceChart({
    super.key,
    required this.summary,
    this.height = 120,
    this.hidden = false,
    this.onHero = false,
  });

  final PeriodSummary summary;
  final double height;

  /// When amounts are hidden the shape stays and the axis label goes.
  final bool hidden;

  /// Drawn on the dark clay hero card.
  final bool onHero;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final soft = onHero
        ? KoloColors.onHeroSoft
        : context.resolve(KoloColors.secondaryLabel);
    final ink = onHero ? KoloColors.onHero : context.resolve(KoloColors.label);
    final label = hidden
        ? 'Spending pace chart. Amounts hidden.'
        : 'Spending pace chart for ${s.period.label}. '
              'Spent ${Money.spoken(s.everydaySpent)} on everyday categories by day '
              '${s.period.dayIndex(s.asOf) + 1} of ${s.period.lengthInDays}. '
              'An even pace would be ${Money.spoken(s.idealToDate)}. '
              'Everyday budget ${Money.spoken(s.everydayBudget)}. ${s.paceSentence()}';

    Widget chart(double reveal) => CustomPaint(
      painter: _PacePainter(
        cumulative: s.cumulativeEveryday,
        days: s.period.lengthInDays,
        budget: s.everydayBudget,
        reveal: reveal,
        actual: ink,
        ideal: soft.withValues(alpha: onHero ? 0.7 : 1),
        grid: onHero
            ? const Color(0x2EFFFFFF)
            : context.resolve(KoloColors.separator),
        halo: onHero
            ? KoloColors.heroBottom
            : context.resolve(KoloColors.surface),
        budgetLabel: hidden ? null : Money.short(s.everydayBudget),
        labelStyle: KoloType.caption.copyWith(color: soft),
        textScaler: MediaQuery.textScalerOf(context),
      ),
    );

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: height,
            child: context.reduceMotion
                ? chart(1)
                : TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 900),
                    curve: KoloMotion.easeOut,
                    builder: (context, v, _) => chart(v),
                  ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Flexible(
                child: Text(
                  Dates.short(s.period.start),
                  style: KoloType.caption.copyWith(color: soft),
                ),
              ),
              const SizedBox(width: KoloSpace.m),
              Expanded(
                flex: 2,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: KoloSpace.m,
                  children: [
                    _LegendItem(
                      dashed: false,
                      text: 'Spent',
                      color: ink,
                      textColor: soft,
                    ),
                    _LegendItem(
                      dashed: true,
                      text: 'Pace',
                      color: soft,
                      textColor: soft,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: KoloSpace.m),
              Flexible(
                child: Text(
                  Dates.short(s.period.lastDay),
                  textAlign: TextAlign.end,
                  style: KoloType.caption.copyWith(color: soft),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.dashed,
    required this.text,
    required this.color,
    required this.textColor,
  });
  final bool dashed;
  final String text;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CustomPaint(
        size: const Size(14, 10),
        painter: _LegendLine(color: color, dashed: dashed),
      ),
      const SizedBox(width: 5),
      Flexible(
        child: Text(text, style: KoloType.caption.copyWith(color: textColor)),
      ),
    ],
  );
}

class _LegendLine extends CustomPainter {
  _LegendLine({required this.color, required this.dashed});
  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = dashed ? 1.5 : 2.5
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      return;
    }
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 3, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_LegendLine old) =>
      old.color != color || old.dashed != dashed;
}

class _PacePainter extends CustomPainter {
  _PacePainter({
    required this.cumulative,
    required this.days,
    required this.budget,
    required this.reveal,
    required this.actual,
    required this.ideal,
    required this.grid,
    required this.halo,
    required this.budgetLabel,
    required this.labelStyle,
    required this.textScaler,
  });

  final List<int> cumulative;
  final int days;
  final int budget;

  /// 0-1: how much of the spending line is drawn (draw-in animation).
  final double reveal;
  final Color actual, ideal, grid, halo;
  final String? budgetLabel;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (days < 2) return;
    final maxActual = cumulative.isEmpty ? 0 : cumulative.last;
    final top = math.max(budget, maxActual) * 1.08;
    if (top <= 0) return;

    const pad = 6.0;
    final h = size.height - pad * 2;
    double x(int day) => size.width * day / (days - 1);
    double y(num v) => pad + h - h * (v / top);

    // Budget line.
    final budgetY = y(budget);
    canvas.drawLine(
      Offset(0, budgetY),
      Offset(size.width, budgetY),
      Paint()
        ..color = grid
        ..strokeWidth = 1,
    );
    if (budgetLabel != null) {
      final tp = TextPainter(
        text: TextSpan(text: budgetLabel, style: labelStyle),
        textDirection: TextDirection.ltr,
        textScaler: textScaler.clamp(maxScaleFactor: 1.4),
      )..layout();
      final labelY = budgetY - tp.height - 2;
      tp.paint(canvas, Offset(0, labelY < 0 ? budgetY + 2 : labelY));
    }
    // Baseline.
    canvas.drawLine(
      Offset(0, y(0)),
      Offset(size.width, y(0)),
      Paint()
        ..color = grid
        ..strokeWidth = 1,
    );

    // Even-pace line, dashed.
    final idealPaint = Paint()
      ..color = ideal
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final start = Offset(0, y(0));
    final end = Offset(size.width, y(budget));
    final length = (end - start).distance;
    final dir = (end - start) / length;
    for (double d = 0; d < length; d += 7) {
      canvas.drawLine(
        start + dir * d,
        start + dir * math.min(d + 3.5, length),
        idealPaint,
      );
    }

    if (cumulative.isEmpty || reveal <= 0) return;

    // Actual spending, solid, with a soft area beneath. Drawn up to
    // [reveal] of its length, interpolating the last segment.
    final shown = (cumulative.length - 1) * reveal;
    final whole = shown.floor();
    final line = Path()..moveTo(x(0), y(cumulative[0]));
    for (var i = 1; i <= whole; i++) {
      line.lineTo(x(i), y(cumulative[i]));
    }
    var tipX = x(whole), tipY = y(cumulative[whole]);
    if (whole < cumulative.length - 1) {
      final f = shown - whole;
      tipX = x(whole) + (x(whole + 1) - x(whole)) * f;
      tipY =
          y(cumulative[whole]) +
          (y(cumulative[whole + 1]) - y(cumulative[whole])) * f;
      line.lineTo(tipX, tipY);
    }
    final area = Path.from(line)
      ..lineTo(tipX, y(0))
      ..lineTo(x(0), y(0))
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, y(top)), Offset(0, y(0)), [
          actual.withValues(alpha: 0.14),
          actual.withValues(alpha: 0.0),
        ]),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = actual
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // Today.
    if (reveal < 1) return;
    final today = Offset(tipX, tipY);
    canvas.drawCircle(today, 6, Paint()..color = halo);
    canvas.drawCircle(today, 4.5, Paint()..color = actual);
  }

  @override
  bool shouldRepaint(_PacePainter old) =>
      old.cumulative != cumulative ||
      old.budget != budget ||
      old.actual != actual ||
      old.budgetLabel != budgetLabel ||
      old.reveal != reveal;
}

/// Share of spending by category as one segmented bar, in the spirit of the
/// Apple Card spending summary. Segments are separated by gaps, and each
/// category's name and amount appear in the list below it, so colour isn't
/// the only cue.
class CategoryStackBar extends StatelessWidget {
  const CategoryStackBar({super.key, required this.items, this.height = 12});

  final List<CategoryProgress> items;
  final double height;

  @override
  Widget build(BuildContext context) {
    final spending = items.where((i) => i.spent > 0).toList()
      ..sort((a, b) => b.spent.compareTo(a.spent));
    final total = spending.fold(0, (s, i) => s + i.spent);
    final track = context.resolve(KoloColors.track);
    if (total == 0) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: track,
          borderRadius: BorderRadius.circular(height),
        ),
      );
    }
    final top = spending
        .take(3)
        .map(
          (i) =>
              '${i.category.name} ${(i.spent / total * 100).round()} percent',
        );
    return Semantics(
      label: 'Spending by category. ${top.join(', ')}.',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, i) in spending.indexed) ...[
                if (index > 0) const SizedBox(width: 2),
                Expanded(
                  flex: math.max(1, (i.spent / total * 1000).round()),
                  child: ColoredBox(color: context.resolve(i.category.color)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Daily totals for one category over a period.
class DailyBars extends StatelessWidget {
  const DailyBars({
    super.key,
    required this.values,
    required this.color,
    required this.todayIndex,
    required this.semanticLabel,
    this.height = 120,
  });

  final List<int> values;
  final Color color;
  final int todayIndex;
  final String semanticLabel;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    excludeSemantics: true,
    child: SizedBox(
      height: height,
      child: CustomPaint(
        size: Size.infinite,
        painter: _BarsPainter(
          values: values,
          color: context.resolve(color),
          future: context.resolve(KoloColors.track),
          grid: context.resolve(KoloColors.separator),
          todayIndex: todayIndex,
        ),
      ),
    ),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.values,
    required this.color,
    required this.future,
    required this.grid,
    required this.todayIndex,
  });

  final List<int> values;
  final Color color, future, grid;
  final int todayIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxValue = values.reduce(math.max);
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()..color = grid,
    );
    final slot = size.width / values.length;
    final barWidth = math.max(2.0, slot * 0.62);
    for (var i = 0; i < values.length; i++) {
      final left = i * slot + (slot - barWidth) / 2;
      if (i > todayIndex) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, size.height - 3, barWidth, 3),
            const Radius.circular(1.5),
          ),
          Paint()..color = future,
        );
        continue;
      }
      if (values[i] == 0 || maxValue == 0) continue;
      final h = math.max(3.0, (size.height - 4) * values[i] / maxValue);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(left, size.height - h, barWidth, h),
          topLeft: Radius.circular(barWidth / 3),
          topRight: Radius.circular(barWidth / 3),
        ),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.values != values ||
      old.color != color ||
      old.todayIndex != todayIndex;
}
