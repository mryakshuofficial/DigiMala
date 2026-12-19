import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../../workspace/presentation/widgets/campaign_widgets.dart'
    show formatCount;
import '../../workspace/presentation/widgets/membership_widgets.dart';
import '../../workspace/providers/membership_controller.dart';
import '../../workspace/providers/workspace_controller.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../domain/event_models.dart';
import '../providers/event_controller.dart';
import 'widgets/event_widgets.dart';

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({
    required this.workspaceId,
    required this.eventId,
    super.key,
  });

  final String workspaceId;
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final workspace = ref.watch(workspaceControllerProvider).byId(workspaceId);
    final state = ref.watch(eventControllerProvider);
    final event = state.byId(eventId);
    if (workspace == null || event == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    final identity = ref.watch(currentMemberIdentityProvider);
    final canManage = access.can(WorkspacePermission.manageEvents);
    final status = event.effectiveStatus;
    final myRegistration = state.registrationOf(event.id, access.userId);
    final seatsLeft = state.availableSeats(event);
    final registered = state.registeredCount(event.id);
    final image = event.imagePath;

    return Scaffold(
      appBar: AppBar(
        title: Text(event.title, overflow: TextOverflow.ellipsis),
        actions: [
          if (canManage)
            PopupMenuButton<String>(
              onSelected: (value) => _handleAction(context, ref, event, value),
              itemBuilder: (menuContext) => [
                if (event.isPublished && !event.isPast)
                  PopupMenuItem(value: 'edit', child: Text(l10n.editLabel)),
                if (event.isDraft)
                  PopupMenuItem(value: 'publish', child: Text(l10n.publish)),
                PopupMenuItem(
                  value: 'registrations',
                  child: Text(l10n.viewRegistrations),
                ),
                if (event.attendanceEnabled)
                  PopupMenuItem(
                    value: 'attendance',
                    child: Text(l10n.attendance),
                  ),
                if (!event.isPast && !event.isCancelled)
                  PopupMenuItem(
                    value: 'complete',
                    child: Text(l10n.completeEvent),
                  ),
                if (!event.isCancelled && status != EventStatus.completed)
                  PopupMenuItem(value: 'cancel', child: Text(l10n.cancelEvent)),
                if (event.isDraft)
                  PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            if (image != null && File(image).existsSync())
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(File(image), height: 150, fit: BoxFit.cover),
              )
            else
              Container(
                height: 100,
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  eventTypeIcon(event.type),
                  size: 40,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    workspace.name,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                StatusChip(
                  label: eventStatusLabel(l10n, status),
                  tone: eventStatusTone(status),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(event.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [StatusChip(label: eventTypeLabel(l10n, event.type))],
            ),
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.event_rounded,
              text: formatEventDateTime(event.startDateTime),
            ),
            if (event.endDateTime != null)
              _InfoRow(
                icon: Icons.schedule_rounded,
                text: '${l10n.endDate}: ${formatEventTime(event.endDateTime!)}',
              ),
            _InfoRow(
              icon: event.isOnline
                  ? Icons.videocam_outlined
                  : Icons.location_on_outlined,
              text: event.isOnline ? l10n.onlineEvent : event.venueName,
            ),
            if (event.shortDescription != null) ...[
              const SizedBox(height: 10),
              Text(event.shortDescription!, style: theme.textTheme.bodyMedium),
            ],
            if (event.capacity != null) ...[
              const SizedBox(height: 10),
              StatusChip(
                label:
                    '${l10n.capacity}: ${formatCount(seatsLeft ?? 0)} / ${formatCount(event.capacity!)}',
                tone: (seatsLeft ?? 0) > 0
                    ? StatusTone.positive
                    : StatusTone.negative,
              ),
            ] else if (registered > 0)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: StatusChip(label: '${l10n.registered}: $registered'),
              ),
            const SizedBox(height: 14),
            _RegistrationAction(
              workspaceId: workspaceId,
              event: event,
              access: access,
              myRegistration: myRegistration,
              identityName: identity?.displayName,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    WorkspaceEvent event,
    String action,
  ) async {
    final l10n = context.l10n;
    final controller = ref.read(eventControllerProvider.notifier);
    final access = ref.read(workspaceAccessProvider(workspaceId));
    switch (action) {
      case 'edit':
        context.push('/workspaces/$workspaceId/events/${event.id}/edit');
      case 'publish':
        final result = controller.publish(event.id, actor: access);
        if (result.isDenied && context.mounted) _showDenied(context);
      case 'registrations':
        context.push('/workspaces/$workspaceId/events/${event.id}/attendance');
      case 'attendance':
        context.push('/workspaces/$workspaceId/events/${event.id}/attendance');
      case 'complete':
        if (await _confirmSheet(context, l10n.completeEvent)) {
          final result = controller.setStatus(
            event.id,
            actor: access,
            status: EventStatus.completed,
          );
          if (result.isDenied && context.mounted) _showDenied(context);
        }
      case 'cancel':
        if (await _confirmSheet(context, l10n.cancelEvent)) {
          final result = controller.setStatus(
            event.id,
            actor: access,
            status: EventStatus.cancelled,
          );
          if (result.isDenied && context.mounted) _showDenied(context);
        }
      case 'delete':
        if (await _confirmSheet(context, l10n.delete)) {
          final result = controller.deleteDraft(event.id, actor: access);
          if (result.isDenied) {
            if (context.mounted) _showDenied(context);
          } else if (context.mounted) {
            Navigator.of(context).maybePop();
          }
        }
    }
  }

  void _showDenied(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.notAllowed)));
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.outline),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      ],
    ),
  );
}

class _RegistrationAction extends ConsumerWidget {
  const _RegistrationAction({
    required this.workspaceId,
    required this.event,
    required this.access,
    required this.myRegistration,
    required this.identityName,
  });

  final String workspaceId;
  final WorkspaceEvent event;
  final WorkspaceAccess access;
  final EventRegistration? myRegistration;
  final String? identityName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    if (myRegistration != null && myRegistration!.isActive) {
      final showOnlineLink = event.isOnline && event.onlineLink != null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _statusCard(context),
          if (showOnlineLink) ...[
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: event.onlineLink!));
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l10n.codeCopied)));
              },
              icon: const Icon(Icons.videocam_rounded),
              label: Text(l10n.onlineEvent),
            ),
          ],
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => _cancel(context, ref),
            child: Text(l10n.cancelRegistration),
          ),
        ],
      );
    }

    if (access.userId == null) {
      return Column(
        children: [
          Text(
            l10n.loginRequired,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => context.push('/auth/login'),
            child: Text(l10n.login),
          ),
        ],
      );
    }

    if (!event.acceptsRegistration) return const SizedBox.shrink();

    return SizedBox(
      height: 48,
      child: FilledButton.icon(
        onPressed: access.isActiveMember ? () => _register(context, ref) : null,
        icon: const Icon(Icons.how_to_reg_rounded),
        label: Text(l10n.register),
      ),
    );
  }

  Widget _statusCard(BuildContext context) {
    final l10n = context.l10n;
    final status = myRegistration!.status;
    return Card(
      child: ListTile(
        leading: Icon(
          status == EventRegistrationStatus.waitlisted
              ? Icons.hourglass_top_rounded
              : Icons.check_circle_outline_rounded,
        ),
        title: Text(registrationStatusLabel(l10n, status)),
        subtitle: event.familyRegistrationEnabled
            ? Text('${l10n.family}: ${myRegistration!.attendeeCount}')
            : null,
      ),
    );
  }

  Future<void> _register(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    var attendeeCount = 1;
    if (event.familyRegistrationEnabled) {
      final picked = await showModalBottomSheet<int>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => StatefulBuilder(
          builder: (sheetContext, setSheetState) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.family,
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: attendeeCount > 1
                          ? () => setSheetState(() => attendeeCount--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '$attendeeCount',
                        textAlign: TextAlign.center,
                        style: Theme.of(sheetContext).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: attendeeCount < 20
                          ? () => setSheetState(() => attendeeCount++)
                          : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(sheetContext).pop(attendeeCount),
                  child: Text(l10n.register),
                ),
              ],
            ),
          ),
        ),
      );
      if (picked == null) return;
      attendeeCount = picked;
    }
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final outcome = ref
        .read(eventControllerProvider.notifier)
        .register(
          eventId: event.id,
          actor: access,
          memberId: access.userId!,
          attendeeCount: attendeeCount,
        );
    if (!outcome.isAllowed) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.notAllowed)));
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(outcome.isWaitlisted ? l10n.waitlist : l10n.registered),
      ),
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await _confirmSheet(context, l10n.cancelRegistration);
    if (!confirmed || !context.mounted) return;
    ref
        .read(eventControllerProvider.notifier)
        .cancelRegistration(myRegistration!.id, memberId: access.userId!);
  }
}

/// Short confirmation sheet shared by the event management actions.
Future<bool> _confirmSheet(BuildContext context, String title) async {
  final l10n = context.l10n;
  final result = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(sheetContext).textTheme.titleMedium),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    child: Text(l10n.confirm),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}
