import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../workspace/presentation/widgets/campaign_widgets.dart'
    show formatCount;
import '../../../workspace/presentation/widgets/membership_widgets.dart';
import '../../domain/event_models.dart';

String eventTypeLabel(AppLocalizations l10n, WorkspaceEventType type) =>
    switch (type) {
      WorkspaceEventType.satsang => l10n.satsang,
      WorkspaceEventType.aarti => l10n.aarti,
      WorkspaceEventType.pooja => l10n.pooja,
      WorkspaceEventType.katha => l10n.katha,
      WorkspaceEventType.festival => l10n.festival,
      WorkspaceEventType.yatra => l10n.yatra,
      WorkspaceEventType.seva => l10n.seva,
      WorkspaceEventType.meeting => l10n.meeting,
      WorkspaceEventType.online => l10n.onlineEvent,
      WorkspaceEventType.other => l10n.other,
    };

IconData eventTypeIcon(WorkspaceEventType type) => switch (type) {
  WorkspaceEventType.satsang => Icons.groups_2_outlined,
  WorkspaceEventType.aarti => Icons.local_fire_department_outlined,
  WorkspaceEventType.pooja => Icons.temple_hindu_outlined,
  WorkspaceEventType.katha => Icons.menu_book_outlined,
  WorkspaceEventType.festival => Icons.celebration_outlined,
  WorkspaceEventType.yatra => Icons.hiking_outlined,
  WorkspaceEventType.seva => Icons.volunteer_activism_outlined,
  WorkspaceEventType.meeting => Icons.forum_outlined,
  WorkspaceEventType.online => Icons.videocam_outlined,
  WorkspaceEventType.other => Icons.event_outlined,
};

String eventStatusLabel(AppLocalizations l10n, EventStatus status) =>
    switch (status) {
      EventStatus.draft => l10n.draft,
      EventStatus.upcoming => l10n.upcoming,
      EventStatus.live => l10n.active,
      EventStatus.completed => l10n.completed,
      EventStatus.cancelled => l10n.cancelled,
    };

StatusTone eventStatusTone(EventStatus status) => switch (status) {
  EventStatus.live => StatusTone.positive,
  EventStatus.upcoming || EventStatus.draft => StatusTone.warning,
  EventStatus.completed => StatusTone.neutral,
  EventStatus.cancelled => StatusTone.negative,
};

String registrationStatusLabel(
  AppLocalizations l10n,
  EventRegistrationStatus status,
) => switch (status) {
  EventRegistrationStatus.registered => l10n.registered,
  EventRegistrationStatus.waitlisted => l10n.waitlist,
  EventRegistrationStatus.cancelled => l10n.cancelled,
  EventRegistrationStatus.attended => l10n.attended,
  EventRegistrationStatus.noShow => l10n.noShow,
};

StatusTone registrationStatusTone(EventRegistrationStatus status) =>
    switch (status) {
      EventRegistrationStatus.registered => StatusTone.positive,
      EventRegistrationStatus.waitlisted => StatusTone.warning,
      EventRegistrationStatus.attended => StatusTone.positive,
      EventRegistrationStatus.cancelled => StatusTone.negative,
      EventRegistrationStatus.noShow => StatusTone.negative,
    };

/// "12 Aug · 6:00 PM" style compact date/time.
String formatEventDateTime(DateTime value) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour12 = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '${value.day} ${months[value.month - 1]} · $hour12:$minute $period';
}

String formatEventDate(DateTime value) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${value.day} ${months[value.month - 1]}';
}

String formatEventTime(DateTime value) {
  final hour12 = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '$hour12:$minute $period';
}

/// Compact event row used in every event list.
class EventCard extends StatelessWidget {
  const EventCard({
    required this.event,
    required this.onTap,
    this.registeredCount,
    super.key,
  });

  final WorkspaceEvent event;
  final VoidCallback onTap;
  final int? registeredCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = event.effectiveStatus;
    final image = event.imagePath;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (image != null && File(image).existsSync())
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    File(image),
                    width: 52,
                    height: 52,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    eventTypeIcon(event.type),
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: 6),
                        StatusChip(
                          label: eventStatusLabel(l10n, status),
                          tone: eventStatusTone(status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatEventDateTime(event.startDateTime),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      event.isOnline ? l10n.onlineEvent : event.venueName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    if (registeredCount != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.groups_outlined,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            formatCount(registeredCount!),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
