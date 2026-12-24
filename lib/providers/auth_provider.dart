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

  bool get isAuthenticated => _authService.currentUser != null;
  String? get uid => _authService.currentUser?.uid;

  drive.DriveApi? get driveApi => _authService.driveApi;
  sheets.SheetsApi? get sheetsApi => _authService.sheetsApi;

  AuthProvider() {
    _userSub = _authService.userStream.listen((user) async {
      _user = user;
      notifyListeners();

      if (user != null) {
        // Fire-and-forget profile write, once per uid per session.
        if (_profileRefreshedForUid != user.uid) {
          _profileRefreshedForUid = user.uid;
          try {
            await _userService.saveUserProfile(user);
          } catch (e) {
            debugPrint('❌ [AuthProvider] Error saving profile: $e');
          }
        }

        // Reconnect Drive/Sheets in background if not already ready.
        if (_authService.driveApi == null) {
          await _authService.trySilentReauth();
          notifyListeners();
        }
      } else {
        _profileRefreshedForUid = null;
      }
    });
  }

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

    String result;
    try {
      result = await _authService.signInWithGoogle().timeout(
        const Duration(seconds: 30),
        onTimeout: () =>
            'Sign-In timed out. Check your connection and try again.',
      );
    } catch (e) {
      result = 'Sign-In failed: $e';
    }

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

  /// Kept for compatibility with any caller that still references it.
  /// The actual write is now done in the user-stream listener.
  Future<void> createUserProfileFromAuth() async {
    final user = _authService.appUser;
    if (user == null) return;
    if (_profileRefreshedForUid == user.uid) return;
    _profileRefreshedForUid = user.uid;
    try {
      await _userService.saveUserProfile(user);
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
