import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/theme/app_theme_config.dart';
import '../../../design_system/theme/theme_controller.dart';
import '../../../design_system/theme/theme_presets.dart';
import '../../../design_system/widgets/theme_preview_card.dart';
import '../../../l10n/localization_extensions.dart';

class AppearanceScreen extends ConsumerStatefulWidget {
  const AppearanceScreen({super.key});

  @override
  ConsumerState<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends ConsumerState<AppearanceScreen> {
  final _hexController = TextEditingController();
  double _hue = 28;
  String? _hexError;

  static const _quickColors = [
    Color(0xFFE07A1F),
    Color(0xFF8F2432),
    Color(0xFFC25C8A),
    Color(0xFF3F7D4D),
    Color(0xFF2358A8),
    Color(0xFF7A4CC2),
  ];

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(themeControllerProvider);
    final controller = ref.read(themeControllerProvider.notifier);
    final theme = Theme.of(context);
    final sliderColor = HSVColor.fromAHSV(1, _hue, 0.72, 0.82).toColor();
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
        title: Text(l10n.appearance),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Text(l10n.themeMode, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(l10n.system),
                  icon: const Icon(Icons.brightness_auto_rounded),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text(l10n.light),
                  icon: const Icon(Icons.light_mode_rounded),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text(l10n.dark),
                  icon: const Icon(Icons.dark_mode_rounded),
                ),
              ],
              selected: {config.themeMode},
              onSelectionChanged: (selection) {
                controller.setThemeMode(selection.first);
              },
            ),
            const SizedBox(height: 24),
            Text(l10n.primaryColor, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            ...ThemePresets.presets.map(
              (preset) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PresetTile(
                  preset: preset,
                  selected: config.presetName == preset.presetName,
                  onTap: () => controller.applyPreset(preset),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(l10n.customColor, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final color in _quickColors)
                          _ColorSwatchButton(
                            color: color,
                            selected:
                                config.customSeedColor?.toARGB32() ==
                                color.toARGB32(),
                            semanticLabel: 'Choose ${_labelFor(color)}',
                            onTap: () => controller.setPrimary(color),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _ColorDot(color: sliderColor, size: 34),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Slider(
                            value: _hue,
                            min: 0,
                            max: 360,
                            divisions: 36,
                            label: '${l10n.hue} ${_hue.round()}',
                            activeColor: sliderColor,
                            onChanged: (value) => setState(() => _hue = value),
                            onChangeEnd: (value) => controller.setPrimary(
                              HSVColor.fromAHSV(1, value, 0.72, 0.82).toColor(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _hexController,
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[0-9a-fA-F#]'),
                        ),
                        LengthLimitingTextInputFormatter(9),
                      ],
                      decoration: InputDecoration(
                        labelText: l10n.hexColor,
                        hintText: '#E07A1F',
                        errorText: _hexError,
                        suffixIcon: IconButton(
                          tooltip: l10n.applyHexColor,
                          icon: const Icon(Icons.check_rounded),
                          onPressed: () => _applyHex(controller),
                        ),
                      ),
                      onSubmitted: (_) => _applyHex(controller),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.motion_photos_off_rounded),
                title: Text(l10n.reducedMotion),
                subtitle: Text(l10n.calmerTransitions),
                value: config.reducedMotion,
                onChanged: controller.setReducedMotion,
              ),
            ),
            const SizedBox(height: 20),
            const ThemePreviewCard(),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: controller.reset,
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(l10n.reset),
            ),
          ],
        ),
      ),
    );
  }

  String _labelFor(Color color) {
    final l10n = context.l10n;
    return switch (color.toARGB32()) {
      0xFFE07A1F => l10n.saffron,
      0xFF8F2432 => l10n.maroon,
      0xFFC25C8A => l10n.lotus,
      0xFF3F7D4D => l10n.forest,
      0xFF2358A8 => l10n.royalBlue,
      0xFF7A4CC2 => l10n.violet,
      _ => l10n.custom,
    };
  }

  void _applyHex(ThemeController controller) {
    final parsed = _parseHexColor(_hexController.text);
    if (parsed == null) {
      setState(() => _hexError = 'Use RGB or ARGB hex.');
      return;
    }

    setState(() => _hexError = null);
    controller.setPrimary(parsed);
  }

  Color? _parseHexColor(String value) {
    final normalized = value.replaceAll('#', '').trim();
    if (normalized.length != 6 && normalized.length != 8) {
      return null;
    }

    final parsed = int.tryParse(normalized, radix: 16);
    if (parsed == null) {
      return null;
    }

    return Color(normalized.length == 6 ? 0xFF000000 | parsed : parsed);
  }
}

class _PresetTile extends StatelessWidget {
  const _PresetTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AppThemeConfig preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ColorDot(color: preset.primary),
            _ColorDot(color: preset.secondary),
            _ColorDot(color: preset.tertiary),
          ],
        ),
        title: Text(_presetLabel(context, preset.presetName)),
        trailing: selected ? const Icon(Icons.check_circle_rounded) : null,
      ),
    );
  }

  String _presetLabel(BuildContext context, String name) {
    final l10n = context.l10n;
    return switch (name) {
      'Saffron' => l10n.saffron,
      'Maroon' => l10n.maroon,
      'Lotus' => l10n.lotus,
      'Forest' => l10n.forest,
      'Royal Blue' => l10n.royalBlue,
      'Violet' => l10n.violet,
      'Custom' => l10n.custom,
      _ => name,
    };
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.color, this.size = 16});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      margin: const EdgeInsets.only(right: 4),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _ColorSwatchButton extends StatelessWidget {
  const _ColorSwatchButton({
    required this.color,
    required this.selected,
    required this.semanticLabel,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outline,
              width: selected ? 3 : 1,
            ),
          ),
          child: selected
              ? Icon(Icons.check_rounded, color: scheme.onPrimary)
              : null,
        ),
      ),
    );
  }
}
