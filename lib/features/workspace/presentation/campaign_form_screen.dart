import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/localization_extensions.dart';
import '../../mala/domain/jap_models.dart';
import '../../mala/providers/mala_controller.dart';
import '../domain/campaign_models.dart';
import '../providers/campaign_controller.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';
import '../providers/workspace_dashboard_controller.dart';
import '../services/workspace_image_service.dart';
import 'our_dashboard_view.dart';
import 'widgets/campaign_widgets.dart';

/// Three-step campaign form. Also used to edit an existing campaign, in which
/// case [campaignId] is set.
class CampaignFormScreen extends ConsumerStatefulWidget {
  const CampaignFormScreen({
    required this.workspaceId,
    this.campaignId,
    super.key,
  });

  final String workspaceId;
  final String? campaignId;

  @override
  ConsumerState<CampaignFormScreen> createState() => _CampaignFormScreenState();
}

class _CampaignFormScreenState extends ConsumerState<CampaignFormScreen> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  var _step = 0;
  var _loaded = false;
  var _saving = false;

  JapDefinition? _jap;
  String? _imagePath;
  late DateTime _startAt;
  late DateTime _endAt;
  var _groupTarget = workspaceTargetPresets.first;
  int? _individualTarget;
  var _beadTarget = 108;
  var _contributionType = CampaignContributionType.anyJap;
  var _publicProgress = true;
  var _leaderboardEnabled = true;
  var _anonymousAllowed = true;
  var _autoCountEnabled = true;
  var _approvalRequired = false;
  var _manualEntryAllowed = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startAt = startOfDay(now);
    _endAt = startOfDay(now.add(const Duration(days: 30)));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _loadExisting() {
    if (_loaded) return;
    _loaded = true;
    final japs = ref.read(malaControllerProvider).allJaps;
    final campaign = widget.campaignId == null
        ? null
        : ref.read(campaignControllerProvider).byId(widget.campaignId);
    if (campaign == null) {
      _jap = japs.isEmpty ? JapDefinition.builtIns.first : japs.first;
      _beadTarget = _jap!.beadTarget;
      return;
    }
    _nameController.text = campaign.name;
    _descriptionController.text = campaign.description ?? '';
    _imagePath = campaign.imagePath;
    _startAt = campaign.startAt;
    _endAt = campaign.endAt;
    _groupTarget = campaign.groupTarget;
    _individualTarget = campaign.individualTarget;
    _beadTarget = campaign.beadTarget;
    _contributionType = campaign.contributionType;
    _publicProgress = campaign.publicProgress;
    _leaderboardEnabled = campaign.leaderboardEnabled;
    _anonymousAllowed = campaign.anonymousAllowed;
    _autoCountEnabled = campaign.autoCountEnabled;
    _approvalRequired = campaign.approvalRequired;
    _manualEntryAllowed = campaign.manualEntryAllowed;
    _jap = japs
        .where((item) => item.id == campaign.japId)
        .firstOrNullOrBuiltIn(
          campaign.japId,
          campaign.japName,
          campaign.mantraText,
          campaign.beadTarget,
        );
  }

  bool get _datesValid => !endOfDay(_endAt).isBefore(startOfDay(_startAt));
  bool get _canSave =>
      _nameController.text.trim().isNotEmpty && _datesValid && _jap != null;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final workspace = ref.watch(
      workspaceControllerProvider.select(
        (state) => state.byId(widget.workspaceId),
      ),
    );
    final canManage = canManageWorkspace(
      ref.watch(workspaceViewerRoleProvider(widget.workspaceId)),
    );
    if (workspace == null || !canManage) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    _loadExisting();
    final japs = ref.watch(malaControllerProvider).allJaps;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.createCampaign),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(30),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${_step + 1}/3 · ${_stepLabel(l10n)}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                children: switch (_step) {
                  0 => _basicStep(japs),
                  1 => _targetStep(),
                  _ => _optionsStep(),
                },
              ),
            ),
            _Footer(
              step: _step,
              canSave: _canSave && !_saving,
              onBack: () => setState(() => _step -= 1),
              onNext: () => setState(() => _step += 1),
              onSaveDraft: () => _save(publish: false),
              onPublish: () => _save(publish: true),
            ),
          ],
        ),
      ),
    );
  }

  String _stepLabel(AppLocalizations l10n) => switch (_step) {
    0 => l10n.basic,
    1 => l10n.targetStep,
    _ => l10n.options,
  };

  List<Widget> _basicStep(List<JapDefinition> japs) {
    final l10n = context.l10n;
    return [
      TextField(
        controller: _nameController,
        textCapitalization: TextCapitalization.words,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: l10n.campaignName,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _descriptionController,
        maxLength: 120,
        maxLines: 2,
        decoration: InputDecoration(
          labelText: l10n.description,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 4),
      Text(l10n.mantra, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final jap in japs)
            ChoiceChip(
              label: Text(jap.name),
              selected: _jap?.id == jap.id,
              onSelected: (_) => setState(() {
                _jap = jap;
                _beadTarget = jap.beadTarget;
              }),
            ),
        ],
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _pickDate(isStart: true),
              icon: const Icon(Icons.event_rounded),
              label: Text('${l10n.startDate}\n${shortDateOf(_startAt)}'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _pickDate(isStart: false),
              icon: const Icon(Icons.event_available_rounded),
              label: Text('${l10n.endDate}\n${shortDateOf(_endAt)}'),
            ),
          ),
        ],
      ),
      if (!_datesValid)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            l10n.invalidDateRange,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 14),
      Row(
        children: [
          if (_imagePath != null && File(_imagePath!).existsSync()) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(_imagePath!),
                width: 56,
                height: 56,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.image_outlined),
              label: Text(l10n.gallery),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _targetStep() {
    final l10n = context.l10n;
    return [
      Card(
        child: ListTile(
          leading: const Icon(Icons.flag_rounded),
          title: Text(l10n.groupGoal),
          subtitle: Text(formatCount(_groupTarget)),
          trailing: const Icon(Icons.edit_rounded),
          onTap: () async {
            final value = await showTargetSheet(context, _groupTarget);
            if (value != null) setState(() => _groupTarget = value);
          },
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.person_outline_rounded),
          title: Text(l10n.individualGoal),
          subtitle: Text(
            _individualTarget == null ? '-' : formatCount(_individualTarget!),
          ),
          trailing: const Icon(Icons.edit_rounded),
          onTap: () async {
            final value = await showTargetSheet(
              context,
              _individualTarget ?? 1080,
            );
            if (value != null) setState(() => _individualTarget = value);
          },
        ),
      ),
      const SizedBox(height: 10),
      Text(l10n.beadCount, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        children: [
          for (final value in [27, 54, 108, 1008])
            ChoiceChip(
              label: Text('$value'),
              selected: _beadTarget == value,
              onSelected: (_) => setState(() => _beadTarget = value),
            ),
        ],
      ),
      const SizedBox(height: 16),
      Text(l10n.contribution, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 6),
      for (final type in CampaignContributionType.values)
        RadioTile<CampaignContributionType>(
          label: contributionTypeLabel(l10n, type),
          value: type,
          selected: _contributionType,
          onTap: (value) => setState(() => _contributionType = value),
        ),
    ];
  }

  List<Widget> _optionsStep() {
    final l10n = context.l10n;
    return [
      _switch(l10n.publicProgress, _publicProgress, (value) {
        setState(() => _publicProgress = value);
      }),
      _switch(l10n.showLeaderboard, _leaderboardEnabled, (value) {
        setState(() => _leaderboardEnabled = value);
      }),
      _switch(l10n.allowAnonymous, _anonymousAllowed, (value) {
        setState(() => _anonymousAllowed = value);
      }),
      _switch(l10n.autoCountSessions, _autoCountEnabled, (value) {
        setState(() => _autoCountEnabled = value);
      }),
      _switch(l10n.approvalRequired, _approvalRequired, (value) {
        setState(() => _approvalRequired = value);
      }),
      _switch(l10n.manualEntry, _manualEntryAllowed, (value) {
        setState(() => _manualEntryAllowed = value);
      }),
    ];
  }

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) =>
      Card(
        child: SwitchListTile(
          title: Text(label),
          value: value,
          onChanged: onChanged,
        ),
      );

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart ? _startAt : _endAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startAt = startOfDay(picked);
        if (_endAt.isBefore(_startAt)) _endAt = _startAt;
      } else {
        _endAt = startOfDay(picked);
      }
    });
  }

  Future<void> _pickImage() async {
    final path = await ref
        .read(workspaceImageServiceProvider)
        .pick(ImageSource.gallery, 'campaign');
    if (path != null && mounted) setState(() => _imagePath = path);
  }

  Future<void> _save({required bool publish}) async {
    if (_saving || !_canSave) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final identity = ref.read(currentMemberIdentityProvider);
    final workspace = ref
        .read(workspaceControllerProvider)
        .byId(widget.workspaceId);
    final createdBy = identity?.userId ?? workspace?.ownerId ?? 'local-owner';
    setState(() => _saving = true);

    final campaign = ref
        .read(campaignControllerProvider.notifier)
        .saveCampaign(
          CampaignDraftInput(
            name: _nameController.text,
            description: _descriptionController.text,
            imagePath: _imagePath,
            japId: _jap!.id,
            japName: _jap!.name,
            mantraText: _jap!.mantraText,
            beadTarget: _beadTarget,
            groupTarget: _groupTarget,
            individualTarget: _individualTarget,
            startAt: _startAt,
            endAt: _endAt,
            contributionType: _contributionType,
            publicProgress: _publicProgress,
            leaderboardEnabled: _leaderboardEnabled,
            anonymousAllowed: _anonymousAllowed,
            autoCountEnabled: _autoCountEnabled,
            approvalRequired: _approvalRequired,
            manualEntryAllowed: _manualEntryAllowed,
          ),
          workspaceId: widget.workspaceId,
          createdBy: createdBy,
          publish: publish,
          campaignId: widget.campaignId,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (campaign == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.enterValidDetails)));
      return;
    }
    if (widget.campaignId == null) {
      ref
          .read(workspaceDashboardControllerProvider.notifier)
          .logActivity(
            workspaceId: widget.workspaceId,
            type: WorkspaceActivityType.campaignCreated,
            title: campaign.name,
          );
    }
    messenger.showSnackBar(
      SnackBar(content: Text(publish ? l10n.publish : l10n.draftSaved)),
    );
    navigator.pop();
  }
}

/// Simple selectable row used instead of the deprecated radio tiles.
class RadioTile<T> extends StatelessWidget {
  const RadioTile({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final T value;
  final T selected;
  final ValueChanged<T> onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(label),
      trailing: value == selected
          ? const Icon(Icons.check_circle_rounded)
          : const Icon(Icons.circle_outlined),
      onTap: () => onTap(value),
    ),
  );
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.step,
    required this.canSave,
    required this.onBack,
    required this.onNext,
    required this.onSaveDraft,
    required this.onPublish,
  });

  final int step;
  final bool canSave;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSaveDraft;
  final VoidCallback onPublish;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: Row(
        children: [
          if (step > 0)
            Expanded(
              child: OutlinedButton(onPressed: onBack, child: Text(l10n.back)),
            ),
          if (step > 0) const SizedBox(width: 10),
          if (step < 2)
            Expanded(
              flex: 2,
              child: FilledButton(onPressed: onNext, child: Text(l10n.next)),
            )
          else ...[
            Expanded(
              child: OutlinedButton(
                onPressed: canSave ? onSaveDraft : null,
                child: Text(l10n.saveDraft),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: canSave ? onPublish : null,
                child: Text(l10n.publish),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String shortDateOf(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}';

extension _FirstJapOrFallback on Iterable<JapDefinition> {
  /// The stored jap if it still exists, otherwise a stand-in built from the
  /// campaign's own snapshot so an edited campaign never loses its mantra.
  JapDefinition firstOrNullOrBuiltIn(
    String id,
    String name,
    String mantraText,
    int beadTarget,
  ) {
    for (final item in this) {
      return item;
    }
    return JapDefinition(
      id: id,
      name: name,
      mantraText: mantraText,
      beadTarget: beadTarget,
      voiceLanguage: VoiceLanguage.hindi,
      isCustom: true,
    );
  }
}
