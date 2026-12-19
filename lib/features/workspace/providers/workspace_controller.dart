import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/backend/uuid_util.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/sync/sync_models.dart';
import '../domain/workspace_models.dart';

final workspaceControllerProvider =
    NotifierProvider<WorkspaceController, WorkspaceState>(
      WorkspaceController.new,
    );

class WorkspaceController extends Notifier<WorkspaceState> {
  static const _storageKey = 'digimala.workspaces.v1';
  late final SharedPreferences _preferences;
  final _random = Random.secure();
  var _submitting = false;

  @override
  WorkspaceState build() {
    _preferences = ref.watch(sharedPreferencesProvider);
    return _restore();
  }

  void updateDraft(WorkspaceDraft draft) {
    state = state.copyWith(draft: draft);
    _persist();
  }

  void clearDraft() {
    state = state.copyWith(clearDraft: true);
    _persist();
  }

  SpiritualWorkspace? createWorkspace({
    required String ownerId,
    required String ownerName,
  }) {
    final draft = state.draft;
    if (_submitting ||
        draft == null ||
        draft.type == null ||
        draft.name.trim().isEmpty) {
      return null;
    }
    _submitting = true;
    try {
      final now = DateTime.now();
      final workspace = SpiritualWorkspace(
        id: newUuid(),
        code: _newCode(),
        name: draft.name.trim(),
        shortName: _optional(draft.shortName),
        type: draft.type!,
        primaryLanguage: draft.primaryLanguage,
        description: _optional(draft.description),
        logoPath: draft.logoPath,
        coverImagePath: draft.coverImagePath,
        entranceImagePath: draft.entranceImagePath,
        address: _optional(draft.address),
        city: _optional(draft.city),
        state: _optional(draft.state),
        country: _optional(draft.country),
        pincode: _optional(draft.pincode),
        landmark: _optional(draft.landmark),
        mainDeityOrFocus: _optional(draft.mainDeityOrFocus),
        founderName: _optional(draft.founderName),
        leaderName: _optional(draft.leaderName),
        establishmentYear: int.tryParse(draft.establishmentYear),
        contactMobile: _optional(draft.contactMobile),
        email: _optional(draft.email),
        website: _optional(draft.website),
        openingTime: _optional(draft.openingTime),
        closingTime: _optional(draft.closingTime),
        joiningMode: draft.joiningMode,
        allowCodeJoin: draft.allowCodeJoin,
        allowQrJoin: draft.allowQrJoin,
        showMemberCount: draft.showMemberCount,
        showJapCount: draft.showJapCount,
        memberLimit: int.tryParse(draft.memberLimit),
        ownerId: ownerId,
        ownerName: ownerName,
        ownerRole: WorkspaceRole.owner,
        createdAt: now,
        updatedAt: now,
        status: WorkspaceStatus.active,
      );
      state = state.copyWith(
        workspaces: [...state.workspaces, workspace],
        selectedWorkspaceId: workspace.id,
        clearDraft: true,
      );
      _persist();
      _enqueueWorkspace(workspace);
      return workspace;
    } finally {
      _submitting = false;
    }
  }

  void selectWorkspace(String? id) {
    if (id != null && !state.workspaces.any((item) => item.id == id)) return;
    state = state.copyWith(
      selectedWorkspaceId: id,
      clearSelectedWorkspace: id == null,
    );
    _persist();
  }

  void updateWorkspace(SpiritualWorkspace workspace) {
    final items = [...state.workspaces];
    final index = items.indexWhere((item) => item.id == workspace.id);
    if (index == -1) return;
    items[index] = workspace.copyWith(updatedAt: DateTime.now());
    state = state.copyWith(workspaces: items);
    _persist();
    _enqueueWorkspace(items[index]);
  }

  void mergeFromRemote(List<SpiritualWorkspace> remoteWorkspaces) {
    final byUuid = <String, SpiritualWorkspace>{
      for (final ws in state.workspaces) deterministicUuid(ws.id): ws,
    };
    for (final remote in remoteWorkspaces) {
      byUuid[deterministicUuid(remote.id)] = remote;
    }
    final merged = byUuid.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final selected = state.selectedWorkspaceId;
    final resolvedSelected =
        selected != null && merged.any((w) => w.id == selected)
        ? selected
        : (merged.isNotEmpty ? merged.first.id : null);
    state = state.copyWith(
      workspaces: merged,
      selectedWorkspaceId: resolvedSelected,
    );
    _persist();
  }

  void _enqueueWorkspace(SpiritualWorkspace workspace) {
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.workspaceUpsert,
            entityId: workspace.id,
            payload: workspace.toJson(),
          ),
    );
  }

  String? regenerateCode(String id) {
    final workspace = state.byId(id);
    if (workspace == null) return null;
    final code = _newCode();
    updateWorkspace(workspace.copyWith(code: code));
    return code;
  }

  void deleteWorkspace(String id) {
    state = state.copyWith(
      workspaces: state.workspaces.where((item) => item.id != id).toList(),
      clearSelectedWorkspace: state.selectedWorkspaceId == id,
    );
    _persist();
  }

  String _newCode() {
    String code;
    do {
      code = List.generate(16, (_) => _random.nextInt(10)).join();
    } while (state.workspaces.any((workspace) => workspace.code == code));
    return code;
  }

  String? _optional(String value) => value.trim().isEmpty ? null : value.trim();

  void _persist() {
    _preferences.setString(_storageKey, jsonEncode(state.toJson()));
  }

  WorkspaceState _restore() {
    final raw = _preferences.getString(_storageKey);
    if (raw == null) return const WorkspaceState(workspaces: []);
    try {
      return WorkspaceState.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on Object {
      return const WorkspaceState(workspaces: []);
    }
  }
}

class WorkspaceState {
  const WorkspaceState({
    required this.workspaces,
    this.selectedWorkspaceId,
    this.draft,
  });

  final List<SpiritualWorkspace> workspaces;
  final String? selectedWorkspaceId;
  final WorkspaceDraft? draft;

  SpiritualWorkspace? get selectedWorkspace => byId(selectedWorkspaceId);
  SpiritualWorkspace? byId(String? id) {
    if (id == null) return null;
    for (final item in workspaces) {
      if (item.id == id) return item;
    }
    return null;
  }

  factory WorkspaceState.fromJson(Map<String, Object?> json) {
    final uniqueIds = <String>{};
    final uniqueCodes = <String>{};
    final workspaces = <SpiritualWorkspace>[];
    for (final raw in json['workspaces'] as List<Object?>? ?? const []) {
      try {
        final workspace = SpiritualWorkspace.fromJson(
          (raw as Map).cast<String, Object?>(),
        );
        if (uniqueIds.add(workspace.id) && uniqueCodes.add(workspace.code)) {
          workspaces.add(workspace);
        }
      } on Object {
        // Ignore only the damaged or duplicate record.
      }
    }
    WorkspaceDraft? draft;
    try {
      final rawDraft = json['draft'];
      if (rawDraft is Map) {
        draft = WorkspaceDraft.fromJson(rawDraft.cast<String, Object?>());
      }
    } on Object {
      draft = null;
    }
    final selected = json['selectedWorkspaceId'] as String?;
    return WorkspaceState(
      workspaces: workspaces,
      selectedWorkspaceId: workspaces.any((item) => item.id == selected)
          ? selected
          : null,
      draft: draft,
    );
  }

  Map<String, Object?> toJson() => {
    'workspaces': workspaces.map((item) => item.toJson()).toList(),
    'selectedWorkspaceId': selectedWorkspaceId,
    'draft': draft?.toJson(),
  };

  WorkspaceState copyWith({
    List<SpiritualWorkspace>? workspaces,
    String? selectedWorkspaceId,
    bool clearSelectedWorkspace = false,
    WorkspaceDraft? draft,
    bool clearDraft = false,
  }) => WorkspaceState(
    workspaces: workspaces ?? this.workspaces,
    selectedWorkspaceId: clearSelectedWorkspace
        ? null
        : selectedWorkspaceId ?? this.selectedWorkspaceId,
    draft: clearDraft ? null : draft ?? this.draft,
  );
}
