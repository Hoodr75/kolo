import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/features/auth/domain/auth_state.dart';
import 'package:kolo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:kolo/features/auth/presentation/screens/lock_screen.dart';
import 'package:kolo/features/onboarding/presentation/onboarding_flow.dart';
import 'package:kolo/features/settings/domain/preferences.dart';
import 'package:kolo/features/settings/presentation/controllers/preferences_controller.dart';
import 'package:kolo/features/shell/presentation/home_shell.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/kolo_vessel.dart';

/// Root widget. Owns the session rules:
/// - locks after the chosen Auto-Lock delay in the background,
/// - locks after five minutes without a touch,
/// - covers the screen while the app is inactive, so the app-switcher
///   snapshot never shows balances (MASVS-PLATFORM-3).
class KoloApp extends ConsumerStatefulWidget {
  const KoloApp({super.key});

  @override
  ConsumerState<KoloApp> createState() => _KoloAppState();
}

class _KoloAppState extends ConsumerState<KoloApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  bool _obscured = false;
  DateTime? _backgroundedAt;
  Timer? _idleTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idleTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _lockIfAwayTooLong();
        setState(() => _obscured = false);
        _restartIdleTimer();
      case AppLifecycleState.inactive:
        setState(() => _obscured = true);
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _backgroundedAt ??= DateTime.now();
        setState(() => _obscured = true);
      case AppLifecycleState.detached:
        break;
    }
  }

  void _lockIfAwayTooLong() {
    final since = _backgroundedAt;
    _backgroundedAt = null;
    if (since == null) return;
    final delay = ref.read(preferencesProvider).autoLock.delay;
    if (DateTime.now().difference(since) >= delay) {
      ref.read(authProvider.notifier).lock();
    }
  }

  void _restartIdleTimer() {
    _idleTimer?.cancel();
    if (ref.read(authProvider).status != AuthStatus.unlocked) return;
    _idleTimer = Timer(Preferences.idleTimeout, () {
      ref.read(authProvider.notifier).lock();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider.select((s) => s.status), (previous, next) {
      switch (next) {
        case AuthStatus.locked:
          _idleTimer?.cancel();
          FocusManager.instance.primaryFocus?.unfocus();
        case AuthStatus.unlocked:
          _restartIdleTimer();
        case AuthStatus.needsSetup:
          // After an erase, drop any screens left on the stack.
          _navigatorKey.currentState?.popUntil((route) => route.isFirst);
        case AuthStatus.loading:
          break;
      }
    });

    final locked =
        ref.watch(authProvider.select((s) => s.status)) == AuthStatus.locked;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _restartIdleTimer(),
      child: CupertinoApp(
        title: 'Kolo',
        navigatorKey: _navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: koloTheme(),
        home: const _RootSwitch(),
        builder: (context, child) {
          final duration = context.reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220);
          return Stack(
            fit: StackFit.expand,
            children: [
              // While locked the app underneath is inert and hidden from
              // assistive technology.
              ExcludeSemantics(
                excluding: locked,
                child: IgnorePointer(
                  ignoring: locked,
                  child: TickerMode(enabled: !locked, child: child!),
                ),
              ),
              AnimatedSwitcher(
                duration: duration,
                child: locked
                    ? const LockScreenHost()
                    : const SizedBox.shrink(),
              ),
              if (_obscured) const PrivacyShield(),
            ],
          );
        },
      ),
    );
  }
}

class _RootSwitch extends ConsumerStatefulWidget {
  const _RootSwitch();

  @override
  ConsumerState<_RootSwitch> createState() => _RootSwitchState();
}

class _RootSwitchState extends ConsumerState<_RootSwitch> {
  /// Keeps the home screen (and where the person was in it) alive under the
  /// lock screen after the first unlock of the session.
  bool _sessionStarted = false;

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(authProvider.select((s) => s.status));
    if (status == AuthStatus.unlocked) _sessionStarted = true;
    if (status == AuthStatus.needsSetup) _sessionStarted = false;

    return switch (status) {
      AuthStatus.loading => const LaunchView(),
      AuthStatus.needsSetup => const OnboardingFlow(),
      AuthStatus.locked =>
        _sessionStarted ? const HomeShell() : const LaunchView(),
      AuthStatus.unlocked => const HomeShell(),
    };
  }
}

/// Shown at launch and under the lock screen before the first unlock.
class LaunchView extends StatelessWidget {
  const LaunchView({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.resolve(KoloColors.background),
    child: const Center(child: KoloVessel(progress: 0.6, size: 64)),
  );
}

/// Opaque cover for the app-switcher snapshot.
class PrivacyShield extends StatelessWidget {
  const PrivacyShield({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.resolve(KoloColors.background),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const KoloVessel(progress: 0.6, size: 64),
          const SizedBox(height: KoloSpace.m),
          Text(
            'Kolo',
            style: KoloType.title2.copyWith(
              color: context.resolve(KoloColors.label),
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    ),
  );
}
