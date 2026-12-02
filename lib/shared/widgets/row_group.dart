import 'package:flutter/cupertino.dart';
import 'package:flutter/semantics.dart';
import 'package:kolo/shared/design_system/theme.dart';

/// Grouped rows on one rounded surface. No dividers by default: spacing
/// does the grouping. Pass [dividers] for dense, text-only lists.
class RowGroup extends StatelessWidget {
  const RowGroup({
    super.key,
    required this.children,
    this.separatorInset = 72,
    this.dividers = false,
  });
  final List<Widget> children;
  final double separatorInset;
  final bool dividers;

  @override
  Widget build(BuildContext context) {
    final separator = context.resolve(KoloColors.separator);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.resolve(KoloColors.surface),
        borderRadius: KoloSpace.cardRadius,
      ),
      child: ClipRRect(
        borderRadius: KoloSpace.cardRadius,
        child: Column(
          children: [
            const SizedBox(height: 6),
            for (final (i, child) in children.indexed) ...[
              if (i > 0 && dividers)
                Padding(
                  padding: EdgeInsetsDirectional.only(start: separatorInset),
                  child: Container(height: 0.5, color: separator),
                ),
              child,
            ],
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}

/// A tappable row with the system-style pressed highlight.
class TapRow extends StatefulWidget {
  const TapRow({
    super.key,
    required this.child,
    this.onTap,
    this.semanticLabel,
    this.customActions,
  });
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Map<CustomSemanticsAction, VoidCallback>? customActions;

  @override
  State<TapRow> createState() => _TapRowState();
}

class _TapRowState extends State<TapRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final row = AnimatedContainer(
      duration: KoloMotion.press,
      curve: KoloMotion.easeOut,
      color: _down
          ? context.resolve(KoloColors.track).withValues(alpha: 0.6)
          : const Color(0x00000000),
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(
        horizontal: KoloSpace.l,
        vertical: 10,
      ),
      child: widget.child,
    );
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      customSemanticsActions: widget.customActions,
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
    );
  }
}

class RowChevron extends StatelessWidget {
  const RowChevron({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: KoloSpace.s),
    child: Icon(
      CupertinoIcons.chevron_right,
      size: 16,
      color: context.resolve(CupertinoColors.tertiaryLabel),
    ),
  );
}
