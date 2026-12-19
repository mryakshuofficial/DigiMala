import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/localization_extensions.dart';
import '../../workspace/presentation/widgets/campaign_widgets.dart'
    show CompactEmptyState;
import '../../workspace/presentation/widgets/membership_widgets.dart';
import '../../workspace/presentation/widgets/role_picker_sheet.dart'
    show showNotAllowed;
import '../../workspace/services/workspace_permission_service.dart';
import '../domain/library_models.dart';
import '../providers/library_controller.dart';
import 'widgets/library_widgets.dart';

/// Owner/Admin/manageLibrary-only screen: edit, hide/restore and delete draft
/// workspace content.
class LibraryManageScreen extends ConsumerWidget {
  const LibraryManageScreen({required this.workspaceId, super.key});

  final String workspaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    if (!access.can(WorkspacePermission.manageLibrary)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.workspaceLibrary)),
        body: Center(child: Text(l10n.notAllowed)),
      );
    }
    final library = ref.watch(libraryControllerProvider);
    final content = library.workspaceOwnedContent(workspaceId);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.workspaceLibrary)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/workspaces/$workspaceId/library/new'),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.addContent),
      ),
      body: SafeArea(
        child: content.isEmpty
            ? CompactEmptyState(
                icon: Icons.menu_book_outlined,
                label: l10n.noContent,
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
                itemCount: content.length,
                itemBuilder: (context, index) {
                  final item = content[index];
                  return Card(
                    child: ListTile(
                      leading: Icon(contentCategoryIcon(item.category)),
                      title: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Wrap(
                        spacing: 6,
                        children: [
                          StatusChip(
                            label: contentCategoryLabel(l10n, item.category),
                          ),
                          StatusChip(
                            label: _statusLabel(l10n, item.status),
                            tone: item.status == ContentStatus.hidden
                                ? StatusTone.negative
                                : item.status == ContentStatus.draft
                                ? StatusTone.warning
                                : StatusTone.positive,
                          ),
                        ],
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) =>
                            _handleAction(context, ref, item, value),
                        itemBuilder: (menuContext) => [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text(l10n.editContent),
                          ),
                          if (item.status == ContentStatus.active)
                            PopupMenuItem(
                              value: 'hide',
                              child: Text(l10n.hideContent),
                            )
                          else if (item.status == ContentStatus.hidden)
                            PopupMenuItem(
                              value: 'restore',
                              child: Text(l10n.restoreLabel),
                            ),
                          if (item.status == ContentStatus.draft)
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(l10n.delete),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  String _statusLabel(AppLocalizations l10n, ContentStatus status) =>
      switch (status) {
        ContentStatus.active => l10n.active,
        ContentStatus.hidden => l10n.hiddenLabel,
        ContentStatus.draft => l10n.draft,
      };

  void _handleAction(
    BuildContext context,
    WidgetRef ref,
    SpiritualContent item,
    String action,
  ) {
    final access = ref.read(workspaceAccessProvider(workspaceId));
    final controller = ref.read(libraryControllerProvider.notifier);
    switch (action) {
      case 'edit':
        context.push('/workspaces/$workspaceId/library/${item.id}/edit');
      case 'hide':
        final result = controller.setContentStatus(
          item.id,
          actor: access,
          status: ContentStatus.hidden,
        );
        if (result.isDenied) showNotAllowed(context);
      case 'restore':
        final result = controller.setContentStatus(
          item.id,
          actor: access,
          status: ContentStatus.active,
        );
        if (result.isDenied) showNotAllowed(context);
      case 'delete':
        final result = controller.deleteDraft(item.id, actor: access);
        if (result.isDenied) showNotAllowed(context);
    }
  }
}
