import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/membership_models.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';
import 'widgets/membership_widgets.dart';

/// Local bulk entry: paste up to [bulkEntryLimit] identifiers, one per line.
class BulkAddMembersScreen extends ConsumerStatefulWidget {
  const BulkAddMembersScreen({required this.workspaceId, super.key});

  final String workspaceId;

  @override
  ConsumerState<BulkAddMembersScreen> createState() =>
      _BulkAddMembersScreenState();
}

class _BulkAddMembersScreenState extends ConsumerState<BulkAddMembersScreen> {
  final _inputController = TextEditingController();
  var _type = InvitationIdentifierType.email;
  var _activate = false;
  var _importing = false;
  BulkEntryAnalysis? _analysis;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _analyze() {
    setState(() {
      _analysis = ref
          .read(membershipControllerProvider.notifier)
          .analyzeBulk(
            workspaceId: widget.workspaceId,
            type: _type,
            rawInput: _inputController.text,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final workspace = ref.watch(
      workspaceControllerProvider.select(
        (state) => state.byId(widget.workspaceId),
      ),
    );
    if (workspace == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    final analysis = _analysis;
    final canImport = !_importing && analysis != null && analysis.hasImportable;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.bulkAdd)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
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
              onSelectionChanged: (selection) {
                setState(() => _type = selection.first);
                _analyze();
              },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _inputController,
              minLines: 6,
              maxLines: 10,
              keyboardType: TextInputType.multiline,
              onChanged: (_) => _analyze(),
              decoration: InputDecoration(
                labelText: l10n.pasteEntries,
                helperText: '${l10n.oneEntryPerLine} · ${l10n.entryLimit}',
                border: const OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            if (analysis != null)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusChip(
                    label: '${l10n.valid} ${analysis.validCount}',
                    tone: StatusTone.positive,
                  ),
                  StatusChip(
                    label: '${l10n.invalid} ${analysis.invalidCount}',
                    tone: analysis.invalidCount > 0
                        ? StatusTone.negative
                        : StatusTone.neutral,
                  ),
                  StatusChip(
                    label: '${l10n.duplicates} ${analysis.duplicateCount}',
                    tone: analysis.duplicateCount > 0
                        ? StatusTone.warning
                        : StatusTone.neutral,
                  ),
                ],
              ),
            const SizedBox(height: 16),
            Text(l10n.addAs, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(l10n.invitedTitle)),
                ButtonSegment(value: true, label: Text(l10n.active)),
              ],
              selected: {_activate},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  setState(() => _activate = selection.first),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: canImport ? _import : null,
                icon: _importing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_done_rounded),
                label: Text(l10n.importLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _import() async {
    final analysis = _analysis;
    if (_importing || analysis == null || !analysis.hasImportable) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _importing = true);
    // Yield once so the progress state paints before the state update.
    await Future<void>.delayed(Duration.zero);
    final identity = ref.read(currentMemberIdentityProvider);
    final workspace = ref
        .read(workspaceControllerProvider)
        .byId(widget.workspaceId);
    final imported = ref
        .read(membershipControllerProvider.notifier)
        .importBulk(
          workspaceId: widget.workspaceId,
          type: _type,
          entries: analysis.valid,
          createdBy: identity?.userId ?? workspace?.ownerId ?? 'local-owner',
          activate: _activate,
        );
    if (!mounted) return;
    setState(() {
      _importing = false;
      _inputController.clear();
      _analysis = null;
    });
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${_activate ? l10n.added : l10n.inviteCreated} · $imported',
        ),
      ),
    );
  }
}
