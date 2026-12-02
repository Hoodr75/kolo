import 'package:flutter/cupertino.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/motion.dart';

/// A tab's root page: large title that collapses on scroll, pull to refresh,
/// and content centred on wide screens.
class LargeTitlePage extends StatelessWidget {
  const LargeTitlePage({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.onRefresh,
    this.children,
    this.slivers,
    this.previousPageTitle,
    this.animateIn = true,
  }) : assert((children == null) != (slivers == null));

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final Future<void> Function()? onRefresh;
  final String? previousPageTitle;

  /// Box content, laid out in a padded list.
  final List<Widget>? children;

  /// Or slivers, for sticky headers.
  final List<Widget>? slivers;

  /// Staggers [children] in the first time they appear.
  final bool animateIn;

  @override
  Widget build(BuildContext context) {
    final inset = context.pageInset;
    return CupertinoPageScaffold(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          CupertinoSliverNavigationBar(
            largeTitle: Text(title),
            backgroundColor: KoloColors.background,
            leading: leading,
            trailing: trailing,
            previousPageTitle: previousPageTitle,
            border: null,
            stretch: true,
          ),
          if (onRefresh != null)
            CupertinoSliverRefreshControl(onRefresh: onRefresh),
          SliverSafeArea(
            top: false,
            sliver: SliverPadding(
              padding: EdgeInsets.fromLTRB(inset, 0, inset, KoloSpace.xxl),
              sliver: slivers != null
                  ? SliverMainAxisGroup(slivers: slivers!)
                  : SliverList.list(
                      children: animateIn ? staggered(children!) : children!,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Footnote under a group, explaining it.
class GroupFootnote extends StatelessWidget {
  const GroupFootnote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      KoloSpace.l,
      KoloSpace.s,
      KoloSpace.l,
      0,
    ),
    child: Text(
      text,
      style: KoloType.footnote.copyWith(
        color: context.resolve(KoloColors.secondaryLabel),
      ),
    ),
  );
}
