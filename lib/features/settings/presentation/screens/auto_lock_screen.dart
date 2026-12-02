import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/settings/domain/preferences.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';

class AutoLockScreen extends ConsumerWidget {
  const AutoLockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(preferencesProvider.select((p) => p.autoLock));
    return CupertinoPageScaffold(
      backgroundColor: KoloColors.background,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Auto-Lock'),
        previousPageTitle: 'Settings',
      ),
      child: SafeArea(
        child: ListView(
          children: [
            CupertinoListSection.insetGrouped(
              backgroundColor: KoloColors.background,
              footer: const Text(
                'How long Kolo can stay in the background before it asks for your PIN again.',
              ),
              children: [
                for (final option in AutoLock.values)
                  CupertinoListTile(
                    title: Text(option.label),
                    trailing: option == current
                        ? Icon(
                            CupertinoIcons.checkmark_alt,
                            color: context.resolve(KoloColors.clay),
                          )
                        : null,
                    onTap: () => ref
                        .read(preferencesProvider.notifier)
                        .setAutoLock(option),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
