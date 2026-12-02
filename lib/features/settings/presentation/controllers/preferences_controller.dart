import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kolo/core/providers.dart';
import 'package:kolo/features/settings/domain/preferences.dart';

class PreferencesController extends Notifier<Preferences> {
  @override
  Preferences build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return Preferences(
      hideAmounts: prefs.getBool(PrefKeys.hideAmounts) ?? false,
      autoLock:
          AutoLock.values.asNameMap()[prefs.getString(PrefKeys.autoLock)] ??
          AutoLock.thirtySeconds,
      periodStartDay: prefs.getInt(PrefKeys.periodStartDay) ?? 25,
    );
  }

  Future<void> setHideAmounts(bool value) async {
    state = state.copyWith(hideAmounts: value);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(PrefKeys.hideAmounts, value);
  }

  Future<void> setAutoLock(AutoLock value) async {
    state = state.copyWith(autoLock: value);
    await ref
        .read(sharedPreferencesProvider)
        .setString(PrefKeys.autoLock, value.name);
  }

  Future<void> setPeriodStartDay(int day) async {
    state = state.copyWith(periodStartDay: day.clamp(1, 28));
    await ref
        .read(sharedPreferencesProvider)
        .setInt(PrefKeys.periodStartDay, day);
  }

  Future<void> reset() async {
    final prefs = ref.read(sharedPreferencesProvider);
    for (final key in PrefKeys.all.difference({PrefKeys.installed})) {
      await prefs.remove(key);
    }
    state = const Preferences();
  }
}

final preferencesProvider =
    NotifierProvider<PreferencesController, Preferences>(
      PreferencesController.new,
    );
