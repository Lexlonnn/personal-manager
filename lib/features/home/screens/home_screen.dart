import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/service_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/date_chip.dart';
import '../../../core/widgets/empty_state.dart';
import '../../deadlines/providers/deadline_providers.dart';
import '../../projects/screens/project_detail_screen.dart';

/// Home screen with Overdue / Today / Upcoming tabs.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lexlonnn',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Your Personal Command Center',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedText,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const TabBar(
            tabs: [
              Tab(text: 'Overdue'),
              Tab(text: 'Today'),
              Tab(text: 'Upcoming'),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [
                _OverdueTab(),
                _TodayTab(),
                _UpcomingTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverdueTab extends ConsumerWidget {
  const _OverdueTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deadlinesAsync = ref.watch(overdueDeadlinesProvider);

    return deadlinesAsync.when(
      data: (deadlines) {
        if (deadlines.isEmpty) {
          return const EmptyState(
            icon: Icons.check_circle_outline_rounded,
            title: 'Nothing overdue',
            subtitle: 'You\'re all caught up!',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          itemCount: deadlines.length,
          itemBuilder: (context, index) => _DeadlineCard(
            deadline: deadlines[index],
            ref: ref,
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _TodayTab extends ConsumerWidget {
  const _TodayTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deadlinesAsync = ref.watch(todayDeadlinesProvider);

    return deadlinesAsync.when(
      data: (deadlines) {
        if (deadlines.isEmpty) {
          return const EmptyState(
            icon: Icons.today_rounded,
            title: 'No deadlines today',
            subtitle: 'Enjoy your day!',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          itemCount: deadlines.length,
          itemBuilder: (context, index) => _DeadlineCard(
            deadline: deadlines[index],
            ref: ref,
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _UpcomingTab extends ConsumerWidget {
  const _UpcomingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deadlinesAsync = ref.watch(upcomingDeadlinesProvider);

    return deadlinesAsync.when(
      data: (deadlines) {
        if (deadlines.isEmpty) {
          return const EmptyState(
            icon: Icons.upcoming_rounded,
            title: 'No upcoming deadlines',
            subtitle: 'Plan ahead to stay on track',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          itemCount: deadlines.length,
          itemBuilder: (context, index) => _DeadlineCard(
            deadline: deadlines[index],
            ref: ref,
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

/// Card showing a deadline with project/workspace context.
class _DeadlineCard extends StatelessWidget {
  final Deadline deadline;
  final WidgetRef ref;

  const _DeadlineCard({
    required this.deadline,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DeadlineContext>(
      future: _loadContext(),
      builder: (context, snapshot) {
        final ctx = snapshot.data;
        return AppCard(
          onTap: ctx != null
              ? () async {
                  if (ctx.isSecure) {
                    final auth = ref.read(authServiceProvider);
                    final success = await auth.authenticate();
                    if (!success) return;
                  }
                  if (!context.mounted) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ProjectDetailScreen(projectId: deadline.projectId),
                    ),
                  );
                }
              : null,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deadline.title,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (ctx != null)
                      Text(
                        '${ctx.projectName} • ${ctx.workspaceName}',
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        DateChip(date: deadline.deadlineDate, hasTime: deadline.hasTime),
                        if (deadline.hasTime)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.cardSurface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.mutedText.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 14,
                                  color: AppColors.secondaryText,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  AppDateUtils.formatTime(deadline.deadlineDate),
                                  style: const TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppDateUtils.daysRemainingText(deadline.deadlineDate),
                    style: TextStyle(
                      color: AppDateUtils.isOverdue(deadline.deadlineDate, hasTime: deadline.hasTime)
                          ? AppColors.error
                          : AppColors.primaryAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (AppDateUtils.isOverdue(deadline.deadlineDate, hasTime: deadline.hasTime)) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final db = ref.read(databaseProvider);
                        final notifService = ref.read(notificationServiceProvider);
                        await db.markDeadlineCompleted(deadline.id);
                        await notifService.cancelDeadlineNotifications(deadline.id);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.all(4.0),
                        child: Icon(Icons.check_circle_outline_rounded,
                            size: 20, color: AppColors.mutedText),
                      ),
                    ),
                  ] else if (deadline.hasTime) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        if (ctx == null) return;
                        final notifService = ref.read(notificationServiceProvider);
                        await notifService.snoozeDeadline(
                          deadlineId: deadline.id,
                          projectName: ctx.projectName,
                          deadlineTitle: deadline.title,
                          dueDate: deadline.deadlineDate,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Snoozed! You will be reminded 5 mins before.')),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.all(4.0),
                        child: Icon(Icons.notifications_paused_rounded,
                            size: 20, color: AppColors.mutedText),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<_DeadlineContext> _loadContext() async {
    final db = ref.read(databaseProvider);
    try {
      final project = await db.getProjectById(deadline.projectId);
      final workspace = await db.getWorkspaceById(project.workspaceId);
      return _DeadlineContext(
        projectName: project.name,
        workspaceName: workspace.name,
        isSecure: workspace.isSecure,
      );
    } catch (_) {
      return _DeadlineContext(
          projectName: 'Unknown', workspaceName: 'Unknown', isSecure: false);
    }
  }
}

class _DeadlineContext {
  final String projectName;
  final String workspaceName;
  final bool isSecure;

  _DeadlineContext({
    required this.projectName,
    required this.workspaceName,
    required this.isSecure,
  });
}
