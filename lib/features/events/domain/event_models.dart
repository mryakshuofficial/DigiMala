enum WorkspaceEventType {
  satsang,
  aarti,
  pooja,
  katha,
  festival,
  yatra,
  seva,
  meeting,
  online,
  other,
}

/// Draft/Cancelled/Completed are explicit owner decisions. Upcoming/Live are
/// derived from the event's time window via [WorkspaceEvent.effectiveStatus]
/// so a published event never looks stale just because nobody touched it.
enum EventStatus { draft, upcoming, live, completed, cancelled }

enum EventRegistrationStatus {
  registered,
  waitlisted,
  cancelled,
  attended,
  noShow,
}

T _enumOf<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

DateTime _dateOf(Object? raw, [DateTime? fallback]) =>
    DateTime.tryParse(raw as String? ?? '') ?? fallback ?? DateTime.now();

DateTime? _optionalDate(Object? raw) =>
    raw is String ? DateTime.tryParse(raw) : null;

String? _optionalText(Object? raw) {
  final value = (raw as String?)?.trim();
  return value == null || value.isEmpty ? null : value;
}

class WorkspaceEvent {
  const WorkspaceEvent({
    required this.id,
    required this.workspaceId,
    required this.title,
    required this.type,
    required this.startDateTime,
    required this.venueName,
    required this.status,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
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

  final String id;
  final String workspaceId;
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
  final EventStatus status;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isDraft => status == EventStatus.draft;
  bool get isPublished => status != EventStatus.draft;
  bool get isCancelled => status == EventStatus.cancelled;
  bool get isOnline => type == WorkspaceEventType.online;

  /// The window during which the event counts as happening now. Events with
  /// no end time stay "live" for a reasonable default window so a same-day
  /// satsang doesn't flip to Completed the instant it starts.
  DateTime get _effectiveEnd =>
      endDateTime ?? startDateTime.add(const Duration(hours: 3));

  /// Status shown to the user. Draft/Cancelled/Completed are sticky; anything
  /// published (Upcoming or previously Live) is recomputed from the clock.
  EventStatus get effectiveStatus {
    switch (status) {
      case EventStatus.draft:
      case EventStatus.cancelled:
      case EventStatus.completed:
        return status;
      case EventStatus.upcoming:
      case EventStatus.live:
        final now = DateTime.now();
        if (now.isBefore(startDateTime)) return EventStatus.upcoming;
        if (!now.isAfter(_effectiveEnd)) return EventStatus.live;
        return EventStatus.completed;
    }
  }

  bool get isPast =>
      effectiveStatus == EventStatus.completed ||
      effectiveStatus == EventStatus.cancelled;

  bool get acceptsRegistration =>
      registrationEnabled &&
      !isCancelled &&
      (effectiveStatus == EventStatus.upcoming ||
          effectiveStatus == EventStatus.live);

  Map<String, Object?> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'title': title,
    'shortDescription': shortDescription,
    'type': type.name,
    'imagePath': imagePath,
    'startDateTime': startDateTime.toIso8601String(),
    'endDateTime': endDateTime?.toIso8601String(),
    'venueName': venueName,
    'address': address,
    'onlineLink': onlineLink,
    'capacity': capacity,
    'registrationEnabled': registrationEnabled,
    'familyRegistrationEnabled': familyRegistrationEnabled,
    'attendanceEnabled': attendanceEnabled,
    'status': status.name,
    'createdBy': createdBy,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory WorkspaceEvent.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    final title = (json['title'] as String? ?? '').trim();
    if (id.isEmpty || workspaceId.isEmpty || title.isEmpty) {
      throw const FormatException('Invalid event');
    }
    final start = _dateOf(json['startDateTime']);
    var end = _optionalDate(json['endDateTime']);
    // Repair a record whose window was saved backwards.
    if (end != null && end.isBefore(start)) end = null;
    return WorkspaceEvent(
      id: id,
      workspaceId: workspaceId,
      title: title,
      shortDescription: _optionalText(json['shortDescription']),
      type: _enumOf(
        WorkspaceEventType.values,
        json['type'],
        WorkspaceEventType.other,
      ),
      imagePath: _optionalText(json['imagePath']),
      startDateTime: start,
      endDateTime: end,
      venueName: _optionalText(json['venueName']) ?? '',
      address: _optionalText(json['address']),
      onlineLink: _optionalText(json['onlineLink']),
      capacity: (json['capacity'] as num?)?.toInt(),
      registrationEnabled: json['registrationEnabled'] as bool? ?? true,
      familyRegistrationEnabled:
          json['familyRegistrationEnabled'] as bool? ?? false,
      attendanceEnabled: json['attendanceEnabled'] as bool? ?? true,
      status: _enumOf(EventStatus.values, json['status'], EventStatus.draft),
      createdBy: json['createdBy'] as String? ?? 'local-owner',
      createdAt: _dateOf(json['createdAt']),
      updatedAt: _dateOf(json['updatedAt']),
    );
  }

  WorkspaceEvent copyWith({
    String? title,
    String? shortDescription,
    WorkspaceEventType? type,
    String? imagePath,
    bool clearImagePath = false,
    DateTime? startDateTime,
    DateTime? endDateTime,
    bool clearEndDateTime = false,
    String? venueName,
    String? address,
    String? onlineLink,
    int? capacity,
    bool clearCapacity = false,
    bool? registrationEnabled,
    bool? familyRegistrationEnabled,
    bool? attendanceEnabled,
    EventStatus? status,
    DateTime? updatedAt,
  }) => WorkspaceEvent(
    id: id,
    workspaceId: workspaceId,
    title: title ?? this.title,
    shortDescription: shortDescription ?? this.shortDescription,
    type: type ?? this.type,
    imagePath: clearImagePath ? null : imagePath ?? this.imagePath,
    startDateTime: startDateTime ?? this.startDateTime,
    endDateTime: clearEndDateTime ? null : endDateTime ?? this.endDateTime,
    venueName: venueName ?? this.venueName,
    address: address ?? this.address,
    onlineLink: onlineLink ?? this.onlineLink,
    capacity: clearCapacity ? null : capacity ?? this.capacity,
    registrationEnabled: registrationEnabled ?? this.registrationEnabled,
    familyRegistrationEnabled:
        familyRegistrationEnabled ?? this.familyRegistrationEnabled,
    attendanceEnabled: attendanceEnabled ?? this.attendanceEnabled,
    status: status ?? this.status,
    createdBy: createdBy,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
  );
}

class EventRegistration {
  const EventRegistration({
    required this.id,
    required this.eventId,
    required this.workspaceId,
    required this.memberId,
    required this.attendeeCount,
    required this.status,
    required this.registeredAt,
    this.checkedInAt,
  });

  final String id;
  final String eventId;
  final String workspaceId;
  final String memberId;
  final int attendeeCount;
  final EventRegistrationStatus status;
  final DateTime registeredAt;
  final DateTime? checkedInAt;

  bool get isActive =>
      status == EventRegistrationStatus.registered ||
      status == EventRegistrationStatus.waitlisted;
  bool get countsAgainstCapacity =>
      status == EventRegistrationStatus.registered ||
      status == EventRegistrationStatus.attended;

  /// One registration per member per event.
  static String idFor(String eventId, String memberId) =>
      'registration_${eventId}_$memberId';

  Map<String, Object?> toJson() => {
    'id': id,
    'eventId': eventId,
    'workspaceId': workspaceId,
    'memberId': memberId,
    'attendeeCount': attendeeCount,
    'status': status.name,
    'registeredAt': registeredAt.toIso8601String(),
    'checkedInAt': checkedInAt?.toIso8601String(),
  };

  factory EventRegistration.fromJson(Map<String, Object?> json) {
    final eventId = json['eventId'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    final memberId = json['memberId'] as String? ?? '';
    if (eventId.isEmpty || workspaceId.isEmpty || memberId.isEmpty) {
      throw const FormatException('Invalid registration');
    }
    return EventRegistration(
      id: json['id'] as String? ?? EventRegistration.idFor(eventId, memberId),
      eventId: eventId,
      workspaceId: workspaceId,
      memberId: memberId,
      attendeeCount: ((json['attendeeCount'] as num?)?.toInt() ?? 1).clamp(
        1,
        50,
      ),
      status: _enumOf(
        EventRegistrationStatus.values,
        json['status'],
        EventRegistrationStatus.registered,
      ),
      registeredAt: _dateOf(json['registeredAt']),
      checkedInAt: _optionalDate(json['checkedInAt']),
    );
  }

  EventRegistration copyWith({
    EventRegistrationStatus? status,
    DateTime? checkedInAt,
    bool clearCheckedInAt = false,
  }) => EventRegistration(
    id: id,
    eventId: eventId,
    workspaceId: workspaceId,
    memberId: memberId,
    attendeeCount: attendeeCount,
    status: status ?? this.status,
    registeredAt: registeredAt,
    checkedInAt: clearCheckedInAt ? null : checkedInAt ?? this.checkedInAt,
  );
}
