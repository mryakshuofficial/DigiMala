import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/localization_extensions.dart';
import '../../workspace/presentation/widgets/campaign_widgets.dart'
    show CompactEmptyState, formatCount;
import '../../workspace/presentation/widgets/membership_widgets.dart';
import '../../workspace/presentation/widgets/role_picker_sheet.dart'
    show showNotAllowed;
import '../../workspace/providers/membership_controller.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../domain/event_models.dart';
import '../providers/event_controller.dart';
import 'widgets/event_widgets.dart';

/// Registrations + attendance in one compact screen — Owner/Admin only.
class EventAttendanceScreen extends ConsumerWidget {
  const EventAttendanceScreen({
    required this.workspaceId,
    required this.eventId,
    super.key,
  });

  final String workspaceId;
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    final state = ref.watch(eventControllerProvider);
    final event = state.byId(eventId);
    if (event == null || !access.can(WorkspacePermission.manageEvents)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.viewRegistrations)),
        body: Center(child: Text(l10n.notAllowed)),
      );
    }
    final membership = ref.watch(membershipControllerProvider);
    final registrations = state.allRegistrationsOf(eventId);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.viewRegistrations)),
      body: SafeArea(
        child: registrations.isEmpty
            ? CompactEmptyState(
                icon: Icons.how_to_reg_outlined,
                label: l10n.noEvents,
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusChip(
                        label:
                            '${l10n.registered} ${formatCount(state.registeredCount(eventId))}',
                        tone: StatusTone.positive,
                      ),
                      if (event.capacity != null)
                        StatusChip(
                          label:
                              '${l10n.capacity} ${formatCount(state.availableSeats(event) ?? 0)}',
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final registration in registrations)
                    _RegistrationRow(
                      registration: registration,
                      memberName:
                          membership
                              .memberOf(workspaceId, registration.memberId)
                              ?.displayName ??
                          registration.memberId,
                      attendanceEnabled: event.attendanceEnabled,
                      access: access,
                    ),
                ],
              ),
      ),
    );
  }
}

class _RegistrationRow extends ConsumerWidget {
  const _RegistrationRow({
    required this.registration,
    required this.memberName,
    required this.attendanceEnabled,
    required this.access,
  });

  final EventRegistration registration;
  final String memberName;
  final bool attendanceEnabled;
  final WorkspaceAccess access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final canCheckIn =
        attendanceEnabled &&
        (registration.status == EventRegistrationStatus.registered ||
            registration.status == EventRegistrationStatus.waitlisted);
    return Card(
      child: ListTile(
        leading: MemberAvatar(name: memberName, radius: 16),
        title: Text(memberName, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Row(
          children: [
            StatusChip(
              label: registrationStatusLabel(l10n, registration.status),
              tone: registrationStatusTone(registration.status),
            ),
            if (registration.attendeeCount > 1) ...[
              const SizedBox(width: 6),
              Text(
                '× ${registration.attendeeCount}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
        trailing: canCheckIn
            ? Wrap(
                spacing: 4,
                children: [
                  TextButton(
                    onPressed: () {
                      final result = ref
                          .read(eventControllerProvider.notifier)
                          .markNoShow(registration.id, actor: access);
                      if (result.isDenied) showNotAllowed(context);
                    },
                    child: Text(l10n.noShow),
                  ),
                  FilledButton(
                    onPressed: () {
                      final result = ref
                          .read(eventControllerProvider.notifier)
                          .checkIn(registration.id, actor: access);
                      if (result.isDenied) showNotAllowed(context);
                    },
                    child: Text(l10n.checkIn),
                  ),
                ],
              )
            : null,
      ),
    );
  }
}
