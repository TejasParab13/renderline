// ═══════════════════════════════════════════════════════
// USER SERVICE
// Handles the 'users' collection in Firestore.
// Stores basic profile info synced from Firebase Auth.
// ═══════════════════════════════════════════════════════

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';

class UserService {
  // ─── Singleton Pattern ───────────────────────────────
  UserService._internal();
  static final UserService instance = UserService._internal();
  factory UserService() => instance;

  // ─── Dependencies ────────────────────────────────────
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  //  PUBLIC: USER PROFILE OPERATIONS
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  /// Saves or updates the user's profile in Firestore.
  /// Uses merge: true so it doesn't overwrite existing data.
  Future<void> saveUserProfile(AppUser user) async {
    print('🔍 [UserService] Saving profile for: ${user.uid}');
    try {
      await _firestore.collection('users').doc(user.uid).set({
        'displayName': user.displayName,
        'email': user.email,
        'photoUrl': user.photoUrl,
        'uid': user.uid,
      }, SetOptions(merge: true));

      print('✅ [UserService] Profile saved successfully.');
    } catch (e) {
      print('❌ [UserService] Error saving profile: $e');
      rethrow;
    }
  }
}
