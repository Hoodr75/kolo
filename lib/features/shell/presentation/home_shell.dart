import 'package:flutter/cupertino.dart';
import 'package:kolo/features/activity/presentation/screens/activity_screen.dart';
import 'package:kolo/features/budgets/presentation/screens/budgets_screen.dart';
import 'package:kolo/features/goals/presentation/screens/goals_screen.dart';
import 'package:kolo/features/overview/presentation/screens/overview_screen.dart';

/// Four tabs. Each keeps its own navigation stack, and the tab bar stays
/// visible everywhere except in sheets.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _controller = CupertinoTabController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HomeTabs(
      select: (tab) => _controller.index = tab.index,
      child: CupertinoTabScaffold(
        controller: _controller,
        tabBar: CupertinoTabBar(
          items: const [
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.house_fill),
              label: 'Overview',
            ),
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.chart_pie_fill),
              label: 'Budgets',
            ),
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.creditcard_fill),
              label: 'Activity',
            ),
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.flag_fill),
              label: 'Goals',
            ),
          ],
        ),
        tabBuilder: (context, index) => CupertinoTabView(
          builder: (context) => switch (index) {
            0 => const OverviewScreen(),
            1 => const BudgetsScreen(),
            2 => const ActivityScreen(),
            _ => const GoalsScreen(),
          },
        ),
      ),
    );
  }
}

enum HomeTab { overview, budgets, activity, goals }

/// Lets "See All" links switch tabs.
class HomeTabs extends InheritedWidget {
  const HomeTabs({super.key, required this.select, required super.child});
  final void Function(HomeTab tab) select;

  static HomeTabs of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeTabs>()!;

  @override
  bool updateShouldNotify(HomeTabs oldWidget) => false;
}
