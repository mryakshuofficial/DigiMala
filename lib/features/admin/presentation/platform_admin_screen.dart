import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/supabase_sync_service.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../l10n/localization_extensions.dart';
import '../../auth/providers/auth_controller.dart';
import '../../workspace/presentation/widgets/campaign_widgets.dart'
    show formatCount;

class PlatformAdminScreen extends ConsumerStatefulWidget {
  const PlatformAdminScreen({super.key});

  @override
  ConsumerState<PlatformAdminScreen> createState() =>
      _PlatformAdminScreenState();
}

class _PlatformAdminScreenState extends ConsumerState<PlatformAdminScreen> {
  var _tabIndex = 0;
  var _loading = false;
  String? _error;
  Map<String, Object?>? _overview;
  List<Map<String, Object?>> _users = const [];
  List<Map<String, Object?>> _workspaces = const [];
  List<Map<String, Object?>> _reports = const [];
  List<Map<String, Object?>> _auditLogs = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final backend = ref.read(backendEnvironmentProvider);
    final user = ref.read(authControllerProvider).session.user;
    if (!backend.canUseSupabase || !(user?.isSuperAdmin ?? false)) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final sync = ref.read(supabaseSyncServiceProvider);
      final results = await Future.wait<Object?>([
        sync.adminPlatformOverview(),
        sync.adminListUsers(),
        sync.adminListWorkspaces(),
        sync.adminListReports(),
        sync.adminListAuditLogs(),
      ]);
      if (!mounted) return;
      setState(() {
        _overview = results[0] as Map<String, Object?>?;
        _users = results[1] as List<Map<String, Object?>>;
        _workspaces = results[2] as List<Map<String, Object?>>;
        _reports = results[3] as List<Map<String, Object?>>;
        _auditLogs = results[4] as List<Map<String, Object?>>;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final backend = ref.watch(backendEnvironmentProvider);
    final user = ref.watch(authControllerProvider).session.user;
    final enabled =
        (backend.canUseSupabase || backend.canUseRemote) &&
        (user?.isSuperAdmin ?? false);

    if (!enabled) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.platformAdmin)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.lock_outline_rounded),
                title: Text(l10n.notAllowed),
                subtitle: Text(
                  backend.canUseSupabase || backend.canUseRemote
                      ? 'Server-verified SUPER_ADMIN role required.'
                      : l10n.localOnly,
                ),
              ),
            ),
            _LockedTile(label: l10n.overview, icon: Icons.dashboard_rounded),
            _LockedTile(label: l10n.activeUsers, icon: Icons.people_rounded),
            _LockedTile(
              label: l10n.workspaces,
              icon: Icons.account_tree_rounded,
            ),
            _LockedTile(
              label: l10n.reports,
              icon: Icons.report_problem_rounded,
            ),
            _LockedTile(label: l10n.suspended, icon: Icons.block_rounded),
            _LockedTile(
              label: l10n.globalCampaigns,
              icon: Icons.public_rounded,
            ),
            _LockedTile(
              label: l10n.systemHealth,
              icon: Icons.health_and_safety_rounded,
            ),
            _LockedTile(
              label: l10n.auditLogs,
              icon: Icons.receipt_long_rounded,
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.platformAdmin),
        actions: [
          IconButton(
            tooltip: l10n.retry,
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 0, label: Text(l10n.overview)),
                ButtonSegment(value: 1, label: Text(l10n.activeUsers)),
                ButtonSegment(value: 2, label: Text(l10n.workspaces)),
                ButtonSegment(value: 3, label: Text(l10n.reports)),
                ButtonSegment(value: 4, label: Text(l10n.auditLogs)),
              ],
              selected: {_tabIndex},
              onSelectionChanged: (value) =>
                  setState(() => _tabIndex = value.first),
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Card(
                child: ListTile(
                  leading: Icon(
                    Icons.error_outline_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(l10n.error),
                  subtitle: Text(_error!, maxLines: 2),
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: switch (_tabIndex) {
                0 => _buildOverview(l10n),
                1 => _buildUsers(l10n),
                2 => _buildWorkspaces(l10n),
                3 => _buildReports(l10n),
                _ => _buildAuditLogs(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverview(dynamic l10n) {
    final o = _overview ?? const <String, Object?>{};
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            _StatCard(
              label: l10n.activeUsers,
              value: '${o['active_users'] ?? 0} / ${o['users'] ?? 0}',
              icon: Icons.people_rounded,
            ),
            _StatCard(
              label: l10n.workspaces,
              value: '${o['workspaces'] ?? 0}',
              icon: Icons.account_tree_rounded,
            ),
            _StatCard(
              label: l10n.suspended,
              value: '${o['suspended_workspaces'] ?? 0}',
              icon: Icons.block_rounded,
            ),
            _StatCard(
              label: l10n.reports,
              value: '${o['open_reports'] ?? 0}',
              icon: Icons.report_problem_rounded,
            ),
            _StatCard(
              label: l10n.globalCampaigns,
              value: '${o['global_campaigns'] ?? 0}',
              icon: Icons.public_rounded,
            ),
            _StatCard(
              label: l10n.totalJap,
              value: formatCount((o['total_jap'] as num? ?? 0).toInt()),
              icon: Icons.self_improvement_rounded,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.health_and_safety_rounded),
            title: Text(l10n.systemHealth),
            subtitle: const Text('Supabase PostgreSQL + RLS Active'),
            trailing: const Icon(Icons.verified_user_rounded),
          ),
        ),
      ],
    );
  }

  Widget _buildUsers(dynamic l10n) {
    final currentId = ref.read(authControllerProvider).session.user?.id;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final u = _users[index];
        final id = u['id'] as String? ?? '';
        final status = u['status'] as String? ?? 'ACTIVE';
        final role = u['platform_role'] as String? ?? 'USER';
        final isSelf = id == currentId;
        final isSuspended = status == 'SUSPENDED';
        return Card(
          child: ListTile(
            leading: Icon(
              role == 'SUPER_ADMIN'
                  ? Icons.admin_panel_settings_rounded
                  : Icons.person_outline_rounded,
            ),
            title: Text(u['full_name'] as String? ?? 'User'),
            subtitle: Text(
              '${u['email'] ?? u['mobile'] ?? id} · $role · $status',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: isSelf
                ? const Chip(label: Text('You'))
                : TextButton(
                    onPressed: () async {
                      await ref
                          .read(supabaseSyncServiceProvider)
                          .adminSetUserStatus(
                            id,
                            isSuspended ? 'ACTIVE' : 'SUSPENDED',
                          );
                      await _load();
                    },
                    child: Text(isSuspended ? 'Restore' : 'Suspend'),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildWorkspaces(dynamic l10n) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      itemCount: _workspaces.length,
      itemBuilder: (context, index) {
        final ws = _workspaces[index];
        final id = ws['id'] as String? ?? '';
        final status = ws['status'] as String? ?? 'ACTIVE';
        final isSuspended = status == 'SUSPENDED';
        return Card(
          child: ListTile(
            leading: const Icon(Icons.temple_hindu_rounded),
            title: Text(ws['name'] as String? ?? 'Workspace'),
            subtitle: Text(
              '${ws['type'] ?? ''} · ${ws['code'] ?? ''} · $status',
            ),
            trailing: TextButton(
              onPressed: () async {
                await ref
                    .read(supabaseSyncServiceProvider)
                    .adminSetWorkspaceStatus(
                      id,
                      isSuspended ? 'ACTIVE' : 'SUSPENDED',
                    );
                await _load();
              },
              child: Text(isSuspended ? 'Activate' : 'Suspend'),
            ),
          ),
        );
      },
    );
  }

  Widget _buildReports(dynamic l10n) {
    if (_reports.isEmpty) {
      return Center(child: Text(l10n.noActivity));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      itemCount: _reports.length,
      itemBuilder: (context, index) {
        final rep = _reports[index];
        final id = rep['id'] as String? ?? '';
        final status = rep['status'] as String? ?? 'OPEN';
        return Card(
          child: ListTile(
            leading: const Icon(Icons.flag_rounded),
            title: Text(rep['reason'] as String? ?? 'Report'),
            subtitle: Text('Status: $status'),
            trailing: status == 'OPEN'
                ? PopupMenuButton<String>(
                    onSelected: (choice) async {
                      await ref
                          .read(supabaseSyncServiceProvider)
                          .adminResolveReport(
                            id,
                            choice == 'dismiss' ? 'DISMISSED' : 'ACTIONED',
                            hideTarget: choice == 'hide',
                          );
                      await _load();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'hide', child: Text('Hide Content')),
                      PopupMenuItem(value: 'dismiss', child: Text('Dismiss')),
                    ],
                  )
                : Text(status),
          ),
        );
      },
    );
  }

  Widget _buildAuditLogs() {
    if (_auditLogs.isEmpty) {
      return const Center(child: Text('No audit logs yet'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      itemCount: _auditLogs.length,
      itemBuilder: (context, index) {
        final log = _auditLogs[index];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.receipt_long_rounded),
            title: Text(log['action'] as String? ?? 'ACTION'),
            subtitle: Text(
              '${log['target_type'] ?? ''}: ${log['target_id'] ?? ''}\n${log['created_at'] ?? ''}',
            ),
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    style: Theme.of(context).textTheme.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _LockedTile extends StatelessWidget {
  const _LockedTile({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        enabled: false,
        leading: Icon(icon),
        title: Text(label),
        trailing: const Icon(Icons.lock_outline_rounded),
      ),
    );
  }
}
