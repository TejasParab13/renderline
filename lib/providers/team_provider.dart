import 'dart:async';

import 'package:flutter/material.dart';

import '../models/team_model.dart';
import '../services/auth/auth_service.dart';
import '../services/firebase/membership_service.dart';
import '../services/firebase/team_service.dart';
import '../services/google_workspace/drive_service.dart';

class TeamProvider with ChangeNotifier {
  final TeamService _teamService = TeamService();
  final MembershipService _membershipService = MembershipService();
  final AuthService _authService = AuthService();

  List<Team> _teams = [];
  Team? _selectedTeam;
  String _userRole = 'editor';
  bool _isLoading = false;

  StreamSubscription<List<Team>>? _teamsSub;
  String? _loadedUserId;

  final Map<String, String> _memberPhotoUrls = {};

  List<Team> get teams => _teams;
  Team? get selectedTeam => _selectedTeam;
  String get userRole => _userRole;
  bool get isLoading => _isLoading;

  String getMemberPhotoUrl(String email) =>
      _memberPhotoUrls[email.toLowerCase()] ?? '';

  void loadTeams(String userId) {
    if (_loadedUserId == userId && _teamsSub != null) return;

    _teamsSub?.cancel();
    _loadedUserId = userId;
    _isLoading = true;
    notifyListeners();

    _teamsSub = _teamService.getUserTeamsStream(userId).listen((teams) {
      _teams = teams;
      _isLoading = false;
      notifyListeners();
    });
  }

  void selectTeam(Team team) {
    _selectedTeam = team;
    notifyListeners();
  }

  Future<void> loadUserRole(String userId, String teamId) async {
    _userRole = await _membershipService.getUserRole(userId, teamId);
    notifyListeners();
  }

  Future<Team?> createTeam({
    required String teamName,
    required String sheetId,
    required String sheetUrl,
    required String createdBy,
  }) async {
    try {
      final team = await _teamService.createTeam(
        teamName: teamName,
        sheetId: sheetId,
        sheetUrl: sheetUrl,
        createdBy: createdBy,
      );

      _selectedTeam = team;
      _userRole = 'distributor';
      notifyListeners();

      return team;
    } catch (e) {
      debugPrint('❌ [TeamProvider] Error creating team: $e');
      return null;
    }
  }

  Future<bool> updateTeam(String teamId, String newName) async {
    try {
      await _teamService.updateTeam(teamId, newName);

      final index = _teams.indexWhere((t) => t.teamId == teamId);
      if (index != -1) {
        _teams[index] = Team(
          teamId: _teams[index].teamId,
          teamName: newName,
          sheetId: _teams[index].sheetId,
          sheetUrl: _teams[index].sheetUrl,
          inviteCode: _teams[index].inviteCode,
          createdBy: _teams[index].createdBy,
        );

        if (_selectedTeam?.teamId == teamId) {
          _selectedTeam = _teams[index];
        }
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('❌ [TeamProvider] Error updating team: $e');
      return false;
    }
  }

  Future<bool> deleteTeam(String teamId) async {
    try {
      Team? team;
      for (final t in _teams) {
        if (t.teamId == teamId) {
          team = t;
          break;
        }
      }
      team ??= _selectedTeam?.teamId == teamId ? _selectedTeam : null;

      final driveApi = _authService.driveApi;
      if (driveApi != null && team != null) {
        final driveService = DriveService(driveApi);

        // Delete the sheet first (if the folder delete fails, the sheet is gone).
        if (team.sheetId.isNotEmpty) {
          await driveService.deleteFile(team.sheetId);
        }
        // Then delete the team folder itself.
        if (team.teamName.isNotEmpty) {
          await driveService.deleteTeamFolder(team.teamName);
        }
      }

      await _teamService.deleteTeam(teamId);

      _teams.removeWhere((t) => t.teamId == teamId);
      if (_selectedTeam?.teamId == teamId) {
        _selectedTeam = null;
      }
      notifyListeners();

      return true;
    } catch (e) {
      debugPrint('❌ [TeamProvider] Error deleting team: $e');
      return false;
    }
  }

  Future<bool> joinTeam({
    required String userId,
    required String inviteCode,
  }) async {
    try {
      final team = await _teamService.getTeamByInviteCode(inviteCode);
      if (team == null) return false;

      final isMember = await _membershipService.isUserMember(
        userId,
        team.teamId,
      );
      if (!isMember) {
        await _membershipService.addMemberToTeam(
          userId,
          team.teamId,
          'editor',
          team: team,
        );
      }

      final driveApi = _authService.driveApi;
      if (driveApi != null) {
        final driveService = DriveService(driveApi);
        final userEmail = _authService.currentUser?.email;
        if (userEmail != null) {
          await driveService.shareFileWithUser(team.sheetId, userEmail);
        }
      } else {
        debugPrint(
          '⚠️ [TeamProvider] Drive not initialized; sheet not shared.',
        );
      }

      _loadedUserId = null;
      _teamsSub?.cancel();
      _teamsSub = null;
      loadTeams(userId);
      return true;
    } catch (e) {
      debugPrint('❌ [TeamProvider] Error joining team: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getTeamMembers(String teamId) async {
    try {
      final members = await _membershipService.getTeamMembers(teamId);

      bool changed = false;
      for (final m in members) {
        final email = (m['email'] ?? '').toString().toLowerCase();
        final photo = (m['photoUrl'] ?? '').toString();
        if (email.isNotEmpty && _memberPhotoUrls[email] != photo) {
          _memberPhotoUrls[email] = photo;
          changed = true;
        }
      }
      if (changed) notifyListeners();

      return members;
    } catch (e) {
      debugPrint('❌ [TeamProvider] Error fetching members: $e');
      return [];
    }
  }

  @override
  void dispose() {
    _teamsSub?.cancel();
    super.dispose();
  }
}
