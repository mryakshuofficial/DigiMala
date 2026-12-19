import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../l10n/localization_extensions.dart';
import '../../auth/providers/auth_controller.dart';
import '../domain/workspace_models.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';
import '../services/workspace_image_service.dart';

class WorkspaceCreationScreen extends ConsumerStatefulWidget {
  const WorkspaceCreationScreen({super.key});

  @override
  ConsumerState<WorkspaceCreationScreen> createState() =>
      _WorkspaceCreationScreenState();
}

class _WorkspaceCreationScreenState
    extends ConsumerState<WorkspaceCreationScreen> {
  late WorkspaceDraft _draft;
  late final Map<String, TextEditingController> _fields;

  @override
  void initState() {
    super.initState();
    _draft =
        ref.read(workspaceControllerProvider).draft ?? const WorkspaceDraft();
    _fields = {
      'name': TextEditingController(text: _draft.name),
      'shortName': TextEditingController(text: _draft.shortName),
      'description': TextEditingController(text: _draft.description),
      'address': TextEditingController(text: _draft.address),
      'city': TextEditingController(text: _draft.city),
      'state': TextEditingController(text: _draft.state),
      'country': TextEditingController(text: _draft.country),
      'pincode': TextEditingController(text: _draft.pincode),
      'landmark': TextEditingController(text: _draft.landmark),
      'focus': TextEditingController(text: _draft.mainDeityOrFocus),
      'founder': TextEditingController(text: _draft.founderName),
      'leader': TextEditingController(text: _draft.leaderName),
      'year': TextEditingController(text: _draft.establishmentYear),
      'mobile': TextEditingController(text: _draft.contactMobile),
      'email': TextEditingController(text: _draft.email),
      'website': TextEditingController(text: _draft.website),
      'opening': TextEditingController(text: _draft.openingTime),
      'closing': TextEditingController(text: _draft.closingTime),
      'limit': TextEditingController(text: _draft.memberLimit),
    };
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: _handleBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(l10n.createWorkspace),
          actions: [
            TextButton(onPressed: _saveDraft, child: Text(l10n.saveDraft)),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          '${_draft.step + 1} / 5',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const Spacer(),
                        Text(_stepLabel(context, _draft.step)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (_draft.step + 1) / 5,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    child: KeyedSubtree(
                      key: ValueKey(_draft.step),
                      child: _stepContent(),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    if (_draft.step > 0) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _previous,
                          child: Text(l10n.back),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: _draft.step == 4 ? _create : _next,
                        child: Text(
                          _draft.step == 4
                              ? l10n.createWorkspace
                              : l10n.continueLabel,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepContent() => switch (_draft.step) {
    0 => _typeStep(),
    1 => _identityStep(),
    2 => _locationStep(),
    3 => _detailsStep(),
    _ => _joiningStep(),
  };

  Widget _typeStep() {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.workspaceType,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: WorkspaceType.values
              .map(
                (type) => ChoiceChip(
                  avatar: Icon(_typeIcon(type), size: 18),
                  label: Text(_typeLabel(context, type)),
                  selected: _draft.type == type,
                  onSelected: (_) =>
                      setState(() => _draft = _draft.copyWith(type: type)),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _fields['name'],
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.account_tree_rounded),
            labelText: l10n.workspaceName,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _fields['shortName'],
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.short_text_rounded),
            labelText: l10n.shortName,
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _draft.primaryLanguage,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.translate_rounded),
            labelText: l10n.primaryLanguage,
          ),
          items: [
            DropdownMenuItem(value: 'hi', child: Text(l10n.hindi)),
            DropdownMenuItem(value: 'gu', child: Text(l10n.gujarati)),
            DropdownMenuItem(value: 'en', child: Text(l10n.english)),
          ],
          onChanged: (value) =>
              setState(() => _draft = _draft.copyWith(primaryLanguage: value)),
        ),
      ],
    );
  }

  Widget _identityStep() {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ImageField(
          label: l10n.logo,
          path: _draft.logoPath,
          icon: Icons.account_circle_outlined,
          onPick: () => _pickImage('logo'),
          onRemove: () => _removeImage('logo'),
        ),
        const SizedBox(height: 10),
        _ImageField(
          label: l10n.coverImage,
          path: _draft.coverImagePath,
          icon: Icons.landscape_outlined,
          onPick: () => _pickImage('cover'),
          onRemove: () => _removeImage('cover'),
        ),
        const SizedBox(height: 10),
        _ImageField(
          label: l10n.entranceImage,
          path: _draft.entranceImagePath,
          icon: Icons.door_front_door_outlined,
          onPick: () => _pickImage('entrance'),
          onRemove: () => _removeImage('entrance'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _fields['description'],
          maxLength: 250,
          maxLines: 3,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.notes_rounded),
            labelText: l10n.description,
          ),
        ),
      ],
    );
  }

  Widget _locationStep() {
    final l10n = context.l10n;
    return Column(
      children: [
        _field('address', l10n.address, Icons.location_on_outlined),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _field('city', l10n.city, Icons.location_city_rounded),
            ),
            const SizedBox(width: 10),
            Expanded(child: _field('state', l10n.state, Icons.map_outlined)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _field('country', l10n.country, Icons.public_rounded),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field(
                'pincode',
                l10n.pincode,
                Icons.pin_drop_outlined,
                number: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _field('landmark', l10n.landmark, Icons.signpost_outlined),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.map_rounded),
            title: Text(l10n.mapLocation),
            subtitle: Text(l10n.addMapLater),
          ),
        ),
      ],
    );
  }

  Widget _detailsStep() {
    final l10n = context.l10n;
    return Column(
      children: [
        _field('focus', l10n.spiritualFocus, Icons.spa_outlined),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _field(
                'founder',
                l10n.founder,
                Icons.person_outline_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field(
                'leader',
                l10n.gadipati,
                Icons.self_improvement_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _field(
          'year',
          l10n.establishmentYear,
          Icons.calendar_month_outlined,
          number: true,
        ),
        const SizedBox(height: 10),
        _field('mobile', l10n.contact, Icons.phone_outlined, number: true),
        const SizedBox(height: 10),
        _field('email', l10n.emailOptional, Icons.email_outlined),
        const SizedBox(height: 10),
        _field('website', l10n.website, Icons.language_rounded),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _field(
                'opening',
                l10n.openingTime,
                Icons.schedule_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field(
                'closing',
                l10n.closingTime,
                Icons.schedule_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _joiningStep() {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.joiningSettings,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        SegmentedButton<WorkspaceJoiningMode>(
          segments: [
            ButtonSegment(
              value: WorkspaceJoiningMode.autoEntry,
              label: Text(l10n.autoEntry),
            ),
            ButtonSegment(
              value: WorkspaceJoiningMode.adminApproval,
              label: Text(l10n.adminApproval),
            ),
            ButtonSegment(
              value: WorkspaceJoiningMode.inviteOnly,
              label: Text(l10n.inviteOnly),
            ),
          ],
          selected: {_draft.joiningMode},
          onSelectionChanged: (value) => setState(
            () => _draft = _draft.copyWith(joiningMode: value.first),
          ),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.codeJoining),
          secondary: const Icon(Icons.pin_outlined),
          value: _draft.allowCodeJoin,
          onChanged: (value) =>
              setState(() => _draft = _draft.copyWith(allowCodeJoin: value)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.qrJoining),
          secondary: const Icon(Icons.qr_code_rounded),
          value: _draft.allowQrJoin,
          onChanged: (value) =>
              setState(() => _draft = _draft.copyWith(allowQrJoin: value)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.showMemberCount),
          secondary: const Icon(Icons.groups_outlined),
          value: _draft.showMemberCount,
          onChanged: (value) =>
              setState(() => _draft = _draft.copyWith(showMemberCount: value)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.showJapPublicly),
          secondary: const Icon(Icons.visibility_outlined),
          value: _draft.showJapCount,
          onChanged: (value) =>
              setState(() => _draft = _draft.copyWith(showJapCount: value)),
        ),
        _field(
          'limit',
          l10n.memberLimit,
          Icons.group_add_outlined,
          number: true,
        ),
      ],
    );
  }

  Widget _field(
    String key,
    String label,
    IconData icon, {
    bool number = false,
  }) => TextField(
    controller: _fields[key],
    keyboardType: number ? TextInputType.number : TextInputType.text,
    decoration: InputDecoration(prefixIcon: Icon(icon), labelText: label),
  );

  void _syncFields() {
    _draft = _draft.copyWith(
      name: _fields['name']!.text,
      shortName: _fields['shortName']!.text,
      description: _fields['description']!.text,
      address: _fields['address']!.text,
      city: _fields['city']!.text,
      state: _fields['state']!.text,
      country: _fields['country']!.text,
      pincode: _fields['pincode']!.text,
      landmark: _fields['landmark']!.text,
      mainDeityOrFocus: _fields['focus']!.text,
      founderName: _fields['founder']!.text,
      leaderName: _fields['leader']!.text,
      establishmentYear: _fields['year']!.text,
      contactMobile: _fields['mobile']!.text,
      email: _fields['email']!.text,
      website: _fields['website']!.text,
      openingTime: _fields['opening']!.text,
      closingTime: _fields['closing']!.text,
      memberLimit: _fields['limit']!.text,
    );
  }

  void _next() {
    _syncFields();
    if (_draft.step == 0 &&
        (_draft.type == null || _draft.name.trim().isEmpty)) {
      _message(context.l10n.requiredFields);
      return;
    }
    setState(() => _draft = _draft.copyWith(step: _draft.step + 1));
    ref.read(workspaceControllerProvider.notifier).updateDraft(_draft);
  }

  void _previous() {
    _syncFields();
    setState(() => _draft = _draft.copyWith(step: _draft.step - 1));
    ref.read(workspaceControllerProvider.notifier).updateDraft(_draft);
  }

  void _saveDraft() {
    _syncFields();
    ref.read(workspaceControllerProvider.notifier).updateDraft(_draft);
    _message(context.l10n.draftSaved);
  }

  void _create() {
    _syncFields();
    ref.read(workspaceControllerProvider.notifier).updateDraft(_draft);
    final session = ref.read(authControllerProvider).session;
    final user = session.user;
    final identity = ref.read(currentMemberIdentityProvider);
    final workspace = ref
        .read(workspaceControllerProvider.notifier)
        .createWorkspace(
          ownerId:
              identity?.userId ??
              user?.id ??
              user?.mobile ??
              'guest-local-owner',
          ownerName: user?.fullName ?? context.l10n.digiMalaUser,
        );
    if (workspace == null) {
      _message(context.l10n.requiredFields);
      return;
    }
    context.pushReplacement('/workspaces/success/${workspace.id}');
  }

  Future<void> _pickImage(String slot) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(context.l10n.gallery),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(context.l10n.camera),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final path = await ref
        .read(workspaceImageServiceProvider)
        .pick(source, slot);
    if (!mounted) return;
    if (path == null) {
      _message(context.l10n.imageUnavailable);
      return;
    }
    setState(() {
      _draft = switch (slot) {
        'logo' => _draft.copyWith(logoPath: path),
        'cover' => _draft.copyWith(coverImagePath: path),
        _ => _draft.copyWith(entranceImagePath: path),
      };
    });
    ref.read(workspaceControllerProvider.notifier).updateDraft(_draft);
  }

  void _removeImage(String slot) {
    setState(() {
      _draft = switch (slot) {
        'logo' => _draft.copyWith(clearLogoPath: true),
        'cover' => _draft.copyWith(clearCoverImagePath: true),
        _ => _draft.copyWith(clearEntranceImagePath: true),
      };
    });
    ref.read(workspaceControllerProvider.notifier).updateDraft(_draft);
  }

  Future<void> _handleBack() async {
    _syncFields();
    if (_draft.step > 0) {
      _previous();
      return;
    }
    if (!_draft.hasContent) {
      context.pop();
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.discardDraftQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.discard),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      ref.read(workspaceControllerProvider.notifier).clearDraft();
      context.pop();
    }
  }

  void _message(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
  );
}

class _ImageField extends StatelessWidget {
  const _ImageField({
    required this.label,
    required this.path,
    required this.icon,
    required this.onPick,
    required this.onRemove,
  });
  final String label;
  final String? path;
  final IconData icon;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final exists = path != null && File(path!).existsSync();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPick,
        child: SizedBox(
          height: 112,
          child: exists
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(path!), fit: BoxFit.cover),
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton.filledTonal(
                        onPressed: onRemove,
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    const SizedBox(width: 16),
                    CircleAvatar(child: Icon(icon)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const Icon(Icons.add_photo_alternate_outlined),
                    const SizedBox(width: 16),
                  ],
                ),
        ),
      ),
    );
  }
}

String _stepLabel(BuildContext context, int step) => switch (step) {
  0 => context.l10n.workspaceType,
  1 => context.l10n.identity,
  2 => context.l10n.location,
  3 => context.l10n.details,
  _ => context.l10n.joiningSettings,
};

String _typeLabel(BuildContext context, WorkspaceType type) => switch (type) {
  WorkspaceType.mandir => context.l10n.mandir,
  WorkspaceType.sanstha => context.l10n.sanstha,
  WorkspaceType.trust => context.l10n.trust,
  WorkspaceType.ashram => context.l10n.ashram,
  WorkspaceType.group => context.l10n.group,
  WorkspaceType.family => context.l10n.family,
  WorkspaceType.other => context.l10n.other,
};

IconData _typeIcon(WorkspaceType type) => switch (type) {
  WorkspaceType.mandir => Icons.temple_hindu_outlined,
  WorkspaceType.sanstha => Icons.account_balance_outlined,
  WorkspaceType.trust => Icons.volunteer_activism_outlined,
  WorkspaceType.ashram => Icons.cottage_outlined,
  WorkspaceType.group => Icons.groups_outlined,
  WorkspaceType.family => Icons.family_restroom_outlined,
  WorkspaceType.other => Icons.more_horiz_rounded,
};
