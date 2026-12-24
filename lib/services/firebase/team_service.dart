import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../models/team_model.dart';
import 'membership_service.dart';

class TeamService {
  TeamService._internal();
  static final TeamService instance = TeamService._internal();
  factory TeamService() => instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MembershipService _membershipService = MembershipService();
  final _uuid = const Uuid();

  Stream<List<Team>> getUserTeamsStream(String userId) {
    return _firestore
        .collection('memberships')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          // Fast path: membership docs now carry a denormalized team map.
          final teams = <Team>[];
          for (final doc in snapshot.docs) {
            final teamMap = doc.data()['team'];
            if (teamMap is Map<String, dynamic>) {
              teams.add(Team.fromMap(teamMap));
            }
          }
          if (teams.isNotEmpty) return teams;
          // Fallback for legacy memberships that predate the denormalization.
          return null;
        })
        .asyncMap((teams) async {
          if (teams != null) return teams;
          // Legacy path: N+1 lookup. Will only run once per legacy team.
          final snapshot = await _firestore
              .collection('memberships')
              .where('userId', isEqualTo: userId)
              .get();
          final result = <Team>[];
          for (final doc in snapshot.docs) {
            final teamId = doc['teamId'];
            final teamDoc = await _firestore
                .collection('teams')
                .doc(teamId)
                .get();
            if (teamDoc.exists) {
              result.add(
                Team.fromMap({'teamId': teamDoc.id, ...teamDoc.data()!}),
              );
            }
          }
          return result;
        });
  }

  Future<Team> createTeam({
    required String teamName,
    required String sheetId,
    required String sheetUrl,
    required String createdBy,
  }) async {
    final teamId = _uuid.v4();
    final inviteCode = _generateInviteCode(teamName);
    final team = Team(
      teamId: teamId,
      teamName: teamName,
      sheetId: sheetId,
      sheetUrl: sheetUrl,
      inviteCode: inviteCode,
      createdBy: createdBy,
    );

    await _firestore.collection('teams').doc(teamId).set(team.toMap());

    await _membershipService.addMemberToTeam(
      createdBy,
      teamId,
      'distributor',
      team: team,
    );

    return team;
  }

  Future<void> updateTeam(String teamId, String newName) async {
    await _firestore.collection('teams').doc(teamId).update({
      'teamName': newName,
    });
    // Update denormalized copies in memberships.
    final memberships = await _firestore
        .collection('memberships')
        .where('teamId', isEqualTo: teamId)
        .get();
    for (final doc in memberships.docs) {
      await doc.reference.update({'team.teamName': newName});
    }
  }

  Future<void> deleteTeam(String teamId) async {
    final memberships = await _firestore
        .collection('memberships')
        .where('teamId', isEqualTo: teamId)
        .get();
    for (final doc in memberships.docs) {
      await doc.reference.delete();
    }
    await _firestore.collection('teams').doc(teamId).delete();
  }

  Future<Team?> getTeamByInviteCode(String inviteCode) async {
    final query = await _firestore
        .collection('teams')
        .where('inviteCode', isEqualTo: inviteCode.toUpperCase())
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    return Team.fromMap({
      'teamId': query.docs.first.id,
      ...query.docs.first.data(),
    });
  }

  String _generateInviteCode(String teamName) {
    final clean = teamName
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
        .toUpperCase();
    final prefix = clean.length >= 4
        ? clean.substring(0, 4)
        : clean.padRight(4, 'X');
    final suffix = _uuid.v4().substring(0, 3).toUpperCase();
    return '$prefix-$suffix';
  }
}
