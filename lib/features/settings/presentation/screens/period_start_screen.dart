import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/dates/dates.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';

class PeriodStartScreen extends ConsumerWidget {
  const PeriodStartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(
      preferencesProvider.select((p) => p.periodStartDay),
    );
    return CupertinoPageScaffold(
      backgroundColor: KoloColors.background,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Period Starts'),
        previousPageTitle: 'Settings',
      ),
      child: SafeArea(
        child: ListView(
          children: [
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              header: const Text('Day of the month'),
              footer: const Text(
                'Start your budget on payday so each period matches your salary.',
              ),
              children: [
                for (final day in const [1, 15, 20, 25, 28])
                  CupertinoListTile(
                    title: Text(
                      day == 25
                          ? 'The 25th (common payday)'
                          : 'The ${Dates.ordinal(day)}',
                    ),
                    trailing: day == current
                        ? Icon(
                            CupertinoIcons.checkmark_alt,
                            color: context.resolve(KoloColors.clay),
                          )
                        : null,
                    onTap: () => ref
                        .read(preferencesProvider.notifier)
                        .setPeriodStartDay(day),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
