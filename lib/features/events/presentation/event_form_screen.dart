import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/localization_extensions.dart';
import '../../workspace/providers/workspace_controller.dart';
import '../../workspace/services/workspace_image_service.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../domain/event_models.dart';
import '../providers/event_controller.dart';
import 'widgets/event_widgets.dart';

/// Three-step event form. Also used to edit an existing event, in which case
/// [eventId] is set.
class EventFormScreen extends ConsumerStatefulWidget {
  const EventFormScreen({required this.workspaceId, this.eventId, super.key});

  final String workspaceId;
  final String? eventId;

  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _venueController = TextEditingController();
  final _addressController = TextEditingController();
  final _linkController = TextEditingController();
  final _capacityController = TextEditingController();

  var _step = 0;
  var _loaded = false;
  var _saving = false;

  var _type = WorkspaceEventType.satsang;
  String? _imagePath;
  late DateTime _date;
  late TimeOfDay _startTime;
  TimeOfDay? _endTime;
  var _registrationEnabled = true;
  var _familyRegistrationEnabled = false;
  var _attendanceEnabled = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _date = DateTime(now.year, now.month, now.day);
    _startTime = const TimeOfDay(hour: 18, minute: 0);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _venueController.dispose();
    _addressController.dispose();
    _linkController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  void _loadExisting() {
    if (_loaded) return;
    _loaded = true;
    final eventId = widget.eventId;
    final event = eventId == null
        ? null
        : ref.read(eventControllerProvider).byId(eventId);
    if (event == null) return;
    _titleController.text = event.title;
    _descriptionController.text = event.shortDescription ?? '';
    _venueController.text = event.venueName;
    _addressController.text = event.address ?? '';
    _linkController.text = event.onlineLink ?? '';
    _capacityController.text = event.capacity?.toString() ?? '';
    _type = event.type;
    _imagePath = event.imagePath;
    _date = DateTime(
      event.startDateTime.year,
      event.startDateTime.month,
      event.startDateTime.day,
    );
    _startTime = TimeOfDay.fromDateTime(event.startDateTime);
    _endTime = event.endDateTime == null
        ? null
        : TimeOfDay.fromDateTime(event.endDateTime!);
    _registrationEnabled = event.registrationEnabled;
    _familyRegistrationEnabled = event.familyRegistrationEnabled;
    _attendanceEnabled = event.attendanceEnabled;
  }

  DateTime get _startDateTime => DateTime(
    _date.year,
    _date.month,
    _date.day,
    _startTime.hour,
    _startTime.minute,
  );

  DateTime? get _endDateTime {
    final end = _endTime;
    if (end == null) return null;
    return DateTime(_date.year, _date.month, _date.day, end.hour, end.minute);
  }

  bool get _datesValid {
    final end = _endDateTime;
    return end == null || !end.isBefore(_startDateTime);
  }

  bool get _canSave =>
      _titleController.text.trim().isNotEmpty &&
      (_type == WorkspaceEventType.online ||
          _venueController.text.trim().isNotEmpty) &&
      _datesValid;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final workspace = ref.watch(
      workspaceControllerProvider.select(
        (state) => state.byId(widget.workspaceId),
      ),
    );
    final access = ref.watch(workspaceAccessProvider(widget.workspaceId));
    if (workspace == null || !access.can(WorkspacePermission.manageEvents)) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    _loadExisting();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.createEvent),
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
                  0 => _basicStep(),
                  1 => _timePlaceStep(),
                  _ => _settingsStep(),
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

  List<Widget> _basicStep() {
    final l10n = context.l10n;
    return [
      TextField(
        controller: _titleController,
        textCapitalization: TextCapitalization.words,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: l10n.eventName,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      Text(l10n.eventType, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final type in WorkspaceEventType.values)
            ChoiceChip(
              avatar: Icon(eventTypeIcon(type), size: 16),
              label: Text(eventTypeLabel(l10n, type)),
              selected: _type == type,
              onSelected: (_) => setState(() => _type = type),
            ),
        ],
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _descriptionController,
        maxLength: 150,
        maxLines: 2,
        decoration: InputDecoration(
          labelText: l10n.description,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 4),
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

  List<Widget> _timePlaceStep() {
    final l10n = context.l10n;
    return [
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event_rounded),
              label: Text('${l10n.date}\n${formatEventDate(_date)}'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _pickTime(isStart: true),
              icon: const Icon(Icons.schedule_rounded),
              label: Text('${l10n.time}\n${_startTime.format(context)}'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () => _pickTime(isStart: false),
        icon: const Icon(Icons.schedule_outlined),
        label: Text(
          _endTime == null
              ? l10n.endDate
              : '${l10n.endDate}: ${_endTime!.format(context)}',
        ),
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
      if (_type != WorkspaceEventType.online) ...[
        TextField(
          controller: _venueController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: l10n.venue,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _addressController,
          decoration: InputDecoration(
            labelText: l10n.address,
            border: const OutlineInputBorder(),
          ),
        ),
      ] else
        TextField(
          controller: _linkController,
          decoration: InputDecoration(
            labelText: l10n.onlineEvent,
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.link_rounded),
          ),
        ),
    ];
  }

  List<Widget> _settingsStep() {
    final l10n = context.l10n;
    return [
      _switch(l10n.register, _registrationEnabled, (value) {
        setState(() => _registrationEnabled = value);
      }),
      TextField(
        controller: _capacityController,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: l10n.capacity,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 10),
      _switch(l10n.family, _familyRegistrationEnabled, (value) {
        setState(() => _familyRegistrationEnabled = value);
      }),
      _switch(l10n.attendance, _attendanceEnabled, (value) {
        setState(() => _attendanceEnabled = value);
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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (isStart ? _startTime : _endTime) ?? _startTime,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  Future<void> _pickImage() async {
    final path = await ref
        .read(workspaceImageServiceProvider)
        .pick(ImageSource.gallery, 'event');
    if (path != null && mounted) setState(() => _imagePath = path);
  }

  Future<void> _save({required bool publish}) async {
    if (_saving || !_canSave) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final access = ref.read(workspaceAccessProvider(widget.workspaceId));
    setState(() => _saving = true);

    final capacity = int.tryParse(_capacityController.text.trim());
    final event = ref
        .read(eventControllerProvider.notifier)
        .saveEvent(
          EventDraftInput(
            title: _titleController.text,
            shortDescription: _descriptionController.text,
            type: _type,
            imagePath: _imagePath,
            startDateTime: _startDateTime,
            endDateTime: _endDateTime,
            venueName: _venueController.text,
            address: _addressController.text,
            onlineLink: _linkController.text,
            capacity: capacity != null && capacity > 0 ? capacity : null,
            registrationEnabled: _registrationEnabled,
            familyRegistrationEnabled: _familyRegistrationEnabled,
            attendanceEnabled: _attendanceEnabled,
          ),
          workspaceId: widget.workspaceId,
          actor: access,
          publish: publish,
          eventId: widget.eventId,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (event == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.enterValidDetails)));
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(publish ? l10n.publish : l10n.draftSaved)),
    );
    navigator.pop();
  }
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
