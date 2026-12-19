import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/auth/domain/auth_models.dart';
import '../../../features/auth/providers/auth_controller.dart';
import '../../../l10n/localization_extensions.dart';
import '../providers/home_controller.dart';
import 'widgets/home_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(homeControllerProvider);
    final session = ref.watch(authControllerProvider).session;
    final user = session.user;
    final isGuest = session.status == AuthSessionStatus.guest;
    final name = isGuest ? l10n.guest : user?.fullName ?? 'Mukesh';
    final initials = isGuest ? 'G' : user?.initials ?? 'M';
    final workspaceLabel = state.workspace?.name ?? l10n.personal;

    return RefreshIndicator(
      onRefresh: () => ref.read(homeControllerProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          HomeHeader(
            greeting: _greeting(context),
            name: name,
            initials: initials,
            workspaceLabel: workspaceLabel,
          ),
          const SizedBox(height: 16),
          DailyProgressCard(state: state),
          const SizedBox(height: 12),
          StartJapCard(state: state),
          const SizedBox(height: 12),
          const QuickActionsGrid(),
          const SizedBox(height: 18),
          Text(
            l10n.myWorkspace,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          WorkspacePreviewCard(workspace: state.workspace),
          const SizedBox(height: 12),
          const DailyMantraCard(),
          const SizedBox(height: 12),
          UpcomingActivityCard(activity: state.upcomingActivity),
          const SizedBox(height: 12),
          WeeklyProgressView(state: state),
        ],
      ),
    );
  }

  String _greeting(BuildContext context) {
    final hour = DateTime.now().hour;
    final l10n = context.l10n;
    if (hour < 12) {
      return l10n.goodMorning;
    }
    if (hour < 17) {
      return l10n.goodAfternoon;
    }
    return l10n.goodEvening;
  }
}
