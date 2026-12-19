import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../providers/auth_controller.dart';
import '../widgets/auth_widgets.dart';

class AuthEntryScreen extends ConsumerWidget {
  const AuthEntryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 28),
          children: [
            AuthHeader(
              title: l10n.beginYourJourney,
              subtitle: l10n.japTrackConnect,
            ),
            const SizedBox(height: 36),
            LoadingButton(
              label: l10n.createAccount,
              isLoading: false,
              onPressed: () => context.go('/auth/register'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.go('/auth/login'),
              icon: const Icon(Icons.login_rounded),
              label: Text(l10n.login),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: authState.isLoading
                  ? null
                  : () async {
                      final ok = await ref
                          .read(authControllerProvider.notifier)
                          .continueAsGuest();
                      if (ok && context.mounted) {
                        context.go('/home');
                      }
                    },
              child: Text(l10n.continueAsGuest),
            ),
          ],
        ),
      ),
    );
  }
}
