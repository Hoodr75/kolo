import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../state/insights.dart';

/// Rounded content container on the grouped background.
class KoloCard extends StatelessWidget {
  const KoloCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(KoloSpace.l),
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: context.resolve(KoloColors.surface),
        borderRadius: KoloSpace.cardRadius,
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: _Pressable(onTap: onTap!, child: card),
    );
  }
}

/// Dims on press, like a system list row.
class _Pressable extends StatefulWidget {
  const _Pressable({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedOpacity(
          opacity: _down ? 0.6 : 1,
          duration: const Duration(milliseconds: 90),
          child: widget.child,
        ),
      );
}

/// Section title with an optional trailing link such as "See All".
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, KoloSpace.xl, 0, KoloSpace.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: KoloType.title3),
            ),
          ),
          if (actionLabel != null)
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(44, 44),
              onPressed: onAction,
              child: Text(actionLabel!, style: KoloType.body),
            ),
        ],
      ),
    );
  }
}

/// Coloured rounded square holding a category or goal glyph.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 36,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final resolved = context.resolve(color);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: resolved.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: size * 0.52, color: resolved),
      ),
    );
  }
}

class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.category, {super.key, this.size = 36});
  final BudgetCategory? category;
  final double size;

  @override
  Widget build(BuildContext context) => IconBadge(
        icon: category?.icon ?? CupertinoIcons.arrow_down_left,
        color: category?.color ?? KoloColors.positive,
        size: size,
      );
}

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

/// A slim progress bar with an optional pace marker showing where spending
/// "should" be today.
class PaceBar extends StatelessWidget {
  const PaceBar({
    super.key,
    required this.value,
    required this.color,
    this.marker,
    this.height = 8,
  });

  final double value;
  final Color color;

  /// 0-1 position of the "expected by today" tick.
  final double? marker;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fill = context.resolve(color);
    final track = context.resolve(KoloColors.track);
    final tick = context.resolve(KoloColors.label);
    return ExcludeSemantics(
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        return SizedBox(
          height: height + 6,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: height,
                decoration: BoxDecoration(
                  color: track,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
              Container(
                height: height,
                width: (w * value.clamp(0.0, 1.0)).clamp(value > 0 ? height : 0, w),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
              if (marker != null && marker! > 0 && marker! < 1)
                Positioned(
                  left: (w * marker!).clamp(1, w - 2) - 1,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 2,
                    decoration: BoxDecoration(
                      color: tick,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

/// Full-width prominent button, capsule-shaped.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton.filled(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        borderRadius: const BorderRadius.all(Radius.circular(100)),
        onPressed: busy ? null : onPressed,
        child: busy
            ? const CupertinoActivityIndicator()
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(label,
                        style: KoloType.headline, textAlign: TextAlign.center),
                  ),
                ],
              ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? KoloColors.negative : KoloColors.clay;
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton.tinted(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        borderRadius: const BorderRadius.all(Radius.circular(100)),
        color: color,
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: context.resolve(color)),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                style: KoloType.headline.copyWith(color: context.resolve(color)),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A 44 × 44 pt icon button for navigation bars, with a spoken label.
class BarIconButton extends StatelessWidget {
  const BarIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          onPressed: onPressed,
          child: Icon(icon, size: 24),
        ),
      );
}

/// Placeholder block shown while data loads.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({super.key, this.height = 16, this.width});
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: context.resolve(KoloColors.track),
          borderRadius: BorderRadius.circular(6),
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(
          children: [
            Icon(icon, size: 44, color: context.resolve(KoloColors.secondaryLabel)),
            const SizedBox(height: KoloSpace.m),
            Text(title, style: KoloType.title3, textAlign: TextAlign.center),
            const SizedBox(height: KoloSpace.xs),
            Text(
              message,
              style: KoloType.subheadline
                  .copyWith(color: context.resolve(KoloColors.secondaryLabel)),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: KoloSpace.l), action!],
          ],
        ),
      );
}

/// Short confirmation banner with an optional Undo, announced to screen
/// readers via a live region. Feedback stays in the interface rather than in
/// an alert.
void showBanner(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
}) =>
    showBannerOn(Overlay.of(context, rootOverlay: true),
        message: message, actionLabel: actionLabel, onAction: onAction);

/// Use when the calling screen is about to close: grab the root overlay
/// first, then show the banner after the pop.
void showBannerOn(
  OverlayState overlay, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  late final OverlayEntry entry;
  var removed = false;
  void remove() {
    if (removed) return;
    removed = true;
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (context) {
      final bottom = MediaQuery.paddingOf(context).bottom + 66;
      return Positioned(
        left: context.pageInset,
        right: context.pageInset,
        bottom: bottom,
        child: Semantics(
          liveRegion: true,
          container: true,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
            constraints: const BoxConstraints(minHeight: 52),
            decoration: BoxDecoration(
              color: context.resolve(CupertinoColors.label),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(color: Color(0x33000000), blurRadius: 20, offset: Offset(0, 6)),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    message,
                    style: KoloType.subheadline.copyWith(
                        color: context.resolve(CupertinoColors.systemBackground)),
                  ),
                ),
                if (actionLabel != null)
                  CupertinoButton(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onPressed: () {
                      remove();
                      onAction?.call();
                    },
                    child: Text(
                      actionLabel,
                      style: KoloType.headline.copyWith(
                          color: context.resolve(const CupertinoDynamicColor.withBrightness(
                              color: Color(0xFFF2946E), darkColor: Color(0xFFA2462A)))),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
  overlay.insert(entry);
  Future<void>.delayed(const Duration(seconds: 5), remove);
}

abstract final class Haptics {
  static void tap() => HapticFeedback.selectionClick();
  static void success() => HapticFeedback.mediumImpact();
  static void error() => HapticFeedback.heavyImpact();
}

/// A settings-style row: title on the leading side, value on the trailing
/// side. Both shrink with an ellipsis instead of overflowing, and at the
/// larger accessibility text sizes the value moves under the title.
class InfoTile extends StatefulWidget {
  const InfoTile({
    super.key,
    required this.title,
    this.info,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? info;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  State<InfoTile> createState() => _InfoTileState();
}

class _InfoTileState extends State<InfoTile> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.textScalerOf(context).scale(17) > 17 * 1.25;
    final secondary = context.resolve(KoloColors.secondaryLabel);
    final title = Text(widget.title,
        style: KoloType.body, maxLines: stacked ? 3 : 1, overflow: TextOverflow.ellipsis);
    final info = widget.info == null
        ? null
        : Text(widget.info!,
            style: KoloType.body.copyWith(color: secondary),
            maxLines: stacked ? 3 : 1,
            overflow: TextOverflow.ellipsis,
            textAlign: stacked ? TextAlign.start : TextAlign.end);

    final row = Container(
      color: _down ? context.resolve(CupertinoColors.systemGrey4) : null,
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 14, 10),
      child: Row(
        children: [
          if (widget.leading != null) ...[widget.leading!, const SizedBox(width: 14)],
          Expanded(
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, if (info != null) ...[const SizedBox(height: 2), info]],
                  )
                : LayoutBuilder(
                    // The title gets priority; the value takes up to 45% of
                    // the row and truncates first.
                    builder: (context, c) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(child: title),
                        if (info != null) ...[
                          const SizedBox(width: 12),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: c.maxWidth * 0.45),
                            child: info,
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
          if (widget.trailing != null) ...[const SizedBox(width: 6), widget.trailing!],
        ],
      ),
    );

    return MergeSemantics(
      child: Semantics(
        button: widget.onTap != null,
        child: widget.onTap == null
            ? row
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => setState(() => _down = true),
                onTapCancel: () => setState(() => _down = false),
                onTapUp: (_) => setState(() => _down = false),
                onTap: widget.onTap,
                child: row,
              ),
      ),
    );
  }
}
