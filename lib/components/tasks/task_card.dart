import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/task_model.dart';
import '../../providers/team_provider.dart';
import '../../utils/date_formatter.dart';
import 'status_badge.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback onTap;

  const TaskCard({super.key, required this.task, required this.onTap});

  String _getInitials(String name) {
    if (name.trim().isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.trim()[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDone = task.status.toLowerCase() == 'done';
    final title = task.projectTitle.isNotEmpty
        ? task.projectTitle
        : task.description;

    // Only rebuild this card when the assigned member's photo URL changes.
    final photoUrl = context.select<TeamProvider, String>(
      (tp) => tp.getMemberPhotoUrl(task.assignedToEmail),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: scheme.surface,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: Colors.black.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : null,
                          color: isDone
                              ? scheme.onSurfaceVariant
                              : scheme.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: task.status, fontSize: 9),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: scheme.primaryContainer,
                      backgroundImage: photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      child: photoUrl.isEmpty
                          ? Text(
                              _getInitials(task.assignedToName),
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        task.assignedToName.isNotEmpty
                            ? task.assignedToName
                            : 'Unassigned',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                if (task.deadline != null)
                  _TimelineRow(task: task)
                else
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Added ${getTimeAgo(task.createdAt)}',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final Task task;
  const _TimelineRow({required this.task});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final start = task.createdAt;
    final end = task.deadline!;
    final isDone = task.status.toLowerCase() == 'done';
    final overdue = now.isAfter(end) && !isDone;

    final total = end.difference(start).inSeconds;
    final elapsed = now.difference(start).inSeconds;

    double progress;
    if (total <= 0) {
      progress = 1.0;
    } else {
      progress = (elapsed / total).clamp(0.0, 1.0);
    }

    final remaining = end.difference(now);

    Color barColor;
    if (isDone) {
      barColor = Colors.green;
    } else if (overdue) {
      barColor = Colors.red;
    } else if (total > 0 && remaining.inSeconds <= total * 0.25) {
      barColor = Colors.orange;
    } else {
      barColor = scheme.primary;
    }

    return Row(
      children: [
        Icon(
          Icons.access_time_rounded,
          size: 14,
          color: scheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          'Added ${getTimeAgo(task.createdAt)}',
          style: GoogleFonts.inter(
            fontSize: 11,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: Colors.grey.withValues(alpha: 0.18),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Icon(
          Icons.event_outlined,
          size: 14,
          color: overdue ? Colors.red : scheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          _dueLabel(overdue: overdue, done: isDone, remaining: remaining),
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: overdue || isDone ? FontWeight.w600 : FontWeight.w400,
            color: overdue
                ? Colors.red
                : isDone
                ? Colors.green
                : scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  String _dueLabel({
    required bool overdue,
    required bool done,
    required Duration remaining,
  }) {
    if (done) return 'Completed';
    if (overdue) {
      return '${_fmt(remaining.abs())} overdue';
    }
    if (remaining.inSeconds < 60) return 'Due now';
    return '${_fmt(remaining)} left';
  }

  String _fmt(Duration d) {
    if (d.inDays > 0) return '${d.inDays}d';
    if (d.inHours > 0) return '${d.inHours}h';
    if (d.inMinutes > 0) return '${d.inMinutes}m';
    return '${d.inSeconds}s';
  }
}
