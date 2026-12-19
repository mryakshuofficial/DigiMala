import 'package:digimala/app/app.dart';
import 'package:digimala/core/preferences/app_preferences.dart';
import 'package:digimala/design_system/theme/app_theme_config.dart';
import 'package:digimala/design_system/theme/theme_storage.dart';
import 'package:digimala/features/home/providers/home_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object> onboardingDonePrefs() {
  return {
    AppPreferences.onboardingCompletedKey: true,
    AppPreferences.selectedLocaleKey: 'en',
  };
}

Future<SharedPreferences> pumpDigiMala(
  WidgetTester tester, {
  Map<String, Object> initialValues = const {},
  Size? size,
  double textScale = 1,
  bool hasWorkspace = true,
}) async {
  tester.view.devicePixelRatio = 1;
  if (size != null) {
    tester.view.physicalSize = size;
  }
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  SharedPreferences.setMockInitialValues(initialValues);
  final preferences = await SharedPreferences.getInstance();
  await pumpWithPreferences(tester, preferences, hasWorkspace: hasWorkspace);
  return preferences;
}

Future<void> pumpWithPreferences(
  WidgetTester tester,
  SharedPreferences preferences, {
  bool hasWorkspace = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        appPreferencesProvider.overrideWithValue(AppPreferences(preferences)),
        themeStorageProvider.overrideWithValue(ThemeStorage(preferences)),
        if (!hasWorkspace) homeHasWorkspaceProvider.overrideWithValue(false),
      ],
      child: const DigiMalaApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 1200));
  await tester.pumpAndSettle();
}

Future<void> completeOnboardingToAuth(WidgetTester tester) async {
  await tester.tap(find.text('English'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Skip'));
  await tester.pumpAndSettle();
}

Future<void> enterGuestMode(WidgetTester tester) async {
  final englishGuest = find.text('Continue as Guest');
  if (englishGuest.evaluate().isNotEmpty) {
    await tester.tap(englishGuest);
  } else {
    await tester.tap(find.byType(TextButton).last);
  }
  await tester.pumpAndSettle();
}

Future<void> tapFilledButton(WidgetTester tester, String text) async {
  final finder = find.widgetWithText(FilledButton, text).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> fillRegistrationBasics(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'Mira Patel');
  await tester.enterText(find.byType(TextField).at(1), '9876543210');
  await tester.enterText(find.byType(TextField).at(2), 'mira@example.com');
  await tapFilledButton(tester, 'Continue');
}

Future<void> completeRegistration(WidgetTester tester) async {
  await tester.tap(find.text('Create Account'));
  await tester.pumpAndSettle();
  await fillRegistrationBasics(tester);
  await tester.enterText(find.byType(TextField).at(0), 'Digi1234');
  await tester.enterText(find.byType(TextField).at(1), 'Digi1234');
  await tapFilledButton(tester, 'Continue');
  await tester.tap(find.byType(CheckboxListTile).at(0));
  await tester.tap(find.byType(CheckboxListTile).at(1));
  await tester.pumpAndSettle();
  await tapFilledButton(tester, 'Create Account');
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.person_outline_rounded));
  await tester.pumpAndSettle();
}

Future<void> openMalaFromHome(WidgetTester tester) async {
  if (find.byKey(const ValueKey('malaTapArea')).evaluate().isNotEmpty) {
    return;
  }
  final startJap = find.text('Start Jap');
  if (startJap.evaluate().isNotEmpty) {
    await tester.tap(startJap.first);
  } else {
    await tester.tap(find.byIcon(Icons.self_improvement_outlined));
  }
  await tester.pumpAndSettle();
}

Future<void> tapMala(WidgetTester tester, [int times = 1]) async {
  final area = find.byKey(const ValueKey('malaTapArea'));
  for (var index = 0; index < times; index++) {
    await tester.tap(area);
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<void> openSettings(WidgetTester tester) async {
  await openProfile(tester);
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('onboarding completion opens Auth Entry', (tester) async {
    await pumpDigiMala(tester);
    await completeOnboardingToAuth(tester);

    expect(find.text('Begin Your Journey'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('returning unauthenticated user opens Auth Entry', (
    tester,
  ) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());

    expect(find.text('Begin Your Journey'), findsOneWidget);
    expect(find.text('Today'), findsNothing);
  });

  testWidgets('Create Account opens registration', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Basic Details'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
  });

  testWidgets('Login opens login screen', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Mobile'), findsOneWidget);
    expect(find.text('Forgot Password'), findsOneWidget);
  });

  testWidgets('guest mode opens main app', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());

    await enterGuestMode(tester);

    expect(find.text('Today'), findsWidgets);
  });

  testWidgets('mobile and email login selector works', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Email address').first);
    await tester.pumpAndSettle();

    expect(find.text('Email address'), findsWidgets);
  });

  testWidgets('invalid email shows error', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Email address').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'bad-email');
    await tester.enterText(find.byType(TextField).last, 'pass');
    await tapFilledButton(tester, 'Login');

    expect(find.text('Enter a valid email.'), findsOneWidget);
  });

  testWidgets('invalid mobile shows error', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '12');
    await tester.enterText(find.byType(TextField).last, 'pass');
    await tapFilledButton(tester, 'Login');

    expect(find.text('Enter a valid mobile number.'), findsOneWidget);
  });

  testWidgets('weak password shows requirement state', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    await fillRegistrationBasics(tester);

    await tester.enterText(find.byType(TextField).first, 'short');
    await tapFilledButton(tester, 'Continue');

    expect(find.text('Use a stronger password.'), findsOneWidget);
  });

  testWidgets('password mismatch blocks registration', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    await fillRegistrationBasics(tester);

    await tester.enterText(find.byType(TextField).at(0), 'Digi1234');
    await tester.enterText(find.byType(TextField).at(1), 'Digi1235');
    await tapFilledButton(tester, 'Continue');

    expect(find.text('Passwords do not match.'), findsOneWidget);
  });

  testWidgets('registration step navigation works', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    await fillRegistrationBasics(tester);

    expect(find.text('Security'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Basic Details'), findsOneWidget);
  });

  testWidgets('terms are required', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    await fillRegistrationBasics(tester);
    await tester.enterText(find.byType(TextField).at(0), 'Digi1234');
    await tester.enterText(find.byType(TextField).at(1), 'Digi1234');
    await tapFilledButton(tester, 'Continue');

    await tapFilledButton(tester, 'Create Account');

    expect(find.text('Accept terms to continue.'), findsOneWidget);
  });

  testWidgets('successful local registration opens Home', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());

    await completeRegistration(tester);

    expect(find.text('Today'), findsWidgets);
  });

  testWidgets('authenticated session restores after restart', (tester) async {
    final preferences = await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
    );
    await completeRegistration(tester);

    await pumpWithPreferences(tester, preferences);

    expect(find.text('Today'), findsWidgets);
  });

  testWidgets('Forgot Password opens', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Forgot Password'));
    await tester.pumpAndSettle();

    expect(find.text('Send OTP'), findsOneWidget);
  });

  testWidgets('OTP screen accepts six digits and rejects incorrect code', (
    tester,
  ) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot Password'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9876543210');
    await tapFilledButton(tester, 'Send OTP');

    await tester.enterText(find.byType(TextField).first, '000000');
    await tapFilledButton(tester, 'Verify Code');

    expect(find.text('Invalid code.'), findsOneWidget);
  });

  testWidgets('correct debug OTP continues only in debug mode', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot Password'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9876543210');
    await tapFilledButton(tester, 'Send OTP');

    await tester.enterText(find.byType(TextField).first, '123456');
    await tapFilledButton(tester, 'Verify Code');

    expect(find.text('New password'), findsWidgets);
  });

  testWidgets('password reset returns to Login', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot Password'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9876543210');
    await tapFilledButton(tester, 'Send OTP');
    await tester.enterText(find.byType(TextField).first, '123456');
    await tapFilledButton(tester, 'Verify Code');
    await tester.enterText(find.byType(TextField).at(0), 'Digi5678');
    await tester.enterText(find.byType(TextField).at(1), 'Digi5678');
    await tapFilledButton(tester, 'Save Password');

    expect(find.text('Forgot Password'), findsOneWidget);
  });

  testWidgets('guest profile displays correctly', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);
    await openProfile(tester);

    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Guest mode'), findsOneWidget);
  });

  testWidgets('authenticated profile displays correctly', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await completeRegistration(tester);
    await openProfile(tester);

    expect(find.text('Mira Patel'), findsOneWidget);
    expect(find.text('mira@example.com'), findsOneWidget);
  });

  testWidgets('sign out returns to Auth Entry and keeps preferences', (
    tester,
  ) async {
    final preferences = await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
    );
    const savedConfig = AppThemeConfig(
      presetName: 'Violet',
      themeMode: ThemeMode.dark,
      primary: Color(0xFF7A4CC2),
      secondary: Color(0xFFC28532),
      tertiary: Color(0xFF5B7C99),
      lightBackground: Color(0xFFF9F5FF),
      darkBackground: Color(0xFF181322),
      reducedMotion: true,
    );
    await ThemeStorage(preferences).save(savedConfig);
    await completeRegistration(tester);
    await openProfile(tester);
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out').last);
    await tester.pumpAndSettle();

    expect(find.text('Begin Your Journey'), findsOneWidget);
    expect(preferences.getBool(AppPreferences.onboardingCompletedKey), isTrue);
    expect(ThemeStorage(preferences).load().presetName, 'Violet');
  });

  testWidgets('protected action shows Login Required prompt', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);
    await openProfile(tester);

    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Login Required'), findsOneWidget);
  });

  testWidgets('Home screen opens with Phase 5 sections', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);

    expect(find.text('Today'), findsWidgets);
    expect(find.text('Target 1,080'), findsOneWidget);
    expect(find.text('My Workspace'), findsOneWidget);
    expect(find.text('Daily Mantra'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Weekly Progress'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Weekly Progress'), findsOneWidget);
  });

  testWidgets('Start Jap opens Mala', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);

    await openMalaFromHome(tester);

    expect(find.text('0'), findsWidgets);
    expect(find.text('of 108'), findsOneWidget);
  });

  testWidgets('Home quick actions respond', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);

    await tester.tap(find.text('Join').first);
    await tester.pumpAndSettle();

    expect(find.text('Join Workspace'), findsOneWidget);
  });

  testWidgets('Home profile avatar opens Profile', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);

    await tester.tap(find.text('G').first);
    await tester.pumpAndSettle();

    expect(find.text('Guest mode'), findsOneWidget);
  });

  testWidgets('Home progress values display', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);

    expect(find.text('1,080 Target'), findsOneWidget);
    expect(find.text('0 Malas'), findsOneWidget);
    expect(find.text('0 Streak'), findsOneWidget);
  });

  testWidgets('Home workspace empty state renders', (tester) async {
    await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
      hasWorkspace: false,
    );
    await enterGuestMode(tester);

    expect(find.text('Join a Workspace'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
  });

  testWidgets('language setting updates Home labels', (tester) async {
    await pumpDigiMala(
      tester,
      initialValues: {
        ...onboardingDonePrefs(),
        AppPreferences.selectedLocaleKey: 'hi',
      },
    );
    await enterGuestMode(tester);

    expect(find.text('मेरा समूह'), findsOneWidget);
  });

  testWidgets('Home dark mode renders', (tester) async {
    final preferences = await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
    );
    await ThemeStorage(preferences).save(
      const AppThemeConfig(
        presetName: 'Saffron',
        themeMode: ThemeMode.dark,
        primary: Color(0xFFE07A1F),
        secondary: Color(0xFF8F4E00),
        tertiary: Color(0xFF7D5A2E),
        lightBackground: Color(0xFFFFF8ED),
        darkBackground: Color(0xFF1F1611),
      ),
    );
    await pumpWithPreferences(tester, preferences);
    await enterGuestMode(tester);

    expect(find.text('Daily Mantra'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small-phone viewport has no overflow', (tester) async {
    await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
      size: const Size(360, 640),
    );
    await enterGuestMode(tester);
    await openProfile(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Home small screen has no major overflow', (tester) async {
    await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
      size: const Size(360, 640),
      textScale: 1.25,
    );
    await enterGuestMode(tester);

    await tester.scrollUntilVisible(
      find.text('Weekly Progress'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Weekly Progress'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mala screen opens with initial count zero', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);
    await openMalaFromHome(tester);

    expect(find.text('Mala'), findsWidgets);
    expect(find.text('0'), findsWidgets);
    expect(find.text('of 108'), findsOneWidget);
  });

  testWidgets('one Mala tap increases count once', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);
    await openMalaFromHome(tester);

    await tapMala(tester);

    expect(find.text('1'), findsWidgets);
    expect(find.text('1 Total Jap'), findsOneWidget);
  });

  testWidgets('paused Mala blocks counting and resume restores it', (
    tester,
  ) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);
    await openMalaFromHome(tester);

    await tester.tap(find.byKey(const ValueKey('pauseResumeMala')));
    await tester.pumpAndSettle();
    await tapMala(tester);
    expect(find.text('0 Total Jap'), findsOneWidget);

    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    await tapMala(tester);
    expect(find.text('1 Total Jap'), findsOneWidget);
  });

  testWidgets('reset confirmation clears only Mala session values', (
    tester,
  ) async {
    final preferences = await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
    );
    await enterGuestMode(tester);
    await openMalaFromHome(tester);
    await tapMala(tester, 2);

    await tester.tap(find.byKey(const ValueKey('resetMalaButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirmResetMala')));
    await tester.pumpAndSettle();

    expect(find.text('0 Total Jap'), findsOneWidget);
    expect(preferences.getBool(AppPreferences.onboardingCompletedKey), isTrue);
  });

  testWidgets('reaching 108 completes one mala and next mala begins', (
    tester,
  ) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);
    await openMalaFromHome(tester);

    await tapMala(tester, 108);

    expect(find.text('Mala Complete'), findsOneWidget);
    expect(find.text('1 Malas'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('continueMalaCompletion')));
    await tester.pumpAndSettle();

    expect(find.text('0'), findsWidgets);
    expect(find.text('108 Total Jap'), findsOneWidget);
  });

  testWidgets('sound and vibration toggles update', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);
    await openMalaFromHome(tester);

    expect(
      tester
          .widget<FilterChip>(find.byKey(const ValueKey('soundToggle')))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<FilterChip>(find.byKey(const ValueKey('vibrationToggle')))
          .selected,
      isTrue,
    );

    await tester.tap(find.byKey(const ValueKey('soundToggle')));
    await tester.tap(find.byKey(const ValueKey('vibrationToggle')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<FilterChip>(find.byKey(const ValueKey('soundToggle')))
          .selected,
      isFalse,
    );
    expect(
      tester
          .widget<FilterChip>(find.byKey(const ValueKey('vibrationToggle')))
          .selected,
      isFalse,
    );
  });

  testWidgets('mantra selection updates Mala screen', (tester) async {
    await pumpDigiMala(tester, initialValues: onboardingDonePrefs());
    await enterGuestMode(tester);
    await openMalaFromHome(tester);

    await tester.tap(find.text('Mantra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Om Namah Shivaya'));
    await tester.pumpAndSettle();

    expect(find.text('Om Namah Shivaya'), findsOneWidget);
  });

  testWidgets('Mala session state restores after restart', (tester) async {
    final preferences = await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
    );
    await enterGuestMode(tester);
    await openMalaFromHome(tester);
    await tapMala(tester, 5);

    await pumpWithPreferences(tester, preferences);
    await openMalaFromHome(tester);

    expect(find.text('5'), findsWidgets);
    expect(find.text('5 Total Jap'), findsOneWidget);
  });

  testWidgets('corrupted saved Mala state does not crash', (tester) async {
    await pumpDigiMala(
      tester,
      initialValues: {
        ...onboardingDonePrefs(),
        'digimala.mala.active_session.v1': '{bad-json',
      },
    );
    await enterGuestMode(tester);
    await openMalaFromHome(tester);

    expect(find.text('0 Total Jap'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mala small screen has no major overflow', (tester) async {
    await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
      size: const Size(360, 640),
    );
    await enterGuestMode(tester);
    await openMalaFromHome(tester);

    expect(find.byKey(const ValueKey('malaTapArea')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mala large text has no major overflow', (tester) async {
    await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
      size: const Size(360, 720),
      textScale: 1.35,
    );
    await enterGuestMode(tester);
    await openMalaFromHome(tester);

    expect(find.byKey(const ValueKey('malaTapArea')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large-text viewport has no major overflow', (tester) async {
    await pumpDigiMala(
      tester,
      initialValues: onboardingDonePrefs(),
      size: const Size(360, 720),
      textScale: 1.35,
    );
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
