import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_controller.dart';
import '../../../design_system/theme/theme_controller.dart';
import '../../notifications/providers/notification_controller.dart';
import '../data/advanced_settings_repository.dart';
import '../domain/advanced_settings_models.dart';

final advancedSettingsControllerProvider =
    NotifierProvider<AdvancedSettingsController, AdvancedSettingsState>(
      AdvancedSettingsController.new,
    );

class AdvancedSettingsController extends Notifier<AdvancedSettingsState> {
  @override
  AdvancedSettingsState build() {
    final saved = ref.watch(advancedSettingsRepositoryProvider).load();
    final queue = ref.watch(syncControllerProvider);
    return AdvancedSettingsState.withSync(saved, queue);
  }

  Future<void> setFontSize(AppFontSize value) =>
      _save(state.copyWith(fontSize: value));

  Future<void> setDynamicPrimaryColor(bool value) =>
      _save(state.copyWith(dynamicPrimaryColor: value));

  Future<void> setPublicProfile(bool value) => _save(
    state.copyWith(privacy: state.privacy.copyWith(publicProfile: value)),
  );

  Future<void> setShowJapCount(bool value) => _save(
    state.copyWith(privacy: state.privacy.copyWith(showJapCount: value)),
  );

  Future<void> setShowLeaderboardRank(bool value) => _save(
    state.copyWith(privacy: state.privacy.copyWith(showLeaderboardRank: value)),
  );

  Future<void> setAnonymousContribution(bool value) => _save(
    state.copyWith(
      privacy: state.privacy.copyWith(anonymousContribution: value),
    ),
  );

  Future<void> setWorkspaceVisibility(bool value) => _save(
    state.copyWith(privacy: state.privacy.copyWith(workspaceVisibility: value)),
  );

  Future<void> setActivityStatus(bool value) => _save(
    state.copyWith(privacy: state.privacy.copyWith(activityStatus: value)),
  );

  Future<void> setAppLock(bool value) => _save(state.copyWith(appLock: value));

  Future<void> setBiometricReady(bool value) =>
      _save(state.copyWith(biometricReady: value));

  Future<void> clearLocalCache() =>
      ref.read(syncControllerProvider.notifier).clearReconstructableCache();

  Future<void> retrySync() =>
      ref.read(syncControllerProvider.notifier).retryPending();

  Future<void> resetAppPreferences() async {
    await ref.read(themeControllerProvider.notifier).reset();
    ref.read(notificationControllerProvider.notifier).resetPreferences();
    await _save(const AdvancedSettingsState());
  }

  Future<void> _save(AdvancedSettingsState value) async {
    state = value;
    await ref.read(advancedSettingsRepositoryProvider).save(value);
  }
}
