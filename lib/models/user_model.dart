// ═══════════════════════════════════════════════════════
// USER MODEL
// Represents the authenticated user in the application.
// ═══════════════════════════════════════════════════════

import 'package:firebase_auth/firebase_auth.dart';

class AppUser {
  // ─── Identity ────────────────────────────────────────
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;

  // ─── Constructor ─────────────────────────────────────
  AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
  });

  // ─── Factory: Firebase User to AppUser ───────────────
  factory AppUser.fromFirebase(User user) {
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      photoUrl: user.photoURL,
    );
  }
}
