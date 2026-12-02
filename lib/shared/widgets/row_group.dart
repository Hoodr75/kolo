import 'package:flutter/cupertino.dart';
import 'package:flutter/semantics.dart';
import 'package:kolo/shared/design_system/theme.dart';

/// Grouped rows in a rounded card with inset separators.
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children, this.separatorInset = 64});
  final List<Widget> children;
  final double separatorInset;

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
            for (final (i, child) in children.indexed) ...[
              if (i > 0)
                Padding(
                  padding: EdgeInsetsDirectional.only(start: separatorInset),
                  child: Container(height: 0.5, color: separator),
                ),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// A tappable row with the system-style pressed highlight.
class TapRow extends StatefulWidget {
  const TapRow({super.key, required this.child, this.onTap, this.semanticLabel, this.customActions});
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
    final row = Container(
      color: _down ? context.resolve(CupertinoColors.systemFill) : null,
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: KoloSpace.l, vertical: KoloSpace.m),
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
        child: Icon(CupertinoIcons.chevron_right,
            size: 16, color: context.resolve(CupertinoColors.tertiaryLabel)),
      );
}
