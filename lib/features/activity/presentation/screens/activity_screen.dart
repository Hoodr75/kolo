import 'package:flutter/cupertino.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/activity/domain/transaction.dart';
import 'package:kolo/features/activity/presentation/screens/transaction_detail_screen.dart';
import 'package:kolo/features/activity/presentation/widgets/add_transaction_sheet.dart';
import 'package:kolo/features/activity/presentation/widgets/transaction_row.dart';
import 'package:kolo/features/ledger/domain/ledger_data.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/amount_text.dart';
import 'package:kolo/shared/widgets/components.dart';
import 'package:kolo/shared/widgets/motion.dart';
import 'package:kolo/shared/widgets/page.dart';
import 'package:kolo/shared/widgets/row_group.dart';

enum _Filter { all, spending, income }

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  final _search = TextEditingController();
  _Filter _filter = _Filter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Txn t, LedgerData data) {
    if (_filter == _Filter.spending && !t.isExpense) return false;
    if (_filter == _Filter.income && t.isExpense) return false;
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return true;
    final category = data.category(t.categoryId)?.name.toLowerCase() ?? '';
    return t.title.toLowerCase().contains(q) ||
        category.contains(q) ||
        (t.note?.toLowerCase().contains(q) ?? false);
  }

  void _delete(Txn t) {
    final ledger = ref.read(ledgerProvider.notifier);
    ledger.deleteTransaction(t);
    Haptics.tap();
    showBanner(
      context,
      message: 'Transaction deleted',
      actionLabel: 'Undo',
      onAction: () => ledger.addTransaction(t),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(ledgerProvider).value;
    final now = ref.watch(clockProvider)();

    final controls = SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(bottom: KoloSpace.s),
        child: Column(
          children: [
            CupertinoSearchTextField(
              controller: _search,
              placeholder: 'Search',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: KoloSpace.m),
            SizedBox(
              width: double.infinity,
              child: CupertinoSlidingSegmentedControl<_Filter>(
                groupValue: _filter,
                onValueChanged: (v) => setState(() => _filter = v ?? _filter),
                children: const {
                  _Filter.all: Text('All'),
                  _Filter.spending: Text('Spending'),
                  _Filter.income: Text('Income'),
                },
              ),
            ),
          ],
        ),
      ),
    );

    final List<Widget> body;
    if (data == null) {
      body = const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 48),
            child: CupertinoActivityIndicator(),
          ),
        ),
      ];
    } else {
      final groups = groupByDay(
        data.transactions.where((t) => _matches(t, data)),
      );
      body = groups.isEmpty
          ? [
              SliverToBoxAdapter(
                child: _search.text.isEmpty
                    ? EmptyState(
                        icon: CupertinoIcons.creditcard,
                        title: 'No transactions',
                        action: CupertinoButton(
                          onPressed: () => showAddTransaction(context),
                          child: const Text('Add Transaction'),
                        ),
                      )
                    : EmptyState(
                        icon: CupertinoIcons.search,
                        title: 'No results for “${_search.text.trim()}”',
                      ),
              ),
            ]
          : [
              for (final (g, (day, txns)) in groups.indexed)
                SliverMainAxisGroup(
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _DayHeader(
                        title: Dates.dayHeader(day, now),
                        net: txns.fold(0, (s, t) => s + t.signedAmount),
                        textScaler: MediaQuery.textScalerOf(context),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Entrance(
                        index: g,
                        child: RowGroup(
                          children: [
                            for (final t in txns)
                              Dismissible(
                                key: ValueKey(t.id),
                                direction: DismissDirection.endToStart,
                                background: const _DeleteBackground(),
                                onDismissed: (_) => _delete(t),
                                child: TransactionRow(
                                  txn: t,
                                  category: data.category(t.categoryId),
                                  customActions: {
                                    const CustomSemanticsAction(
                                      label: 'Delete',
                                    ): () =>
                                        _delete(t),
                                  },
                                  onTap: () => Navigator.of(context).push(
                                    CupertinoPageRoute<void>(
                                      builder: (_) =>
                                          TransactionDetailScreen(txnId: t.id),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ];
    }

    return LargeTitlePage(
      title: 'Activity',
      trailing: BarIconButton(
        icon: CupertinoIcons.add,
        label: 'Add transaction',
        onPressed: () => showAddTransaction(context),
      ),
      onRefresh: () => ref.refresh(ledgerProvider.future),
      slivers: [controls, ...body],
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) => Container(
    color: context.resolve(CupertinoColors.systemRed),
    alignment: AlignmentDirectional.centerEnd,
    padding: const EdgeInsets.only(right: 24),
    child: const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(CupertinoIcons.trash, color: CupertinoColors.white),
        SizedBox(height: 2),
        Text(
          'Delete',
          style: TextStyle(color: CupertinoColors.white, fontSize: 13),
        ),
      ],
    ),
  );
}

/// Sticky day header with that day's net total.
class _DayHeader extends SliverPersistentHeaderDelegate {
  _DayHeader({
    required this.title,
    required this.net,
    required this.textScaler,
  });
  final String title;
  final int net;
  final TextScaler textScaler;

  double get _height => textScaler.scale(15) * 1.35 + 28;

  @override
  double get minExtent => _height;
  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final secondary = context.resolve(KoloColors.secondaryLabel);
    return Container(
      color: context.resolve(KoloColors.background),
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
      alignment: Alignment.bottomLeft,
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KoloType.subheadline.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            AmountText(
              net,
              signed: true,
              semanticPrefix: 'Net ',
              style: KoloType.subheadline.copyWith(color: secondary),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_DayHeader old) =>
      old.title != title || old.net != net || old.textScaler != textScaler;
}
