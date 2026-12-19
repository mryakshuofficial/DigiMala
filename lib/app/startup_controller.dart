import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/preferences/app_preferences.dart';

enum StartupStatus { initializing, firstLaunch, returningUser, failure }

class StartupState {
  const StartupState._({required this.status});

  const StartupState.initializing()
    : this._(status: StartupStatus.initializing);

  const StartupState.firstLaunch() : this._(status: StartupStatus.firstLaunch);

  const StartupState.returningUser()
    : this._(status: StartupStatus.returningUser);

  const StartupState.failure() : this._(status: StartupStatus.failure);

  final StartupStatus status;
}

final startupControllerProvider =
    NotifierProvider<StartupController, StartupState>(StartupController.new);

class StartupController extends Notifier<StartupState> {
  @override
  StartupState build() {
    try {
      final completed = ref
          .watch(appPreferencesProvider)
          .isOnboardingCompleted();
      return completed
          ? const StartupState.returningUser()
          : const StartupState.firstLaunch();
    } on Object {
      return const StartupState.failure();
    }
  }

  Future<void> completeOnboarding() async {
    await ref.read(appPreferencesProvider).setOnboardingCompleted(true);
    state = const StartupState.returningUser();
  }
}
