import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../domain/community_models.dart';
import '../../providers/community_controller.dart';
import 'community_widgets.dart';

/// Report a post or comment. One member cannot file the same report twice —
/// the controller de-duplicates by content + reporter.
Future<void> showReportSheet(
  BuildContext context,
  WidgetRef ref, {
  required String workspaceId,
  required ReportContentType contentType,
  required String contentId,
  required String reporterMemberId,
}) async {
  final l10n = context.l10n;
  var reason = ReportReason.spam;
  final noteController = TextEditingController();

  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.reportLabel,
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in ReportReason.values)
                  ChoiceChip(
                    label: Text(reportReasonLabel(l10n, value)),
                    selected: reason == value,
                    onSelected: (_) => setSheetState(() => reason = value),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteController,
              maxLength: 120,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.note,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 6),
            FilledButton(
              onPressed: () => Navigator.of(sheetContext).pop(true),
              child: Text(l10n.reportLabel),
            ),
          ],
        ),
      ),
    ),
  );

  final note = noteController.text;
  noteController.dispose();
  if (confirmed != true || !context.mounted) return;

  final created = ref
      .read(communityControllerProvider.notifier)
      .reportContent(
        workspaceId: workspaceId,
        contentType: contentType,
        contentId: contentId,
        reporterMemberId: reporterMemberId,
        reason: reason,
        note: note,
      );
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        created ? context.l10n.reportSent : context.l10n.alreadyReported,
      ),
    ),
  );
}
