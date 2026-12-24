import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/team_model.dart';

class MembershipService {
  MembershipService._internal();
  static final MembershipService instance = MembershipService._internal();
  factory MembershipService() => instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> addMemberToTeam(
    String userId,
    String teamId,
    String role, {
    Team? team,
  }) async {
    debugPrint(
      '🔍 [MembershipService] Adding user $userId to team $teamId as $role',
    );
    try {
      await _firestore.collection('memberships').doc().set({
        'userId': userId,
        'teamId': teamId,
        'role': role,
        if (team != null) 'team': team.toMap(),
      });
      debugPrint('✅ [MembershipService] Member added successfully.');
    } catch (e) {
      debugPrint('❌ [MembershipService] Error adding member: $e');
      rethrow;
    }
  }

  Future<void> removeMemberFromTeam(String userId, String teamId) async {
    debugPrint(
      '🔍 [MembershipService] Removing user $userId from team $teamId',
    );
    try {
      final query = await _firestore
          .collection('memberships')
          .where('userId', isEqualTo: userId)
          .where('teamId', isEqualTo: teamId)
          .get();

      for (var doc in query.docs) {
        await doc.reference.delete();
      }
      debugPrint('✅ [MembershipService] Member removed successfully.');
    } catch (e) {
      debugPrint('❌ [MembershipService] Error removing member: $e');
      rethrow;
    }
  }

  Future<bool> isUserMember(String userId, String teamId) async {
    final query = await _firestore
        .collection('memberships')
        .where('userId', isEqualTo: userId)
        .where('teamId', isEqualTo: teamId)
        .limit(1)
        .get();

    return query.docs.isNotEmpty;
  }

  Future<String> getUserRole(String userId, String teamId) async {
    debugPrint(
      '🔍 [MembershipService] Fetching role for user $userId in team $teamId',
    );
    try {
      final query = await _firestore
          .collection('memberships')
          .where('userId', isEqualTo: userId)
          .where('teamId', isEqualTo: teamId)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return 'editor';
      return query.docs.first['role'] ?? 'editor';
    } catch (e) {
      debugPrint('❌ [MembershipService] Error fetching role: $e');
      return 'editor';
    }
  }

  Future<List<Map<String, dynamic>>> getTeamMembers(String teamId) async {
    debugPrint('🔍 [MembershipService] Fetching members for team: $teamId');
    try {
      final memberships = await _firestore
          .collection('memberships')
          .where('teamId', isEqualTo: teamId)
          .get();

      final members = <Map<String, dynamic>>[];

      for (var doc in memberships.docs) {
        final userId = doc['userId'];
        final role = doc['role'] ?? 'editor';

        final userDoc = await _firestore.collection('users').doc(userId).get();
        String name = 'Unknown';
        String email = '';
        String photoUrl = '';

        if (userDoc.exists) {
          name = userDoc['displayName'] ?? 'Unknown';
          email = userDoc['email'] ?? '';
          photoUrl = userDoc['photoUrl'] ?? '';
        }

        members.add({
          'userId': userId,
          'name': name,
          'email': email,
          'photoUrl': photoUrl,
          'role': role,
        });
      }

      debugPrint('✅ [MembershipService] Found ${members.length} members');
      return members;
    } catch (e) {
      debugPrint('❌ [MembershipService] Error fetching members: $e');
      return [];
    }
  }
}
