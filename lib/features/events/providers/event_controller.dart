import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/uuid_util.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/sync/sync_models.dart';
import '../../notifications/domain/notification_models.dart';
import '../../notifications/providers/notification_controller.dart';
import '../../workspace/domain/campaign_models.dart' show WorkspaceActivityType;
import '../../workspace/domain/permission_models.dart';
import '../../workspace/providers/workspace_controller.dart';
import '../../workspace/providers/workspace_dashboard_controller.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../data/event_registration_repository.dart';
import '../data/event_repository.dart';
import '../domain/event_models.dart';

final workspaceEventRepositoryProvider = Provider<WorkspaceEventRepository>(
  (ref) => WorkspaceEventRepository(ref.watch(sharedPreferencesProvider)),
);

final eventRegistrationRepositoryProvider =
    Provider<EventRegistrationRepository>(
      (ref) =>
          EventRegistrationRepository(ref.watch(sharedPreferencesProvider)),
    );

final eventControllerProvider = NotifierProvider<EventController, EventState>(
  EventController.new,
);

/// Everything the 3-step event form collects.
class EventDraftInput {
  const EventDraftInput({
    required this.title,
    required this.type,
    required this.startDateTime,
    required this.venueName,
    this.shortDescription,
    this.imagePath,
    this.endDateTime,
    this.address,
    this.onlineLink,
    this.capacity,
    this.registrationEnabled = true,
    this.familyRegistrationEnabled = false,
    this.attendanceEnabled = true,
  });

  final String title;
  final String? shortDescription;
  final WorkspaceEventType type;
  final String? imagePath;
  final DateTime startDateTime;
  final DateTime? endDateTime;
  final String venueName;
  final String? address;
  final String? onlineLink;
  final int? capacity;
  final bool registrationEnabled;
  final bool familyRegistrationEnabled;
  final bool attendanceEnabled;

  bool get isValid =>
      title.trim().isNotEmpty &&
      (type == WorkspaceEventType.online || venueName.trim().isNotEmpty) &&
      (endDateTime == null || !endDateTime!.isBefore(startDateTime));
}

/// Outcome of an attempted registration: whether it was allowed, and if so
/// whether the member landed in the active list or on the waitlist.
class RegistrationOutcome {
  const RegistrationOutcome(this.permission, [this.registration]);

  final PermissionResult permission;
  final EventRegistration? registration;

  bool get isAllowed => permission.isAllowed;
  bool get isWaitlisted =>
      registration?.status == EventRegistrationStatus.waitlisted;
}

class EventController extends Notifier<EventState> {
  final _random = Random();
  var _busy = false;

  @override
  EventState build() {
    ref.listen(workspaceControllerProvider, (previous, next) {
      _dropOrphans({for (final item in next.workspaces) item.id});
    });
    final known = {
      for (final item in ref.read(workspaceControllerProvider).workspaces)
        item.id,
    };
    return _reconcile(
      EventState(
        events: ref.read(workspaceEventRepositoryProvider).loadAll(),
        registrations: ref.read(eventRegistrationRepositoryProvider).loadAll(),
      ),
      known,
    );
  }

  // ---------------------------------------------------------------- events

  WorkspaceEvent? saveEvent(
    EventDraftInput input, {
    required String workspaceId,
    required WorkspaceAccess actor,
    required bool publish,
    String? eventId,
  }) {
    if (_busy ||
        !input.isValid ||
        !actor.can(WorkspacePermission.manageEvents)) {
      return null;
    }
    _busy = true;
    try {
      final now = DateTime.now();
      final existing = eventId == null ? null : state.byId(eventId);
      if (existing != null && existing.isPast && !existing.isDraft) {
        return null; // A completed or cancelled event is read-only.
      }
      final event = WorkspaceEvent(
        id: existing?.id ?? _newId('event'),
        workspaceId: workspaceId,
        title: input.title.trim(),
        shortDescription: input.shortDescription?.trim().isEmpty ?? true
            ? null
            : input.shortDescription!.trim(),
        type: input.type,
        imagePath: input.imagePath,
        startDateTime: input.startDateTime,
        endDateTime: input.endDateTime,
        venueName: input.type == WorkspaceEventType.online
            ? ''
            : input.venueName.trim(),
        address: input.address,
        onlineLink: input.onlineLink,
        capacity: input.capacity,
        registrationEnabled: input.registrationEnabled,
        familyRegistrationEnabled: input.familyRegistrationEnabled,
        attendanceEnabled: input.attendanceEnabled,
        status: publish
            ? EventStatus.upcoming
            : (existing?.status ?? EventStatus.draft),
        createdBy: existing?.createdBy ?? actor.userId ?? 'local-owner',
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      _apply(
        events: [
          for (final item in state.events)
            if (item.id != event.id) item,
          event,
        ],
      );
      _enqueueEvent(event);
      if (existing == null) {
        _logActivity(
          workspaceId,
          WorkspaceActivityType.eventCreated,
          event.title,
        );
      } else if (event.isPublished) {
        _logActivity(
          workspaceId,
          WorkspaceActivityType.eventUpdated,
          event.title,
        );
      }
      return event;
    } finally {
      _busy = false;
    }
  }

  PermissionResult publish(String eventId, {required WorkspaceAccess actor}) {
    final event = state.byId(eventId);
    if (event == null || !event.isDraft) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.manageEvents)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final updated = event.copyWith(status: EventStatus.upcoming);
    _replaceEvent(updated);
    _enqueueEvent(updated);
    _logActivity(
      event.workspaceId,
      WorkspaceActivityType.eventCreated,
      event.title,
    );
    return const PermissionResult.allowed();
  }

  PermissionResult setStatus(
    String eventId, {
    required WorkspaceAccess actor,
    required EventStatus status,
  }) {
    final event = state.byId(eventId);
    if (event == null) {
      return const PermissionResult.denied(PermissionDenial.notAMember);
    }
    if (!actor.can(WorkspacePermission.manageEvents)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final updated = event.copyWith(status: status);
    _replaceEvent(updated);
    _enqueueEvent(updated);
    if (status == EventStatus.cancelled) {
      _logActivity(
        event.workspaceId,
        WorkspaceActivityType.eventCancelled,
        event.title,
      );
      final notifications = ref.read(notificationControllerProvider.notifier);
      notifications.cancelEventReminder(event.id);
      // Only tell the local user if they actually held a registration.
      final mine = state.registrationOf(event.id, actor.userId);
      if (mine != null && mine.isActive) {
        notifications.notify(
          category: NotificationCategory.event,
          title: event.title,
          workspaceId: event.workspaceId,
        );
      }
    }
    return const PermissionResult.allowed();
  }

  /// Only a draft may be permanently deleted; everything else keeps its
  /// history (registrations included).
  PermissionResult deleteDraft(
    String eventId, {
    required WorkspaceAccess actor,
  }) {
    final event = state.byId(eventId);
    if (event == null || !event.isDraft) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.manageEvents)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    _apply(events: state.events.where((item) => item.id != eventId).toList());
    return const PermissionResult.allowed();
  }

  // --------------------------------------------------------- registration

  /// Registers the member, or waitlists them when the event is at capacity.
  /// Returns a denial when the event doesn't accept registrations or the
  /// member already holds an active registration.
  RegistrationOutcome register({
    required String eventId,
    required WorkspaceAccess actor,
    required String memberId,
    int attendeeCount = 1,
  }) {
    final event = state.byId(eventId);
    if (event == null || !event.acceptsRegistration) {
      return const RegistrationOutcome(
        PermissionResult.denied(PermissionDenial.disabled),
      );
    }
    if (!actor.isActiveMember) {
      return const RegistrationOutcome(
        PermissionResult.denied(PermissionDenial.notAMember),
      );
    }
    final id = EventRegistration.idFor(eventId, memberId);
    final existing = state.registrationById(id);
    if (existing != null && existing.isActive) {
      return RegistrationOutcome(const PermissionResult.allowed(), existing);
    }
    if (_busy) {
      return const RegistrationOutcome(
        PermissionResult.denied(PermissionDenial.disabled),
      );
    }
    final count = event.familyRegistrationEnabled
        ? attendeeCount.clamp(1, 20)
        : 1;
    _busy = true;
    try {
      final seatsLeft = state.availableSeats(event);
      final waitlist =
          event.capacity != null && seatsLeft != null && seatsLeft < count;
      final registration = EventRegistration(
        id: id,
        eventId: eventId,
        workspaceId: event.workspaceId,
        memberId: memberId,
        attendeeCount: count,
        status: waitlist
            ? EventRegistrationStatus.waitlisted
            : EventRegistrationStatus.registered,
        registeredAt: DateTime.now(),
      );
      _apply(
        registrations: [
          for (final item in state.registrations)
            if (item.id != registration.id) item,
          registration,
        ],
      );
      _enqueueRegistration(registration);
      if (!waitlist) {
        _logActivity(
          event.workspaceId,
          WorkspaceActivityType.registrationConfirmed,
          event.title,
        );
        ref
            .read(notificationControllerProvider.notifier)
            .scheduleEventReminder(
              eventId: event.id,
              eventTitle: event.title,
              eventStart: event.startDateTime,
            );
      }
      return RegistrationOutcome(
        const PermissionResult.allowed(),
        registration,
      );
    } finally {
      _busy = false;
    }
  }

  /// The member cancels their own registration. When a waitlisted seat opens
  /// up, the earliest waitlisted registration is promoted automatically.
  PermissionResult cancelRegistration(
    String registrationId, {
    required String memberId,
  }) {
    final registration = state.registrationById(registrationId);
    if (registration == null || registration.memberId != memberId) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    if (!registration.isActive) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    final updated = registration.copyWith(
      status: EventRegistrationStatus.cancelled,
    );
    _replaceRegistration(updated);
    _enqueueRegistration(updated);
    ref
        .read(notificationControllerProvider.notifier)
        .cancelEventReminder(registration.eventId);
    _promoteWaitlistIfRoom(registration.eventId);
    return const PermissionResult.allowed();
  }

  void _promoteWaitlistIfRoom(String eventId) {
    final event = state.byId(eventId);
    if (event == null || event.capacity == null) return;
    final seatsLeft = state.availableSeats(event);
    if (seatsLeft == null || seatsLeft <= 0) return;
    final waitlisted =
        state.registrations
            .where(
              (item) =>
                  item.eventId == eventId &&
                  item.status == EventRegistrationStatus.waitlisted,
            )
            .toList()
          ..sort((a, b) => a.registeredAt.compareTo(b.registeredAt));
    for (final candidate in waitlisted) {
      if (candidate.attendeeCount > seatsLeft) continue;
      _replaceRegistration(
        candidate.copyWith(status: EventRegistrationStatus.registered),
      );
      _logActivity(
        event.workspaceId,
        WorkspaceActivityType.registrationConfirmed,
        event.title,
      );
      ref
          .read(notificationControllerProvider.notifier)
          .scheduleEventReminder(
            eventId: event.id,
            eventTitle: event.title,
            eventStart: event.startDateTime,
          );
      break;
    }
  }

  // --------------------------------------------------------- attendance

  PermissionResult checkIn(
    String registrationId, {
    required WorkspaceAccess actor,
  }) {
    final registration = state.registrationById(registrationId);
    if (registration == null) {
      return const PermissionResult.denied(PermissionDenial.notAMember);
    }
    final event = state.byId(registration.eventId);
    if (event == null || !event.attendanceEnabled) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.manageEvents)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final updated = registration.copyWith(
      status: EventRegistrationStatus.attended,
      checkedInAt: DateTime.now(),
    );
    _replaceRegistration(updated);
    _enqueueRegistration(updated);
    return const PermissionResult.allowed();
  }

  PermissionResult markNoShow(
    String registrationId, {
    required WorkspaceAccess actor,
  }) {
    final registration = state.registrationById(registrationId);
    if (registration == null) {
      return const PermissionResult.denied(PermissionDenial.notAMember);
    }
    if (!actor.can(WorkspacePermission.manageEvents)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final updated = registration.copyWith(
      status: EventRegistrationStatus.noShow,
      clearCheckedInAt: true,
    );
    _replaceRegistration(updated);
    _enqueueRegistration(updated);
    return const PermissionResult.allowed();
  }

  void mergeFromRemote({
    required List<WorkspaceEvent> events,
    required List<EventRegistration> registrations,
  }) {
    final eventMap = <String, WorkspaceEvent>{
      for (final e in state.events) deterministicUuid(e.id): e,
    };
    for (final e in events) {
      eventMap[deterministicUuid(e.id)] = e;
    }
    final regMap = <String, EventRegistration>{
      for (final r in state.registrations) '${r.eventId}|${r.memberId}': r,
    };
    for (final r in registrations) {
      regMap['${r.eventId}|${r.memberId}'] = r;
    }
    _apply(
      events: eventMap.values.toList(),
      registrations: regMap.values.toList(),
    );
  }

  void _enqueueEvent(WorkspaceEvent event) {
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.eventUpsert,
            entityId: event.id,
            payload: event.toJson(),
          ),
    );
  }

  void _enqueueRegistration(EventRegistration reg) {
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.eventRegistration,
            entityId: reg.id,
            payload: reg.toJson(),
          ),
    );
  }

  // ------------------------------------------------------------- internals

  void _replaceEvent(WorkspaceEvent event) {
    _apply(
      events: [
        for (final item in state.events)
          if (item.id == event.id) event else item,
      ],
    );
  }

  void _replaceRegistration(EventRegistration registration) {
    _apply(
      registrations: [
        for (final item in state.registrations)
          if (item.id == registration.id) registration else item,
      ],
    );
  }

  void _dropOrphans(Set<String> known) {
    final next = _reconcile(state, known);
    if (!identical(next, state)) {
      state = next;
      _persist();
    }
  }

  EventState _reconcile(EventState current, Set<String> known) {
    final events = current.events
        .where((item) => known.contains(item.workspaceId))
        .toList();
    final eventIds = {for (final item in events) item.id};
    final registrations = current.registrations
        .where((item) => eventIds.contains(item.eventId))
        .toList();
    if (events.length == current.events.length &&
        registrations.length == current.registrations.length) {
      return current;
    }
    return EventState(events: events, registrations: registrations);
  }

  void _apply({
    List<WorkspaceEvent>? events,
    List<EventRegistration>? registrations,
  }) {
    state = EventState(
      events: events ?? state.events,
      registrations: registrations ?? state.registrations,
    );
    _persist();
  }

  void _persist() {
    ref.read(workspaceEventRepositoryProvider).saveAll(state.events);
    ref.read(eventRegistrationRepositoryProvider).saveAll(state.registrations);
  }

  void _logActivity(
    String workspaceId,
    WorkspaceActivityType type,
    String title,
  ) {
    ref
        .read(workspaceDashboardControllerProvider.notifier)
        .logActivity(workspaceId: workspaceId, type: type, title: title);
  }

  String _newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(100000)}';
}

class EventState {
  const EventState({required this.events, required this.registrations});

  final List<WorkspaceEvent> events;
  final List<EventRegistration> registrations;

  WorkspaceEvent? byId(String id) {
    for (final item in events) {
      if (item.id == id) return item;
    }
    return null;
  }

  EventRegistration? registrationById(String id) {
    for (final item in registrations) {
      if (item.id == id) return item;
    }
    return null;
  }

  EventRegistration? registrationOf(String eventId, String? memberId) {
    if (memberId == null) return null;
    return registrationById(EventRegistration.idFor(eventId, memberId));
  }

  List<WorkspaceEvent> ofWorkspace(String workspaceId) => [
    for (final item in events)
      if (item.workspaceId == workspaceId) item,
  ]..sort((a, b) => a.startDateTime.compareTo(b.startDateTime));

  List<WorkspaceEvent> upcomingOf(String workspaceId) => [
    for (final item in ofWorkspace(workspaceId))
      if (!item.isDraft &&
          (item.effectiveStatus == EventStatus.upcoming ||
              item.effectiveStatus == EventStatus.live))
        item,
  ];

  List<WorkspaceEvent> pastOf(String workspaceId) => [
    for (final item in ofWorkspace(workspaceId))
      if (item.isPast) item,
  ].reversed.toList();

  /// The soonest upcoming/live event, for Home and Workspace Home.
  WorkspaceEvent? nextEventOf(String workspaceId) {
    final list = upcomingOf(workspaceId);
    return list.isEmpty ? null : list.first;
  }

  List<WorkspaceEvent> myEventsOf(String workspaceId, String? memberId) {
    if (memberId == null) return const [];
    final myEventIds = {
      for (final item in registrations)
        if (item.workspaceId == workspaceId &&
            item.memberId == memberId &&
            (item.isActive || item.status == EventRegistrationStatus.attended))
          item.eventId,
    };
    return [
      for (final item in ofWorkspace(workspaceId))
        if (myEventIds.contains(item.id)) item,
    ];
  }

  List<EventRegistration> registrationsOf(String eventId) => [
    for (final item in registrations)
      if (item.eventId == eventId && item.isActive) item,
  ]..sort((a, b) => a.registeredAt.compareTo(b.registeredAt));

  List<EventRegistration> allRegistrationsOf(String eventId) => [
    for (final item in registrations)
      if (item.eventId == eventId) item,
  ]..sort((a, b) => a.registeredAt.compareTo(b.registeredAt));

  int registeredCount(String eventId) => registrations
      .where(
        (item) =>
            item.eventId == eventId &&
            item.status == EventRegistrationStatus.registered,
      )
      .fold(0, (sum, item) => sum + item.attendeeCount);

  /// Remaining seats, or null when the event has no capacity limit.
  int? availableSeats(WorkspaceEvent event) {
    if (event.capacity == null) return null;
    final taken = registrations
        .where((item) => item.eventId == event.id && item.countsAgainstCapacity)
        .fold(0, (sum, item) => sum + item.attendeeCount);
    return (event.capacity! - taken).clamp(0, event.capacity!);
  }

  int upcomingCountOf(String workspaceId) => upcomingOf(workspaceId).length;
}
