import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../providers/auth_controller.dart';
import '../auth_validators.dart';
import '../widgets/auth_widgets.dart';

class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  var _submitted = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final authState = ref.watch(authControllerProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          ref.read(authControllerProvider.notifier).clearMessages();
          context.go('/auth/login');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.back,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              ref.read(authControllerProvider.notifier).clearMessages();
              context.go('/auth/login');
            },
          ),
          title: Text(l10n.newPassword),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              AuthHeader(
                title: l10n.newPassword,
                subtitle: l10n.savePassword,
                showMark: false,
              ),
              const SizedBox(height: 18),
              PasswordField(
                controller: _passwordController,
                label: l10n.newPassword,
                onChanged: (_) => setState(() {}),
                errorText:
                    _submitted &&
                        !AuthValidators.isStrongPassword(
                          _passwordController.text,
                        )
                    ? l10n.weakPassword
                    : null,
              ),
              const SizedBox(height: 12),
              PasswordRequirementIndicator(password: _passwordController.text),
              const SizedBox(height: 14),
              PasswordField(
                controller: _confirmController,
                label: l10n.confirmPassword,
                onChanged: (_) => setState(() {}),
                errorText:
                    _submitted &&
                        _confirmController.text != _passwordController.text
                    ? l10n.passwordMismatch
                    : null,
              ),
              const SizedBox(height: 18),
              AuthMessage(
                errorCode: authState.errorCode,
                successCode: authState.successCode,
              ),
              LoadingButton(
                label: l10n.savePassword,
                isLoading: authState.isLoading,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!AuthValidators.isStrongPassword(_passwordController.text) ||
        _passwordController.text != _confirmController.text) {
      return;
    }
    final ok = await ref
        .read(authControllerProvider.notifier)
        .updatePassword(_passwordController.text);
    if (ok && mounted) {
      _passwordController.clear();
      _confirmController.clear();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.passwordSaved)));
      context.go('/auth/login');
    }
  }
}
