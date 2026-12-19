import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/jap_models.dart';
import '../providers/mala_controller.dart';
import '../services/mala_tts_service.dart';

class JapLibrarySheet extends ConsumerWidget {
  const JapLibrarySheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(malaControllerProvider);
    final l10n = context.l10n;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.selectMantra,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: l10n.addJap,
                  onPressed: () => _openForm(context, ref),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final jap in session.allJaps)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        session.selectedJapId == jap.id
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                      ),
                      title: Text(jap.name),
                      subtitle: Text(
                        '${jap.beadTarget} ${l10n.beads}',
                        maxLines: 1,
                      ),
                      trailing: jap.isCustom
                          ? PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _openForm(context, ref, jap);
                                }
                                if (value == 'delete') {
                                  ref
                                      .read(malaControllerProvider.notifier)
                                      .deleteCustomJap(jap.id);
                                }
                              },
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text(l10n.editJap),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(l10n.deleteJap),
                                ),
                              ],
                            )
                          : null,
                      onTap: () => _selectJap(context, ref, jap),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectJap(
    BuildContext context,
    WidgetRef ref,
    JapDefinition jap,
  ) async {
    final session = ref.read(malaControllerProvider);
    if (session.selectedJapId == jap.id) {
      Navigator.of(context).pop();
      return;
    }
    var change = true;
    if (session.currentBead > 0 || session.totalJap > 0) {
      change =
          await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Text(context.l10n.changeJapQuestion),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(context.l10n.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(context.l10n.change),
                ),
              ],
            ),
          ) ??
          false;
    }
    if (change && context.mounted) {
      ref.read(malaControllerProvider.notifier).selectJap(jap.id);
      Navigator.of(context).pop();
    }
  }

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, [
    JapDefinition? jap,
  ]) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CustomJapFormSheet(existing: jap),
    );
  }
}

class CustomJapFormSheet extends ConsumerStatefulWidget {
  const CustomJapFormSheet({this.existing, super.key});
  final JapDefinition? existing;

  @override
  ConsumerState<CustomJapFormSheet> createState() => _CustomJapFormSheetState();
}

class _CustomJapFormSheetState extends ConsumerState<CustomJapFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _mantra;
  late final TextEditingController _customCount;
  late int _beads;
  late bool _voiceEnabled;
  late VoiceLanguage _language;
  late double _speed;
  late double _volume;
  late bool _vibration;
  late SpeakInterval _speakEvery;
  String? _voiceId;

  @override
  void initState() {
    super.initState();
    final jap = widget.existing;
    _name = TextEditingController(text: jap?.name ?? '');
    _mantra = TextEditingController(text: jap?.mantraText ?? '');
    _beads = jap?.beadTarget ?? 108;
    _customCount = TextEditingController(
      text: const [27, 54, 108].contains(_beads) ? '' : '$_beads',
    );
    _voiceEnabled = jap?.voiceEnabled ?? true;
    _language = jap?.voiceLanguage ?? VoiceLanguage.hindi;
    _speed = jap?.voiceSpeed ?? 0.45;
    _volume = jap?.volume ?? 1;
    _vibration = jap?.vibrationEnabled ?? true;
    _speakEvery = jap?.speakInterval ?? SpeakInterval.everyBead;
    _voiceId = jap?.voiceId;
  }

  @override
  void dispose() {
    _name.dispose();
    _mantra.dispose();
    _customCount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? l10n.addJap : l10n.editJap,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _name,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.spa_rounded),
                      labelText: l10n.japName,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _mantra,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.text_fields_rounded),
                      labelText: l10n.mantraText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: [
                const ButtonSegment(value: 27, label: Text('27')),
                const ButtonSegment(value: 54, label: Text('54')),
                const ButtonSegment(value: 108, label: Text('108')),
                ButtonSegment(
                  value: -1,
                  icon: const Icon(Icons.edit_rounded),
                  tooltip: l10n.customJap,
                ),
              ],
              selected: {
                const [27, 54, 108].contains(_beads) ? _beads : -1,
              },
              onSelectionChanged: (value) =>
                  setState(() => _beads = value.first),
            ),
            if (_beads == -1) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _customCount,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.beadCount,
                  prefixIcon: const Icon(Icons.numbers_rounded),
                ),
              ),
            ],
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.record_voice_over_rounded),
              title: Text(l10n.voice),
              value: _voiceEnabled,
              onChanged: (value) => setState(() => _voiceEnabled = value),
            ),
            if (_voiceEnabled) ...[
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<VoiceLanguage>(
                      initialValue: _language,
                      decoration: InputDecoration(labelText: l10n.language),
                      items: VoiceLanguage.values
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(_languageLabel(l10n, item)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() {
                        _language = value!;
                        _voiceId = null;
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _VoicePicker(
                      language: _language,
                      value: _voiceId,
                      onChanged: (value) => setState(() => _voiceId = value),
                    ),
                  ),
                ],
              ),
              _SliderRow(
                icon: Icons.speed_rounded,
                label: l10n.speed,
                value: _speed,
                min: 0.2,
                max: 0.7,
                onChanged: (value) => setState(() => _speed = value),
              ),
              _SliderRow(
                icon: Icons.volume_up_rounded,
                label: l10n.volume,
                value: _volume,
                min: 0,
                max: 1,
                onChanged: (value) => setState(() => _volume = value),
              ),
              DropdownButtonFormField<SpeakInterval>(
                initialValue: _speakEvery,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.repeat_rounded),
                  labelText: l10n.speakEvery,
                ),
                items: SpeakInterval.values
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(_speakLabel(l10n, item)),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _speakEvery = value!),
              ),
            ],
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.vibration_rounded),
              title: Text(l10n.vibration),
              value: _vibration,
              onChanged: (value) => setState(() => _vibration = value),
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: () => _save(false),
                    child: Text(l10n.save),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _save(true),
                    child: Text(l10n.startJap),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _save(bool start) {
    final name = _name.text.trim();
    final mantra = _mantra.text.trim();
    final target = _beads == -1
        ? int.tryParse(_customCount.text.trim())
        : _beads;
    if (name.isEmpty ||
        mantra.isEmpty ||
        target == null ||
        target <= 0 ||
        target > 10000) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.enterValidDetails)));
      return;
    }
    final jap = JapDefinition(
      id: widget.existing?.id ?? '',
      name: name,
      mantraText: mantra,
      beadTarget: target,
      voiceLanguage: _language,
      isCustom: true,
      voiceEnabled: _voiceEnabled,
      voiceId: _voiceId,
      voiceSpeed: _speed,
      volume: _volume,
      speakInterval: _speakEvery,
      vibrationEnabled: _vibration,
    );
    ref.read(malaControllerProvider.notifier).saveCustomJap(jap, select: start);
    Navigator.of(context).pop();
  }
}

class _VoicePicker extends ConsumerWidget {
  const _VoicePicker({
    required this.language,
    required this.value,
    required this.onChanged,
  });
  final VoiceLanguage language;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<TtsVoiceOption>>(
      future: ref.read(malaTtsServiceProvider).voicesFor(language),
      builder: (context, snapshot) {
        final voices = snapshot.data ?? const <TtsVoiceOption>[];
        final validValue = voices.any((voice) => voice.name == value)
            ? value
            : null;
        return DropdownButtonFormField<String?>(
          initialValue: validValue,
          decoration: InputDecoration(labelText: context.l10n.voice),
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text(context.l10n.deviceDefault),
            ),
            ...voices.map(
              (voice) => DropdownMenuItem<String?>(
                value: voice.name,
                child: Text(voice.name, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: onChanged,
        );
      },
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });
  final IconData icon;
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon),
      const SizedBox(width: 8),
      SizedBox(width: 62, child: Text(label)),
      Expanded(
        child: Slider(value: value, min: min, max: max, onChanged: onChanged),
      ),
    ],
  );
}

String _languageLabel(dynamic l10n, VoiceLanguage value) => switch (value) {
  VoiceLanguage.hindi => l10n.hindi,
  VoiceLanguage.gujarati => l10n.gujarati,
  VoiceLanguage.english => l10n.english,
};

String _speakLabel(dynamic l10n, SpeakInterval value) => switch (value) {
  SpeakInterval.everyBead => l10n.everyBead,
  SpeakInterval.every5 => l10n.every5,
  SpeakInterval.every10 => l10n.every10,
  SpeakInterval.completeOnly => l10n.completeOnly,
};
