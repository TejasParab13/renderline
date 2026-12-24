// ═══════════════════════════════════════════════════════
// APP CONSTANTS
// Centralized configuration values used across the app.
// ═══════════════════════════════════════════════════════

class AppConstants {
  // ─── App Info ────────────────────────────────────────
  static const String appName = 'RenderLine';
  static const String appVersion = '1.0.0';

  // ─── Google Drive ────────────────────────────────────
  static const String driveRootFolderName = 'RenderLine Teams';

  // ─── Task Statuses ───────────────────────────────────
  static const String statusPending = 'pending';
  static const String statusWorkedOn = 'worked on';
  static const String statusDone = 'done';

  // ─── Approval Statuses ───────────────────────────────
  static const String approvedBlank = '';
  static const String approvedSubmitted = 'submitted';
  static const String approvedApproved = 'approved';
  static const String approvedRevision = 'revision';

  // ─── User Roles ──────────────────────────────────────
  static const String roleDistributor = 'distributor';
  static const String roleEditor = 'editor';

  // ─── Sheet Tab Names ─────────────────────────────────
  static const String tabActiveQueue = 'Active_Queue';
  static const String tabRecentCompleted = 'Recent_Completed';
  static const String tabArchive = 'Archive';
}
