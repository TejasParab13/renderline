String getTimeAgo(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date);
  if (diff.inDays > 0) return '${diff.inDays}d ago';
  if (diff.inHours > 0) return '${diff.inHours}h ago';
  if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
  return 'Just now';
}

/// "Due in 3h", "Due in 2d", "Overdue by 1h", or "Due now".
String getDeadlineStatus(DateTime? deadline) {
  if (deadline == null) return '';
  final now = DateTime.now();
  final diff = deadline.difference(now);

  if (diff.isNegative) {
    final over = now.difference(deadline);
    return 'Overdue by ${_formatDuration(over)}';
  }
  if (diff.inSeconds < 60) return 'Due now';
  return 'Due in ${_formatDuration(diff)}';
}

bool isOverdue(DateTime? deadline) {
  if (deadline == null) return false;
  return deadline.isBefore(DateTime.now());
}

String formatDeadline(DateTime? deadline) {
  if (deadline == null) return '';
  final d = deadline;
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final min = d.minute.toString().padLeft(2, '0');
  final ampm = d.hour >= 12 ? 'PM' : 'AM';
  return '${d.day}/${d.month}/${d.year} $hour:$min $ampm';
}

String _formatDuration(Duration d) {
  if (d.inDays > 0) return '${d.inDays}d';
  if (d.inHours > 0) return '${d.inHours}h';
  if (d.inMinutes > 0) return '${d.inMinutes}m';
  return '${d.inSeconds}s';
}
