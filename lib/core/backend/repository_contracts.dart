import '../../features/auth/domain/auth_models.dart';
import '../../features/community/domain/community_models.dart';
import '../../features/events/domain/event_models.dart';
import '../../features/history/domain/jap_history_models.dart';
import '../../features/library/domain/library_models.dart';
import '../../features/mala/domain/jap_models.dart';
import '../../features/notifications/domain/notification_models.dart';
import '../../features/workspace/domain/campaign_models.dart';
import '../../features/workspace/domain/membership_models.dart';
import '../../features/workspace/domain/workspace_models.dart';
import 'pagination.dart';

class AuthCredentials {
  const AuthCredentials({required this.identifier, required this.secret});

  final String identifier;
  final String secret;
}

class WorkspaceInviteDraft {
  const WorkspaceInviteDraft({
    required this.identifier,
    required this.identifierType,
    required this.role,
    this.displayName,
  });

  final String identifier;
  final InvitationIdentifierType identifierType;
  final WorkspaceRole role;
  final String? displayName;
}

class SyncSummary {
  const SyncSummary({
    required this.status,
    this.lastSyncedAt,
    this.pendingCount = 0,
  });

  final String status;
  final DateTime? lastSyncedAt;
  final int pendingCount;
}

abstract class BackendAuthRepository {
  Future<AuthSession> register(RegistrationDraft draft);
  Future<AuthSession> loginWithEmail(AuthCredentials credentials);
  Future<AuthSession> loginWithMobile(AuthCredentials credentials);
  Future<void> sendOtp({
    required AuthIdentifierType type,
    required String identifier,
  });
  Future<AuthSession> verifyOtp(String code);
  Future<void> forgotPassword(String identifier);
  Future<AuthSession> refreshSession();
  Future<void> logout();
  Future<AuthUserProfile?> currentUser();
  Future<void> deleteAccount();
}

abstract class BackendWorkspaceRepository {
  Future<SpiritualWorkspace> createWorkspace(WorkspaceDraft draft);
  Future<SpiritualWorkspace> updateWorkspace(SpiritualWorkspace workspace);
  Future<SpiritualWorkspace> fetchWorkspace(String workspaceId);
  Future<List<SpiritualWorkspace>> fetchMyWorkspaces();
  Future<WorkspaceJoinRequest> joinByCode(String code);
  Future<WorkspaceJoinRequest> approveJoinRequest(String requestId);
  Future<WorkspaceJoinRequest> rejectJoinRequest(
    String requestId, {
    String? reason,
  });
  Future<WorkspaceInvitation> inviteMember(
    String workspaceId,
    WorkspaceInviteDraft draft,
  );
  Future<List<WorkspaceInvitation>> bulkInvite(
    String workspaceId,
    List<WorkspaceInviteDraft> drafts,
  );
  Future<SpiritualWorkspace> regenerateJoinCode(String workspaceId);
}

abstract class BackendMemberRepository {
  Future<Page<WorkspaceMember>> listMembers(
    String workspaceId,
    PageRequest page,
  );
  Future<WorkspaceMember> changeRole({
    required String workspaceId,
    required String memberId,
    required WorkspaceRole role,
  });
  Future<WorkspaceMember> suspendMember(String workspaceId, String memberId);
  Future<void> removeMember(String workspaceId, String memberId);
}

abstract class BackendJapRepository {
  Future<String> createSession(JapDefinition jap, {String? workspaceId});
  Future<void> updateActiveSession({
    required String sessionId,
    required int totalJap,
    required int completedMalas,
  });
  Future<void> completeSession(JapHistoryEntry entry);
  Future<Page<JapHistoryEntry>> fetchHistory(PageRequest page);
  Future<PersonalStatistics> fetchPersonalStatistics();
  Future<CampaignContribution> submitWorkspaceContribution(
    JapHistoryEntry entry,
  );
  Future<CampaignContribution> submitCampaignContribution({
    required String campaignId,
    required JapHistoryEntry entry,
  });
  Future<Map<String, Object?>> fetchDashboardAggregates(String workspaceId);
}

abstract class BackendCampaignRepository {
  Future<Page<JapCampaign>> listCampaigns(String workspaceId, PageRequest page);
  Future<JapCampaign> fetchCampaign(String campaignId);
  Future<JapCampaign> saveCampaign(JapCampaign campaign);
  Future<void> cancelCampaign(String campaignId);
}

abstract class BackendCommunityRepository {
  Future<Page<WorkspacePost>> listPosts(String workspaceId, PageRequest page);
  Future<WorkspacePost> createPost(WorkspacePost post);
  Future<WorkspaceComment> createComment(WorkspaceComment comment);
  Future<CommunityReport> reportContent(CommunityReport report);
}

abstract class BackendEventRepository {
  Future<Page<WorkspaceEvent>> listEvents(String workspaceId, PageRequest page);
  Future<WorkspaceEvent> saveEvent(WorkspaceEvent event);
  Future<EventRegistration> registerForEvent(EventRegistration registration);
}

abstract class BackendLibraryRepository {
  Future<Page<SpiritualContent>> listContent(PageRequest page);
  Future<SpiritualContent> saveContent(SpiritualContent content);
  Future<void> saveReadingState(String contentId, Map<String, Object?> state);
}

abstract class BackendNotificationRepository {
  Future<Page<AppNotification>> listNotifications(PageRequest page);
  Future<void> markRead(String notificationId);
}

// Server-side security principle:
// Flutter may hide buttons for Owner/Admin UX, but the production API must
// enforce membership, role changes, moderation, join approval, event capacity,
// campaign management, and content permissions on the server. Never trust a
// role value supplied only by this client.
