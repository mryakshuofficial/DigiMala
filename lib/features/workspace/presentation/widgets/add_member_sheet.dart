import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../domain/membership_models.dart';
import '../../providers/membership_controller.dart';
import 'membership_widgets.dart';

/// Owner entry point for adding one member by mobile, email or username.
Future<void> showAddMemberSheet({
  required BuildContext context,
  required String workspaceId,
  required String createdBy,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) =>
        _AddMemberSheet(workspaceId: workspaceId, createdBy: createdBy),
  );
}

class _AddMemberSheet extends ConsumerStatefulWidget {
  const _AddMemberSheet({required this.workspaceId, required this.createdBy});

  final String workspaceId;
  final String createdBy;

  @override
  ConsumerState<_AddMemberSheet> createState() => _AddMemberSheetState();
}

class _AddMemberSheetState extends ConsumerState<_AddMemberSheet> {
  final _countryCodeController = TextEditingController(text: '+91');
  final _identifierController = TextEditingController();
  final _nameController = TextEditingController();
  var _type = InvitationIdentifierType.mobile;
  String? _errorText;
  var _busy = false;

  @override
  void dispose() {
    _countryCodeController.dispose();
    _identifierController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  String get _identifier {
    final value = _identifierController.text.trim();
    if (_type != InvitationIdentifierType.mobile) return value;
    final code = _countryCodeController.text.trim();
    return value.startsWith('+') || code.isEmpty ? value : '$code$value';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.addMember, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SegmentedButton<InvitationIdentifierType>(
            segments: [
              for (final type in InvitationIdentifierType.values)
                ButtonSegment(
                  value: type,
                  label: Text(invitationTypeLabel(l10n, type)),
                ),
            ],
            selected: {_type},
            showSelectedIcon: false,
            onSelectionChanged: (selection) => setState(() {
              _type = selection.first;
              _identifierController.clear();
              _errorText = null;
            }),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_type == InvitationIdentifierType.mobile) ...[
                SizedBox(
                  width: 78,
                  child: TextField(
                    controller: _countryCodeController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: l10n.countryCode,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: TextField(
                  controller: _identifierController,
                  keyboardType: switch (_type) {
                    InvitationIdentifierType.mobile => TextInputType.phone,
                    InvitationIdentifierType.email =>
                      TextInputType.emailAddress,
                    InvitationIdentifierType.username => TextInputType.text,
                  },
                  inputFormatters: _type == InvitationIdentifierType.mobile
                      ? [FilteringTextInputFormatter.digitsOnly]
                      : null,
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                  decoration: InputDecoration(
                    labelText: invitationTypeLabel(l10n, _type),
                    errorText: _errorText,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l10n.displayName,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _submit(activate: false),
                  icon: const Icon(Icons.mail_outline_rounded),
                  label: Text(l10n.sendInvite),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _submit(activate: true),
                  icon: const Icon(Icons.person_add_alt_rounded),
                  label: Text(l10n.addDirectly),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _submit({required bool activate}) {
    if (_busy) return;
    final l10n = context.l10n;
    final identifier = _identifier;
    if (!isValidIdentifier(_type, identifier)) {
      setState(() => _errorText = l10n.enterValidDetails);
      return;
    }
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final added = ref
        .read(membershipControllerProvider.notifier)
        .addMember(
          workspaceId: widget.workspaceId,
          type: _type,
          identifier: identifier,
          createdBy: widget.createdBy,
          displayName: _nameController.text,
          activate: activate,
        );
    if (!added) {
      setState(() {
        _busy = false;
        _errorText = l10n.duplicates;
      });
      return;
    }
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(activate ? l10n.added : l10n.inviteCreated)),
    );
  }
}
