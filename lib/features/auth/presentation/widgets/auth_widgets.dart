import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../design_system/widgets/digimala_mark.dart';
import '../../../../l10n/localization_extensions.dart';
import '../auth_validators.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({
    required this.title,
    required this.subtitle,
    this.showMark = true,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool showMark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showMark) ...[
          const DigiMalaMark(size: 72),
          const SizedBox(height: 18),
        ],
        Text(title, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(subtitle, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

class AuthTextField extends StatelessWidget {
  const AuthTextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.inputFormatters,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        prefixIcon: Icon(icon),
      ),
    );
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.label,
    this.errorText,
    this.onChanged,
    this.textInputAction,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  var _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      onChanged: widget.onChanged,
      textInputAction: widget.textInputAction,
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.errorText,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: widget.label,
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
          ),
        ),
      ),
    );
  }
}

class MobileNumberField extends StatelessWidget {
  const MobileNumberField({
    required this.countryCode,
    required this.mobileController,
    required this.onCountryCodeChanged,
    this.errorText,
    this.onChanged,
    super.key,
  });

  final String countryCode;
  final TextEditingController mobileController;
  final ValueChanged<String> onCountryCodeChanged;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  static const codes = ['+91', '+1', '+44', '+61', '+971'];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: DropdownButtonFormField<String>(
            initialValue: countryCode,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.countryCode,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 16,
              ),
            ),
            items: [
              for (final code in codes)
                DropdownMenuItem(
                  value: code,
                  child: Text(code, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) {
              if (value != null) {
                onCountryCodeChanged(value);
              }
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AuthTextField(
            controller: mobileController,
            label: l10n.mobileNumber,
            icon: Icons.phone_android_rounded,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            errorText: errorText,
            onChanged: onChanged,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ),
      ],
    );
  }
}

class LoadingButton extends StatelessWidget {
  const LoadingButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        child: isLoading
            ? const SizedBox(
                key: ValueKey('authLoading'),
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(label, key: ValueKey(label)),
      ),
    );
  }
}

class PasswordRequirementIndicator extends StatelessWidget {
  const PasswordRequirementIndicator({required this.password, super.key});

  final String password;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _RequirementChip(
          label: l10n.minimumEight,
          done: AuthValidators.hasMinLength(password),
        ),
        _RequirementChip(
          label: l10n.oneLetter,
          done: AuthValidators.hasLetter(password),
        ),
        _RequirementChip(
          label: l10n.oneNumber,
          done: AuthValidators.hasNumber(password),
        ),
      ],
    );
  }
}

class _RequirementChip extends StatelessWidget {
  const _RequirementChip({required this.label, required this.done});

  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(done ? Icons.check_rounded : Icons.circle_outlined),
      label: Text(label),
      backgroundColor: done
          ? Theme.of(context).colorScheme.primaryContainer
          : Theme.of(context).colorScheme.surfaceContainerHighest,
    );
  }
}

class OtpInput extends StatelessWidget {
  const OtpInput({
    required this.controller,
    required this.onChanged,
    this.errorText,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: true,
      keyboardType: TextInputType.number,
      maxLength: 8,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineSmall,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: onChanged,
      decoration: InputDecoration(
        counterText: '',
        hintText: '••••••',
        errorText: errorText,
        prefixIcon: const Icon(Icons.pin_rounded),
      ),
    );
  }
}

class AuthMessage extends StatelessWidget {
  const AuthMessage({this.errorCode, this.successCode, super.key});

  final String? errorCode;
  final String? successCode;

  @override
  Widget build(BuildContext context) {
    final text = errorCode != null
        ? authErrorText(context, errorCode!)
        : successCode != null
        ? authSuccessText(context, successCode!)
        : null;
    if (text == null) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: errorCode != null ? scheme.error : scheme.primary,
          ),
        ),
      ),
    );
  }
}

String authErrorText(BuildContext context, String code) {
  final l10n = context.l10n;
  final lang = Localizations.localeOf(context).languageCode;
  return switch (code) {
    'invalidCredentials' => l10n.invalidCredentials,
    'invalidOtp' => l10n.invalidOtp,
    'resetExpired' => l10n.resetExpired,
    'invalidEmail' => l10n.invalidEmail,
    'invalidMobile' => l10n.invalidMobile,
    'weakPassword' => l10n.weakPassword,
    'passwordMismatch' => l10n.passwordMismatch,
    'termsRequired' => l10n.termsRequired,
    'privacyRequired' => l10n.privacyRequired,
    'networkUnavailable' => switch (lang) {
      'gu' => 'ઇન્ટરનેટ કનેક્શન ઉપલબ્ધ નથી.',
      'hi' => 'इंटरनेट कनेक्शन उपलब्ध नहीं है।',
      _ => 'Network unavailable. Check your internet connection.',
    },
    'emailConfirmationRequired' => switch (lang) {
      'gu' => 'કૃપા કરીને તમારા ઈમેલ પર આવેલ લિંક દ્વારા ખાતું કન્ફર્મ કરો.',
      'hi' => 'कृपया अपने ईमेल में आए लिंक से खाता कन्फर्म करें।',
      _ => 'Please confirm your email link before logging in.',
    },
    'emailRequiredForCloudSignup' => switch (lang) {
      'gu' => 'ક્લાઉડ ખાતા માટે કૃપા કરીને ઈમેલ સરનામું દાખલ કરો.',
      'hi' => 'क्लाउड खाते के लिए कृपया ईमेल पता दर्ज करें।',
      _ => 'Please enter an email address for cloud account verification.',
    },
    'rateLimited' => switch (lang) {
      'gu' =>
        'ઘણા બધા પ્રયાસો થયા છે. થોડી વાર પછી ફરી પ્રયાસ કરો (અથવા Custom SMTP સેટ કરો).',
      'hi' =>
        'बहुत अधिक प्रयास हुए हैं। थोड़ी देर बाद फिर प्रयास करें (या Custom SMTP सेट करें)।',
      _ =>
        'Too many email/auth attempts. Wait a few minutes or configure Custom SMTP.',
    },
    'databasePermissionError' => switch (lang) {
      'gu' =>
        'ડેટાબેઝ પરમિશન બાકી છે. Supabase SQL Editor માં patch SQL ચલાવો.',
      'hi' =>
        'डेटाबेस अनुमति बाकी है। Supabase SQL Editor में patch SQL चलाएँ।',
      _ => 'Database permission missing. Run the latest patch SQL in Supabase.',
    },
    'userExists' => switch (lang) {
      'gu' => 'આ ઈમેલ અથવા મોબાઇલથી ખાતું પહેલેથી જ છે.',
      'hi' => 'इस ईमेल या मोबाइल से खाता पहले से मौजूद है।',
      _ => 'An account already exists with this email or mobile.',
    },
    'accountSuspended' => switch (lang) {
      'gu' => 'આ ખાતું હાલ સસ્પેન્ડ છે.',
      'hi' => 'यह खाता अभी निलंबित है।',
      _ => 'This account is currently suspended.',
    },
    'otpUnavailable' => switch (lang) {
      'gu' => 'મોબાઇલ OTP સેવા હાલ ઉપલબ્ધ નથી. કૃપા કરીને ઈમેલ વિકલ્પ વાપરો.',
      'hi' => 'मोबाइल OTP अभी उपलब्ध नहीं है। कृपया ईमेल विकल्प का उपयोग करें।',
      _ => 'Mobile OTP is not configured. Please use email recovery.',
    },
    _ => l10n.genericError,
  };
}

String authSuccessText(BuildContext context, String code) {
  final l10n = context.l10n;
  final lang = Localizations.localeOf(context).languageCode;
  return switch (code) {
    'otpReady' => l10n.otpReady,
    'resetReady' => l10n.resetReady,
    'otpVerified' => l10n.otpVerified,
    'passwordUpdated' => l10n.passwordSaved,
    'confirmEmailSent' => switch (lang) {
      'gu' =>
        'ખાતું બની ગયું છે! તમારા ઈમેલમાં આવેલો OTP કોડ દાખલ કરો (અથવા લિંક ખોલી Login કરો).',
      'hi' =>
        'खाता बन गया है! अपने ईमेल में आया OTP कोड दर्ज करें (या लिंक से सत्यापित कर Login करें)।',
      _ =>
        'Account created! Enter the OTP from your email (or confirm the email link and Login).',
    },
    _ => l10n.success,
  };
}

Future<void> showLoginRequiredSheet(BuildContext context) {
  final l10n = context.l10n;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.loginRequired,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(l10n.createAccountToContinue),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  context.go('/auth/login');
                },
                child: Text(l10n.login),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  context.go('/auth/register');
                },
                child: Text(l10n.createAccount),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.notNow),
              ),
            ],
          ),
        ),
      );
    },
  );
}
