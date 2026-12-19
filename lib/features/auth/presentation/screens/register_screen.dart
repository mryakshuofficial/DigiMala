import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/locale_controller.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../domain/auth_models.dart';
import '../../providers/auth_controller.dart';
import '../auth_validators.dart';
import '../widgets/auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  var _countryCode = '+91';
  var _step = 0;
  var _submitted = false;
  var _terms = false;
  var _privacy = false;
  var _updates = false;

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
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
          _handleBack(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.back,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => _handleBack(context),
          ),
          title: Text(l10n.createAccount),
        ),
        body: SafeArea(
          child: GestureDetector(
            onTap: FocusScope.of(context).unfocus,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _StepIndicator(step: _step),
                const SizedBox(height: 20),
                AuthHeader(
                  title: _titleForStep(context),
                  subtitle: l10n.japTrackConnect,
                  showMark: false,
                ),
                const SizedBox(height: 18),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: _bodyForStep(context),
                  ),
                ),
                const SizedBox(height: 18),
                AuthMessage(
                  errorCode: authState.errorCode,
                  successCode: authState.successCode,
                ),
                if (authState.successCode == 'confirmEmailSent') ...[
                  FilledButton.icon(
                    onPressed: () {
                      ref.read(authControllerProvider.notifier).clearMessages();
                      context.go('/auth/login');
                    },
                    icon: const Icon(Icons.login_rounded),
                    label: Text(l10n.login),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    if (_step > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _stepBack(),
                          child: Text(l10n.back),
                        ),
                      ),
                    if (_step > 0) const SizedBox(width: 12),
                    Expanded(
                      child: LoadingButton(
                        label: _step == 2
                            ? l10n.createAccount
                            : l10n.continueLabel,
                        isLoading: authState.isLoading,
                        onPressed: _step == 2 ? _register : _continue,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bodyForStep(BuildContext context) {
    final l10n = context.l10n;
    return switch (_step) {
      0 => Column(
        children: [
          AuthTextField(
            controller: _nameController,
            label: l10n.fullName,
            icon: Icons.person_outline_rounded,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            errorText: _submitted && _nameController.text.trim().isEmpty
                ? l10n.requiredField
                : null,
          ),
          const SizedBox(height: 14),
          MobileNumberField(
            countryCode: _countryCode,
            mobileController: _mobileController,
            onCountryCodeChanged: (value) =>
                setState(() => _countryCode = value),
            onChanged: (_) => setState(() {}),
            errorText:
                _submitted && !AuthValidators.isMobile(_mobileController.text)
                ? l10n.invalidMobile
                : null,
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _emailController,
            label: l10n.emailOptional,
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            errorText:
                _submitted &&
                    _emailController.text.trim().isNotEmpty &&
                    !AuthValidators.isEmail(_emailController.text)
                ? l10n.invalidEmail
                : null,
          ),
          const SizedBox(height: 14),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.language_rounded),
            title: Text(l10n.preferredLanguage),
            subtitle: Text(
              ref.watch(localeControllerProvider).languageCode.toUpperCase(),
            ),
          ),
        ],
      ),
      1 => Column(
        children: [
          PasswordField(
            controller: _passwordController,
            label: l10n.password,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            errorText:
                _submitted &&
                    !AuthValidators.isStrongPassword(_passwordController.text)
                ? l10n.weakPassword
                : null,
          ),
          const SizedBox(height: 12),
          PasswordRequirementIndicator(password: _passwordController.text),
          const SizedBox(height: 14),
          PasswordField(
            controller: _confirmController,
            label: l10n.confirmPassword,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            errorText:
                _submitted &&
                    _confirmController.text != _passwordController.text
                ? l10n.passwordMismatch
                : null,
          ),
        ],
      ),
      _ => Column(
        children: [
          CheckboxListTile(
            value: _terms,
            onChanged: (value) => setState(() => _terms = value ?? false),
            title: Text(l10n.terms),
            secondary: const Icon(Icons.description_outlined),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => context.push('/auth/terms'),
              child: Text(l10n.terms),
            ),
          ),
          CheckboxListTile(
            value: _privacy,
            onChanged: (value) => setState(() => _privacy = value ?? false),
            title: Text(l10n.privacy),
            secondary: const Icon(Icons.privacy_tip_outlined),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => context.push('/auth/privacy'),
              child: Text(l10n.privacy),
            ),
          ),
          CheckboxListTile(
            value: _updates,
            onChanged: (value) => setState(() => _updates = value ?? false),
            title: Text(l10n.spiritualUpdates),
            secondary: const Icon(Icons.spa_rounded),
          ),
          if (_submitted && !_terms)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.termsRequired,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (_submitted && !_privacy)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.privacyRequired,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    };
  }

  String _titleForStep(BuildContext context) {
    final l10n = context.l10n;
    return switch (_step) {
      0 => l10n.basicDetails,
      1 => l10n.security,
      _ => l10n.consent,
    };
  }

  void _continue() {
    setState(() => _submitted = true);
    if (_step == 0 && !_isStepOneValid) {
      return;
    }
    if (_step == 1 && !_isStepTwoValid) {
      return;
    }
    setState(() {
      _step++;
      _submitted = false;
    });
  }

  Future<void> _register() async {
    setState(() => _submitted = true);
    if (!_terms || !_privacy) {
      return;
    }
    final ok = await ref
        .read(authControllerProvider.notifier)
        .register(
          RegistrationDraft(
            fullName: _nameController.text,
            countryCode: _countryCode,
            mobile: _mobileController.text,
            email: _emailController.text,
            preferredLanguage: ref.read(localeControllerProvider).languageCode,
            password: _passwordController.text,
            acceptedTerms: _terms,
            acceptedPrivacy: _privacy,
            spiritualUpdates: _updates,
          ),
        );
    if (ok) {
      _passwordController.clear();
      _confirmController.clear();
      if (mounted) {
        context.go('/auth/success');
      }
      return;
    }
    if (mounted &&
        ref.read(authControllerProvider).successCode == 'confirmEmailSent') {
      context.go('/auth/otp?purpose=signup');
    }
  }

  void _stepBack() {
    ref.read(authControllerProvider.notifier).clearMessages();
    setState(() {
      _step--;
      _submitted = false;
    });
  }

  void _handleBack(BuildContext context) {
    if (_step > 0) {
      _stepBack();
      return;
    }
    ref.read(authControllerProvider.notifier).clearMessages();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/auth');
    }
  }

  bool get _isStepOneValid {
    final email = _emailController.text.trim();
    return _nameController.text.trim().isNotEmpty &&
        AuthValidators.isMobile(_mobileController.text) &&
        (email.isEmpty || AuthValidators.isEmail(email));
  }

  bool get _isStepTwoValid {
    return AuthValidators.isStrongPassword(_passwordController.text) &&
        _passwordController.text == _confirmController.text;
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var index = 0; index < 3; index++)
          Expanded(
            child: Container(
              height: 8,
              margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
              decoration: BoxDecoration(
                color: index <= step ? scheme.primary : scheme.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
      ],
    );
  }
}
