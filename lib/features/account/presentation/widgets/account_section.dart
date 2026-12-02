import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/account/data/account_service.dart';
import 'package:kolo/features/ledger/data/ledger_repository.dart';
import 'package:kolo/features/ledger/presentation/controllers/ledger_controller.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/components.dart';

/// Settings → Account. Hidden when Firebase isn't running.
class AccountSection extends ConsumerStatefulWidget {
  const AccountSection({super.key});

  @override
  ConsumerState<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends ConsumerState<AccountSection> {
  bool _busy = false;

  /// Reloads ledger data after the account changed underneath it.
  void _reload() {
    ref.invalidate(ledgerRepositoryProvider);
    ref.invalidate(ledgerProvider);
  }

  Future<void> _google() async {
    final service = ref.read(accountServiceProvider);
    if (service == null) return;
    setState(() => _busy = true);
    final result = await service.continueWithGoogle();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case GoogleSignInResult.linked:
        Haptics.success();
        showBanner(context, message: 'Signed in with Google');
      case GoogleSignInResult.switched:
        Haptics.success();
        _reload();
        showBanner(context, message: 'Switched to your Google account');
      case GoogleSignInResult.cancelled:
        break;
      case GoogleSignInResult.failed:
        showBanner(context, message: 'Google sign-in didn’t work. Try again.');
    }
  }

  Future<void> _signOut() async {
    final ok = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Sign out of Google?'),
        message: const Text(
          'Your data stays in your Google account. This device starts fresh.',
        ),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign Out'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (!(ok ?? false)) return;
    await ref.read(accountServiceProvider)?.signOut();
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountStateProvider).value;
    if (account == null || !account.available) return const SizedBox.shrink();

    return CupertinoListSection.insetGrouped(
      backgroundColor: KoloColors.background,
      header: const Text('Account'),
      footer: account.isGoogle
          ? null
          : const Text('Keep your data when you change phones.'),
      children: [
        if (account.isGoogle) ...[
          InfoTile(
            leading: const _Badge(
              icon: CupertinoIcons.person_crop_circle_fill_badge_checkmark,
            ),
            title: 'Google',
            info: account.email ?? 'Signed in',
          ),
          CupertinoListTile(
            title: Text(
              'Sign Out',
              style: TextStyle(color: context.resolve(KoloColors.clay)),
            ),
            onTap: _signOut,
          ),
        ] else
          CupertinoListTile(
            leading: const _Badge(
              icon: CupertinoIcons.person_crop_circle_badge_plus,
            ),
            title: const Text('Continue with Google'),
            trailing: _busy
                ? const CupertinoActivityIndicator()
                : const CupertinoListTileChevron(),
            onTap: _busy ? null : _google,
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    decoration: BoxDecoration(
      color: context.resolve(KoloColors.clay),
      borderRadius: BorderRadius.circular(7),
    ),
    alignment: Alignment.center,
    child: Icon(icon, size: 18, color: context.resolve(KoloColors.onClay)),
  );
}
