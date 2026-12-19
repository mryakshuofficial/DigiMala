import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/digimala_scaffold.dart';
import '../features/admin/presentation/platform_admin_screen.dart';
import '../features/admin/presentation/workspace_admin_screen.dart';
import '../features/auth/presentation/screens/auth_entry_screen.dart';
import '../features/auth/presentation/screens/auth_success_screen.dart';
import '../features/auth/presentation/screens/forgot_password_screen.dart';
import '../features/auth/presentation/screens/legal_placeholder_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/new_password_screen.dart';
import '../features/auth/presentation/screens/otp_verification_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/auth/providers/auth_controller.dart';
import '../features/community/presentation/community_screen.dart';
import '../features/community/presentation/moderation_screen.dart';
import '../features/community/presentation/post_detail_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/events/presentation/event_attendance_screen.dart';
import '../features/events/presentation/event_detail_screen.dart';
import '../features/events/presentation/event_form_screen.dart';
import '../features/events/presentation/events_screen.dart';
import '../features/fingerprint_mala/fingerprint_mala_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/history/presentation/goals_screen.dart';
import '../features/history/presentation/jap_history_screen.dart';
import '../features/library/presentation/add_content_screen.dart';
import '../features/library/presentation/content_detail_screen.dart';
import '../features/library/presentation/library_manage_screen.dart';
import '../features/library/presentation/library_screen.dart';
import '../features/library/presentation/reading_view_screen.dart';
import '../features/mala/presentation/mala_screen.dart';
import '../features/notifications/presentation/notification_settings_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/settings/presentation/appearance_screen.dart';
import '../features/settings/presentation/language_screen.dart';
import '../features/settings/presentation/jap_voice_settings_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/startup/presentation/splash_screen.dart';
import '../features/workspace/presentation/bulk_add_members_screen.dart';
import '../features/workspace/presentation/campaign_approvals_screen.dart';
import '../features/workspace/presentation/campaign_detail_screen.dart';
import '../features/workspace/presentation/campaign_form_screen.dart';
import '../features/workspace/presentation/campaigns_screen.dart';
import '../features/workspace/presentation/join_workspace_screen.dart';
import '../features/workspace/presentation/workspace_creation_screen.dart';
import '../features/workspace/presentation/workspace_members_screen.dart';
import '../features/workspace/presentation/workspace_home_screen.dart';
import '../features/workspace/presentation/workspace_list_screen.dart';
import '../features/workspace/presentation/workspace_settings_screen.dart';
import '../features/workspace/presentation/workspace_success_screen.dart';

final selectedNavigationIndexProvider =
    NotifierProvider<NavigationIndexController, int>(
      NavigationIndexController.new,
    );

class NavigationIndexController extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) {
    state = index;
  }
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorHomeKey = GlobalKey<NavigatorState>(debugLabel: 'home');
final _shellNavigatorMalaKey = GlobalKey<NavigatorState>(debugLabel: 'mala');
final _shellNavigatorDashboardKey = GlobalKey<NavigatorState>(
  debugLabel: 'dashboard',
);
final _shellNavigatorCommunityKey = GlobalKey<NavigatorState>(
  debugLabel: 'community',
);
final _shellNavigatorProfileKey = GlobalKey<NavigatorState>(
  debugLabel: 'profile',
);

final appRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) {
    authNotifier.value++;
  });
  ref.onDispose(authNotifier.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final authSession = ref.read(authControllerProvider).session;
      final path = state.uri.path;
      const publicPrefixes = ['/splash', '/language', '/onboarding', '/auth'];
      final isPublic = publicPrefixes.any(path.startsWith);
      if (!isPublic && !authSession.canOpenMainApp) {
        return '/auth';
      }
      if (authSession.canOpenMainApp &&
          (path == '/auth' ||
              path == '/auth/login' ||
              path == '/auth/register')) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (context, state) => '/splash'),
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/language',
        builder: (context, state) => const FirstLaunchLanguageScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthEntryScreen(),
      ),
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/auth/otp',
        builder: (context, state) {
          final purpose = state.uri.queryParameters['purpose'] ?? 'recovery';
          return OtpVerificationScreen(
            purpose: purpose,
            changeRoute: purpose == 'signup'
                ? '/auth/register'
                : '/auth/forgot-password',
          );
        },
      ),
      GoRoute(
        path: '/auth/new-password',
        builder: (context, state) => const NewPasswordScreen(),
      ),
      GoRoute(
        path: '/auth/success',
        builder: (context, state) => const AuthSuccessScreen(),
      ),
      GoRoute(
        path: '/auth/terms',
        builder: (context, state) =>
            const LegalPlaceholderScreen(kind: LegalPlaceholderKind.terms),
      ),
      GoRoute(
        path: '/auth/privacy',
        builder: (context, state) =>
            const LegalPlaceholderScreen(kind: LegalPlaceholderKind.privacy),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/settings/appearance',
        builder: (context, state) => const AppearanceScreen(),
      ),
      GoRoute(
        path: '/settings/language',
        builder: (context, state) => const LanguageSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/jap-voice',
        builder: (context, state) => const JapVoiceSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/fingerprint-mala',
        builder: (context, state) => const FingerprintMalaScreen(),
      ),
      GoRoute(
        path: '/admin/platform',
        builder: (context, state) => const PlatformAdminScreen(),
      ),
      GoRoute(
        path: '/settings/app-tour',
        builder: (context, state) =>
            const OnboardingScreen(returnToSettings: true),
      ),
      GoRoute(
        path: '/home/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/notifications/settings',
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: '/home/join',
        builder: (context, state) => const JoinWorkspaceScreen(),
      ),
      GoRoute(
        path: '/home/workspace',
        builder: (context, state) => const WorkspaceListScreen(),
      ),
      GoRoute(
        path: '/workspaces/create',
        builder: (context, state) => const WorkspaceCreationScreen(),
      ),
      GoRoute(
        path: '/workspaces/success/:id',
        builder: (context, state) =>
            WorkspaceSuccessScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/campaigns/new',
        builder: (context, state) =>
            CampaignFormScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/campaigns/:campaignId/edit',
        builder: (context, state) => CampaignFormScreen(
          workspaceId: state.pathParameters['id']!,
          campaignId: state.pathParameters['campaignId'],
        ),
      ),
      GoRoute(
        path: '/workspaces/:id/campaigns/:campaignId',
        builder: (context, state) => CampaignDetailScreen(
          workspaceId: state.pathParameters['id']!,
          campaignId: state.pathParameters['campaignId']!,
        ),
      ),
      GoRoute(
        path: '/workspaces/:id/campaigns',
        builder: (context, state) =>
            CampaignsScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/library',
        builder: (context, state) => const LibraryScreen(),
      ),
      GoRoute(
        path: '/library/:contentId/read',
        builder: (context, state) =>
            ReadingViewScreen(contentId: state.pathParameters['contentId']!),
      ),
      GoRoute(
        path: '/library/:contentId',
        builder: (context, state) =>
            ContentDetailScreen(contentId: state.pathParameters['contentId']!),
      ),
      GoRoute(
        path: '/workspaces/:id/library/manage',
        builder: (context, state) =>
            LibraryManageScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/library/new',
        builder: (context, state) =>
            AddContentScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/library/:contentId/edit',
        builder: (context, state) => AddContentScreen(
          workspaceId: state.pathParameters['id']!,
          contentId: state.pathParameters['contentId'],
        ),
      ),
      GoRoute(
        path: '/workspaces/:id/events/new',
        builder: (context, state) =>
            EventFormScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/events/:eventId/edit',
        builder: (context, state) => EventFormScreen(
          workspaceId: state.pathParameters['id']!,
          eventId: state.pathParameters['eventId'],
        ),
      ),
      GoRoute(
        path: '/workspaces/:id/events/:eventId/attendance',
        builder: (context, state) => EventAttendanceScreen(
          workspaceId: state.pathParameters['id']!,
          eventId: state.pathParameters['eventId']!,
        ),
      ),
      GoRoute(
        path: '/workspaces/:id/events/:eventId',
        builder: (context, state) => EventDetailScreen(
          workspaceId: state.pathParameters['id']!,
          eventId: state.pathParameters['eventId']!,
        ),
      ),
      GoRoute(
        path: '/workspaces/:id/events',
        builder: (context, state) =>
            EventsScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/community/:postId',
        builder: (context, state) => PostDetailScreen(
          workspaceId: state.pathParameters['id']!,
          postId: state.pathParameters['postId']!,
        ),
      ),
      GoRoute(
        path: '/workspaces/:id/moderation',
        builder: (context, state) =>
            ModerationScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/approvals',
        builder: (context, state) =>
            CampaignApprovalsScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/members/bulk',
        builder: (context, state) =>
            BulkAddMembersScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/members',
        builder: (context, state) =>
            WorkspaceMembersScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/settings',
        builder: (context, state) =>
            WorkspaceSettingsScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id/admin',
        builder: (context, state) =>
            WorkspaceAdminScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workspaces/:id',
        builder: (context, state) =>
            WorkspaceHomeScreen(workspaceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/home/history',
        builder: (context, state) => const JapHistoryScreen(),
      ),
      GoRoute(
        path: '/history',
        builder: (context, state) => const JapHistoryScreen(),
      ),
      GoRoute(
        path: '/home/goals',
        builder: (context, state) => const GoalsScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return DigiMalaScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavigatorHomeKey,
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorMalaKey,
            routes: [
              GoRoute(
                path: '/mala',
                builder: (context, state) => const MalaScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorDashboardKey,
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorCommunityKey,
            routes: [
              GoRoute(
                path: '/community',
                builder: (context, state) => const CommunityScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorProfileKey,
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
