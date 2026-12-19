import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/preferences/app_preferences.dart';
import '../../history/domain/jap_history_models.dart';
import '../../history/providers/jap_history_controller.dart';
import '../../mala/providers/mala_controller.dart';
import '../domain/campaign_models.dart';
import 'campaign_controller.dart';
import 'membership_controller.dart';
import 'workspace_controller.dart';
import 'workspace_dashboard_controller.dart';

final malaSessionContextProvider =
    NotifierProvider<MalaSessionContextController, MalaSessionContext>(
      MalaSessionContextController.new,
    );

class MalaSessionContext {
  const MalaSessionContext({
    this.mode = MalaSessionMode.personal,
    this.workspaceId,
    this.campaignId,
  });

  final MalaSessionMode mode;
  final String? workspaceId;
  final String? campaignId;

  bool get isPersonal => mode == MalaSessionMode.personal;

  Map<String, Object?> toJson() => {
    'mode': mode.name,
    'workspaceId': workspaceId,
    'campaignId': campaignId,
  };

  factory MalaSessionContext.fromJson(Map<String, Object?> json) {
    return MalaSessionContext(
      mode: enumOf(
        MalaSessionMode.values,
        json['mode'],
        MalaSessionMode.personal,
      ),
      workspaceId: optionalText(json['workspaceId']),
      campaignId: optionalText(json['campaignId']),
    );
  }
}

/// Chooses where a mala session's jap is counted and turns a finished session
/// into history plus, when eligible, a workspace contribution.
class MalaSessionContextController extends Notifier<MalaSessionContext> {
  static const _storageKey = 'digimala.mala.session_context.v1';
  late final SharedPreferences _preferences;

  @override
  MalaSessionContext build() {
    _preferences = ref.watch(sharedPreferencesProvider);
    return _validated(_restore());
  }

  void selectPersonal() => _set(const MalaSessionContext());

  void selectWorkspace(String workspaceId) {
    if (!_canContribute(workspaceId)) return;
    _set(
      MalaSessionContext(
        mode: MalaSessionMode.workspace,
        workspaceId: workspaceId,
      ),
    );
  }

  void selectCampaign(String workspaceId, String campaignId) {
    if (!_canContribute(workspaceId)) return;
    final campaign = ref.read(campaignControllerProvider).byId(campaignId);
    if (campaign == null ||
        campaign.workspaceId != workspaceId ||
        !campaign.acceptsContributions) {
      return;
    }
    _set(
      MalaSessionContext(
        mode: MalaSessionMode.campaign,
        workspaceId: workspaceId,
        campaignId: campaignId,
      ),
    );
  }

  /// Records the finished mala session everywhere it belongs.
  ///
  /// Personal sessions only reach jap history. Workspace and campaign sessions
  /// also create exactly one contribution, which the repositories deduplicate
  /// by session id.
  JapHistoryEntry? completeSession() {
    final session = ref.read(malaControllerProvider);
    final context = _validated(state);
    if (context.mode != state.mode) _set(context);

    final workspaceId = context.isPersonal ? null : context.workspaceId;
    final entry = ref
        .read(japHistoryControllerProvider.notifier)
        .recordSession(
          session,
          type: workspaceId == null
              ? JapSessionType.personal
              : JapSessionType.workspace,
          workspaceId: workspaceId,
        );
    if (entry == null || workspaceId == null) return entry;

    final identity = ref.read(currentMemberIdentityProvider);
    if (identity == null) return entry;
    final settings = ref
        .read(workspaceDashboardControllerProvider)
        .settingsFor(workspaceId);
    final contribution = ref
        .read(campaignControllerProvider.notifier)
        .recordSession(
          workspaceId: workspaceId,
          memberId: identity.userId,
          entry: entry,
          isAnonymous: settings.isAnonymousFor(identity.userId),
          campaignId: context.campaignId,
        );
    if (contribution != null) {
      ref
          .read(workspaceDashboardControllerProvider.notifier)
          .logActivity(
            workspaceId: workspaceId,
            type: WorkspaceActivityType.contribution,
            title: '${identity.displayName} · ${entry.totalJap}',
          );
    }
    return entry;
  }

  /// Only an active member of an existing workspace may contribute. Guests,
  /// pending, suspended and removed members always fall back to personal.
  bool _canContribute(String? workspaceId) {
    if (workspaceId == null) return false;
    if (ref.read(workspaceControllerProvider).byId(workspaceId) == null) {
      return false;
    }
    final role = ref.read(workspaceViewerRoleProvider(workspaceId));
    return role != null;
  }

  MalaSessionContext _validated(MalaSessionContext context) {
    if (context.isPersonal) return const MalaSessionContext();
    if (!_canContribute(context.workspaceId)) return const MalaSessionContext();
    if (context.mode == MalaSessionMode.campaign) {
      final campaign = ref
          .read(campaignControllerProvider)
          .byId(context.campaignId);
      if (campaign == null ||
          campaign.workspaceId != context.workspaceId ||
          !campaign.acceptsContributions) {
        return MalaSessionContext(
          mode: MalaSessionMode.workspace,
          workspaceId: context.workspaceId,
        );
      }
    }
    return context;
  }

  void _set(MalaSessionContext context) {
    state = context;
    _preferences.setString(_storageKey, jsonEncode(context.toJson()));
  }

  MalaSessionContext _restore() {
    final raw = _preferences.getString(_storageKey);
    if (raw == null) return const MalaSessionContext();
    try {
      return MalaSessionContext.fromJson(
        jsonDecode(raw) as Map<String, Object?>,
      );
    } on Object {
      return const MalaSessionContext();
    }
  }
}

/// Convenience for the Mala screen: the member identity is only usable when
/// the session context points at a workspace the user can contribute to.
final canContributeProvider = Provider<bool>((ref) {
  final context = ref.watch(malaSessionContextProvider);
  if (context.isPersonal || context.workspaceId == null) return false;
  final identity = ref.watch(currentMemberIdentityProvider);
  if (identity == null) return false;
  return ref.watch(workspaceViewerRoleProvider(context.workspaceId!)) != null;
});
