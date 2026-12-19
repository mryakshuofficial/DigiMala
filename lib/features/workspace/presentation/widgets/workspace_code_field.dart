import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Digits only, regardless of how the user typed or pasted the code.
String workspaceCodeDigits(String raw) => raw.replaceAll(RegExp(r'\D'), '');

/// True once the field holds a complete 16 digit workspace code.
bool isCompleteWorkspaceCode(String raw) =>
    workspaceCodeDigits(raw).length == 16;

/// Reusable 16 digit workspace code input shown as four groups of four.
///
/// Accepts `1234567890123456` and `1234 5678 9012 3456`; only digits are ever
/// stored. Grouping spaces are added while typing and pasting.
class WorkspaceCodeField extends StatelessWidget {
  const WorkspaceCodeField({
    required this.controller,
    this.focusNode,
    this.labelText,
    this.errorText,
    this.enabled = true,
    this.autofocus = false,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? labelText;
  final String? errorText;
  final bool enabled;
  final bool autofocus;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    // The clear button tracks the controller so the field stays correct even
    // when the parent does not rebuild on every keystroke.
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => _buildField(context, value.text.isEmpty),
    );
  }

  Widget _buildField(BuildContext context, bool isEmpty) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      autofocus: autofocus,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(letterSpacing: 2.5),
      inputFormatters: const [_GroupedCodeFormatter()],
      onSubmitted: (_) => onSubmitted?.call(),
      decoration: InputDecoration(
        labelText: labelText,
        hintText: '0000 0000 0000 0000',
        errorText: errorText,
        border: const OutlineInputBorder(),
        prefixIcon: const Icon(Icons.pin_outlined),
        suffixIcon: isEmpty
            ? null
            : IconButton(
                tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                icon: const Icon(Icons.clear_rounded),
                onPressed: enabled ? controller.clear : null,
              ),
      ),
    );
  }
}

class _GroupedCodeFormatter extends TextInputFormatter {
  const _GroupedCodeFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = workspaceCodeDigits(newValue.text);
    final capped = digits.length > 16 ? digits.substring(0, 16) : digits;
    final digitsBeforeCursor = workspaceCodeDigits(
      newValue.text.substring(
        0,
        newValue.selection.end.clamp(0, newValue.text.length),
      ),
    ).length;

    final buffer = StringBuffer();
    for (var index = 0; index < capped.length; index++) {
      if (index > 0 && index % 4 == 0) buffer.write(' ');
      buffer.write(capped[index]);
    }
    final text = buffer.toString();
    final cursor = digitsBeforeCursor == 0
        ? 0
        : (digitsBeforeCursor + (digitsBeforeCursor - 1) ~/ 4).clamp(
            0,
            text.length,
          );
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}
