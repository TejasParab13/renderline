import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../components/common/info_row.dart';
import '../../components/tasks/status_badge.dart';
import '../../models/task_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/task_provider.dart';
import '../../providers/team_provider.dart';
import '../../utils/date_formatter.dart';
import 'create_task_page.dart';

class TaskDetailPage extends StatefulWidget {
  final Task task;
  const TaskDetailPage({super.key, required this.task});

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  bool _isActionLoading = false;

  Future<void> _openEditPage(BuildContext context, Task task) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreateTaskPage(initialTask: task)),
    );
  }

  void _confirmDelete(BuildContext context, Task task) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final success = await context.read<TaskProvider>().deleteTask(
                task.taskId,
              );
              if (!dialogContext.mounted) return;
              navigator.pop(dialogContext);
              if (success && mounted) navigator.pop();
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _linkSection(String title, String link) {
    if (link.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final url = Uri.parse(link);
            if (await canLaunchUrl(url)) await launchUrl(url);
          },
          child: Row(
            children: [
              const Icon(Icons.link, color: Colors.blue, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  link,
                  style: GoogleFonts.inter(
                    color: Colors.blue,
                    decoration: TextDecoration.underline,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final auth = context.watch<AuthProvider>();
    final teamProvider = context.watch<TeamProvider>();
    final isDistributor = teamProvider.userRole == 'distributor';

    final task = taskProvider.tasks.firstWhere(
      (t) => t.taskId == widget.task.taskId,
      orElse: () => widget.task,
    );

    final canEdit = isDistributor && task.status != 'done';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        actions: [
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit task',
              onPressed: () => _openEditPage(context, task),
            ),
          if (isDistributor)
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Delete task',
              onPressed: () => _confirmDelete(context, task),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusBadge(status: task.status),
            const SizedBox(height: 24),
            if (task.projectTitle.isNotEmpty) ...[
              Text(
                'Project',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(task.projectTitle, style: GoogleFonts.inter(fontSize: 15)),
              const SizedBox(height: 24),
            ],
            Text(
              'Description',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(task.description, style: GoogleFonts.inter(fontSize: 15)),
            const SizedBox(height: 24),
            _linkSection('Raw Link', task.rawLink),
            _linkSection('Final Link', task.finalLink),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InfoRow(label: 'Assigned To', value: task.assignedToName),
                    InfoRow(label: 'Email', value: task.assignedToEmail),
                    if (task.currentWorkerName.isNotEmpty) ...[
                      const Divider(),
                      InfoRow(
                        label: 'Current Worker',
                        value: task.currentWorkerName,
                      ),
                      InfoRow(
                        label: 'Worker Email',
                        value: task.currentWorkerEmail,
                      ),
                    ],
                    const Divider(),
                    InfoRow(
                      label: 'Created',
                      value: getTimeAgo(task.createdAt),
                    ),
                    InfoRow(
                      label: 'Updated',
                      value: getTimeAgo(task.updatedAt),
                    ),
                    if (task.deadline != null) ...[
                      const Divider(),
                      InfoRow(
                        label: 'Deadline',
                        value:
                            '${formatDeadline(task.deadline)} (${getDeadlineStatus(task.deadline)})',
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            if (task.status == 'pending' && !isDistributor)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: _isActionLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.play_arrow),
                  label: Text(_isActionLoading ? 'Claiming...' : 'Claim Task'),
                  onPressed: _isActionLoading || !taskProvider.isOnline
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final navigator = Navigator.of(context);
                          setState(() => _isActionLoading = true);
                          final success = await taskProvider.claimTask(
                            task: task,
                            workerName: auth.user?.displayName ?? 'Unknown',
                            workerEmail: auth.user?.email ?? '',
                          );
                          if (!mounted) return;
                          setState(() => _isActionLoading = false);
                          if (success) {
                            navigator.pop();
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Task claimed successfully!'),
                              ),
                            );
                          } else {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Failed to claim task. It may already be taken.',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            if (task.status == 'worked on' &&
                task.currentWorkerEmail == auth.user?.email)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: _isActionLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.check_circle),
                  label: Text(
                    _isActionLoading ? 'Completing...' : 'Mark as Completed',
                  ),
                  onPressed: _isActionLoading
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final navigator = Navigator.of(context);
                          setState(() => _isActionLoading = true);
                          final success = await taskProvider.markTaskDone(task);
                          if (!mounted) return;
                          setState(() => _isActionLoading = false);
                          if (success) {
                            navigator.pop();
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Task marked as done!'),
                              ),
                            );
                          } else {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Failed to mark task as done.'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
