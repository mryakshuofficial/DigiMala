import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../../workspace/presentation/widgets/campaign_widgets.dart'
    show CompactEmptyState;
import '../../workspace/providers/membership_controller.dart';
import '../../workspace/providers/workspace_controller.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../domain/event_models.dart';
import '../providers/event_controller.dart';
import 'widgets/event_widgets.dart';

class EventsScreen extends ConsumerWidget {
  const EventsScreen({required this.workspaceId, super.key});

  final String workspaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final workspace = ref.watch(workspaceControllerProvider).byId(workspaceId);
    if (workspace == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    final identity = ref.watch(currentMemberIdentityProvider);
    final state = ref.watch(eventControllerProvider);
    final upcoming = state.upcomingOf(workspaceId);
    final mine = state.myEventsOf(workspaceId, identity?.userId);
    final past = state.pastOf(workspaceId);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.events),
          bottom: TabBar(
            tabs: [
              Tab(text: '${l10n.upcoming} ${upcoming.length}'),
              Tab(text: '${l10n.myEvents} ${mine.length}'),
              Tab(text: '${l10n.past} ${past.length}'),
            ],
          ),
        ),
        floatingActionButton: access.can(WorkspacePermission.manageEvents)
            ? FloatingActionButton.extended(
                onPressed: () =>
                    context.push('/workspaces/$workspaceId/events/new'),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.createEvent),
              )
            : null,
        body: SafeArea(
          child: TabBarView(
            children: [
              _EventList(
                workspaceId: workspaceId,
                events: upcoming,
                canManage: access.can(WorkspacePermission.manageEvents),
              ),
              _EventList(
                workspaceId: workspaceId,
                events: mine,
                canManage: false,
              ),
              _EventList(
                workspaceId: workspaceId,
                events: past,
                canManage: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventList extends ConsumerWidget {
  const _EventList({
    required this.workspaceId,
    required this.events,
    required this.canManage,
  });

  final String workspaceId;
  final List<WorkspaceEvent> events;
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (events.isEmpty) {
      return CompactEmptyState(
        icon: Icons.event_outlined,
        label: l10n.noEvents,
        action: canManage
            ? FilledButton.icon(
                onPressed: () =>
                    context.push('/workspaces/$workspaceId/events/new'),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.createEvent),
              )
            : null,
      );
    }
    final state = ref.watch(eventControllerProvider);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        return EventCard(
          event: event,
          registeredCount: state.registeredCount(event.id),
          onTap: () =>
              context.push('/workspaces/$workspaceId/events/${event.id}'),
        );
      },
    );
  }
}
