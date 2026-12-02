import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/ledger.dart';
import '../../ui/amount_text.dart';
import '../../ui/components.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({super.key, required this.txnId});
  final String txnId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(ledgerProvider).value;
    Txn? txn;
    for (final t in data?.transactions ?? const <Txn>[]) {
      if (t.id == txnId) txn = t;
    }

    if (data == null || txn == null) {
      return const CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text('Transaction')),
        child: Center(
          child: EmptyState(
            icon: CupertinoIcons.trash,
            title: 'Transaction deleted',
            message: 'This transaction is no longer in your activity.',
          ),
        ),
      );
    }

    final t = txn;
    final category = data.category(t.categoryId);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Transaction'),
        previousPageTitle: 'Back',
      ),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: context.pageInset, vertical: KoloSpace.xl),
          children: [
            Center(child: CategoryBadge(t.isExpense ? category : null, size: 60)),
            const SizedBox(height: KoloSpace.m),
            Text(t.title, style: KoloType.title3, textAlign: TextAlign.center),
            const SizedBox(height: KoloSpace.xs),
            Center(
              child: AmountText(
                t.signedAmount,
                signed: true,
                style: KoloType.title1.copyWith(fontFeatures: KoloType.tabular),
                color: t.isExpense ? null : KoloColors.positive,
                semanticPrefix: t.isExpense ? 'Spent ' : 'Received ',
              ),
            ),
            const SizedBox(height: KoloSpace.xs),
            Text(
              '${Dates.full(t.date)} at ${Dates.time(t.date)}',
              textAlign: TextAlign.center,
              style: KoloType.subheadline
                  .copyWith(color: context.resolve(KoloColors.secondaryLabel)),
            ),
            const SizedBox(height: KoloSpace.xl),
            CupertinoListSection.insetGrouped(
              margin: EdgeInsets.zero,
              backgroundColor: KoloColors.background,
              children: [
                if (t.isExpense)
                  InfoTile(
                    title: 'Category',
                    info: category?.name ?? 'None',
                    trailing: const CupertinoListTileChevron(),
                    onTap: () async {
                      final picked = await Navigator.of(context).push<String>(
                        CupertinoPageRoute(
                          builder: (_) => CategoryPickerScreen(
                            categories: data.categories,
                            selectedId: t.categoryId,
                          ),
                        ),
                      );
                      if (picked != null && picked != t.categoryId) {
                        await ref.read(ledgerProvider.notifier).recategorise(t, picked);
                      }
                    },
                  ),
                InfoTile(title: 'Type', info: t.isExpense ? 'Expense' : 'Income'),
                if (t.recurring)
                  const InfoTile(title: 'Repeats', info: 'Every period'),
                if (t.note != null)
                  CupertinoListTile(
                    title: const Text('Note'),
                    subtitle: Text(t.note!, maxLines: 4),
                  ),
              ],
            ),
            const SizedBox(height: KoloSpace.xxl),
            SecondaryButton(
              label: 'Delete Transaction',
              icon: CupertinoIcons.trash,
              destructive: true,
              onPressed: () async {
                final confirmed = await showCupertinoModalPopup<bool>(
                  context: context,
                  builder: (context) => CupertinoActionSheet(
                    message: const Text('This transaction will be removed from your budgets.'),
                    actions: [
                      CupertinoActionSheetAction(
                        isDestructiveAction: true,
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Delete Transaction'),
                      ),
                    ],
                    cancelButton: CupertinoActionSheetAction(
                      isDefaultAction: true,
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                );
                if (!(confirmed ?? false) || !context.mounted) return;
                final ledger = ref.read(ledgerProvider.notifier);
                final overlay = Overlay.of(context, rootOverlay: true);
                Navigator.of(context).pop();
                await ledger.deleteTransaction(t);
                showBannerOn(overlay,
                    message: 'Transaction deleted',
                    actionLabel: 'Undo',
                    onAction: () => ledger.addTransaction(t));
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// A list of categories with a check mark on the current one.
class CategoryPickerScreen extends StatelessWidget {
  const CategoryPickerScreen({super.key, required this.categories, this.selectedId});
  final List<BudgetCategory> categories;
  final String? selectedId;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
        backgroundColor: KoloColors.background,
        navigationBar: const CupertinoNavigationBar(middle: Text('Category')),
        child: SafeArea(
          child: ListView(
            children: [
              CupertinoListSection.insetGrouped(
                backgroundColor: KoloColors.background,
                children: [
                  for (final c in categories)
                    CupertinoListTile(
                      leading: CategoryBadge(c, size: 28),
                      title: Text(c.name),
                      trailing: c.id == selectedId
                          ? Icon(CupertinoIcons.checkmark_alt,
                              color: context.resolve(KoloColors.clay))
                          : null,
                      onTap: () => Navigator.of(context).pop(c.id),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
}
