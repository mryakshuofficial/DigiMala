import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/locale_controller.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../l10n/localization_extensions.dart';

class FirstLaunchLanguageScreen extends ConsumerStatefulWidget {
  const FirstLaunchLanguageScreen({super.key});

  @override
  ConsumerState<FirstLaunchLanguageScreen> createState() =>
      _FirstLaunchLanguageScreenState();
}

class _FirstLaunchLanguageScreenState
    extends ConsumerState<FirstLaunchLanguageScreen> {
  Locale? _selectedLocale;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
          children: [
            Text(
              l10n.chooseLanguage,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 22),
            ...AppPreferences.supportedLocales.map(
              (locale) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: LanguageTile(
                  locale: locale,
                  selected:
                      _selectedLocale?.languageCode == locale.languageCode,
                  onTap: () => _selectLocale(locale),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _selectedLocale == null
                  ? null
                  : () async {
                      if (context.mounted) {
                        context.go('/onboarding');
                      }
                    },
              child: Text(l10n.continueLabel),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectLocale(Locale locale) async {
    setState(() => _selectedLocale = locale);
    await ref.read(localeControllerProvider.notifier).selectLocale(locale);
  }
}

class LanguageSettingsScreen extends ConsumerWidget {
  const LanguageSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedLocale = ref.watch(localeControllerProvider);
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: l10n.back,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/settings');
            }
          },
        ),
        title: Text(l10n.language),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            for (final locale in AppPreferences.supportedLocales)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: LanguageTile(
                  locale: locale,
                  selected: selectedLocale.languageCode == locale.languageCode,
                  onTap: () => ref
                      .read(localeControllerProvider.notifier)
                      .selectLocale(locale),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class LanguageTile extends StatelessWidget {
  const LanguageTile({
    required this.locale,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final Locale locale;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: _languageName(context, locale),
      child: Card(
        color: selected ? scheme.primaryContainer : null,
        child: ListTile(
          minVerticalPadding: 18,
          onTap: onTap,
          leading: CircleAvatar(
            backgroundColor: selected
                ? scheme.primary
                : scheme.surfaceContainerHighest,
            child: Text(
              locale.languageCode.toUpperCase(),
              style: TextStyle(
                color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          title: Text(_languageName(context, locale)),
          trailing: selected
              ? Icon(Icons.check_circle_rounded, color: scheme.primary)
              : null,
          selected: selected,
          selectedColor: scheme.onPrimaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  String _languageName(BuildContext context, Locale locale) {
    final l10n = context.l10n;
    return switch (locale.languageCode) {
      'hi' => l10n.hindi,
      'gu' => l10n.gujarati,
      _ => l10n.english,
    };
  }
}
