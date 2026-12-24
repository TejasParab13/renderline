// ═══════════════════════════════════════════════════════
// TEAM MODEL
// Represents a team (room) and its associated Google Sheet.
// ═══════════════════════════════════════════════════════

class Team {
  // ─── Core Properties ─────────────────────────────────
  final String teamId;
  final String teamName;
  final String createdBy;

  // ─── Google Workspace Links ──────────────────────────
  final String sheetId;
  final String sheetUrl;

  // ─── Access Control ──────────────────────────────────
  final String inviteCode;

  // ─── Constructor ─────────────────────────────────────
  Team({
    required this.teamId,
    required this.teamName,
    required this.sheetId,
    required this.sheetUrl,
    required this.inviteCode,
    required this.createdBy,
  });

  // ─── Serialization: Map to Model ─────────────────────
  factory Team.fromMap(Map<String, dynamic> map) {
    return Team(
      teamId: map['teamId']?.toString() ?? '',
      teamName: map['teamName']?.toString() ?? '',
      sheetId: map['sheetId']?.toString() ?? '',
      sheetUrl: map['sheetUrl']?.toString() ?? '',
      inviteCode: map['inviteCode']?.toString() ?? '',
      createdBy: map['createdBy']?.toString() ?? '',
    );
  }

  // ─── Serialization: Model to Map ─────────────────────
  Map<String, dynamic> toMap() {
    return {
      'teamId': teamId,
      'teamName': teamName,
      'sheetId': sheetId,
      'sheetUrl': sheetUrl,
      'inviteCode': inviteCode,
      'createdBy': createdBy,
    };
  }
}
