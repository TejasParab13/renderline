import 'dart:async';

import 'package:flutter/material.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;

import '../models/user_model.dart';
import '../services/auth/auth_service.dart';
import '../services/firebase/user_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();

  AppUser? _user;
  bool _isLoading = false;
  String _errorMessage = '';
  bool _apisReconnecting = false;
  String? _profileRefreshedForUid;
  StreamSubscription<AppUser?>? _userSub;

  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  /// Synchronous auth check backed by FirebaseAuth (no async race with
  /// AuthGate's stream). Use this for routing/gating decisions.
  bool get isAuthenticated => _authService.currentUser != null;
  String? get uid => _authService.currentUser?.uid;

  drive.DriveApi? get driveApi => _authService.driveApi;
  sheets.SheetsApi? get sheetsApi => _authService.sheetsApi;

  // in AuthProvider constructor, inside the userStream listener:
  AuthProvider() {
    _userSub = _authService.userStream.listen((user) async {
      _user = user;
      notifyListeners();

      if (user != null && _authService.driveApi == null) {
        // Try to restore Drive/Sheets in the background (no prompt).
        await _authService.trySilentReauth();
        notifyListeners();
      }
    });
  }

  /// Lazily (re)connect Google Drive/Sheets APIs. Call this before any
  /// Drive/Sheets operation. Never called from the constructor so the
  /// login path is never blocked on a network round-trip.
  Future<void> ensureApisReady() async {
    if (_authService.driveApi != null && _authService.sheetsApi != null) return;
    if (_apisReconnecting) return;
    _apisReconnecting = true;
    try {
      await _authService.ensureApisInitialized();
    } finally {
      _apisReconnecting = false;
    }
  }

  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    final result = await _authService.signInWithGoogle();

    if (result == 'Logged In') {
      _user = _authService.appUser;
      _isLoading = false;
      notifyListeners();
      return true;
    }
    _errorMessage = result;
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    _profileRefreshedForUid = null;
    notifyListeners();
  }

  /// Fire-and-forget profile refresh. Fires at most once per uid per
  /// session, so AuthGate rebuilds don't trigger repeated Firestore writes.
  Future<void> refreshProfileInBackground() async {
    final user = _authService.appUser;
    if (user == null) return;
    if (_profileRefreshedForUid == user.uid) return;
    _profileRefreshedForUid = user.uid;
    try {
      await _userService.saveUserProfile(user);
    } catch (_) {
      // Best-effort; ignore errors.
    }
  }

  Future<void> createUserProfileFromAuth() async {
    final user = _authService.appUser;
    if (user == null) return;
    try {
      await _userService.saveUserProfile(user);
      _profileRefreshedForUid = user.uid;
    } catch (e) {
      debugPrint('❌ [AuthProvider] Error creating profile: $e');
    }
  }

  @override
  void dispose() {
    _userSub?.cancel();
    super.dispose();
  }
}
