import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:http/http.dart' as http;

import '../../models/user_model.dart';

final FirebaseAuth auth = FirebaseAuth.instance;

class AuthService {
  AuthService._internal();
  static final AuthService instance = AuthService._internal();
  factory AuthService() => instance;

  static const _scopes = [
    drive.DriveApi.driveFileScope,
    sheets.SheetsApi.spreadsheetsScope,
  ];

  static const _stepTimeout = Duration(seconds: 25);

  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: _scopes);

  drive.DriveApi? _driveApi;
  sheets.SheetsApi? _sheetsApi;

  User? get currentUser => auth.currentUser;

  AppUser? get appUser =>
      auth.currentUser != null ? AppUser.fromFirebase(auth.currentUser!) : null;

  drive.DriveApi? get driveApi => _driveApi;
  sheets.SheetsApi? get sheetsApi => _sheetsApi;

  Stream<AppUser?> get userStream => auth.authStateChanges().map((user) {
    debugPrint('🔐 [AuthService] Auth state changed: ${user?.email ?? "null"}');
    return user != null ? AppUser.fromFirebase(user) : null;
  });

  Future<void> init() async {
    // v6 has no explicit initialize(). Keep this for call-site compatibility.
  }

  Future<String> signInWithGoogle() async {
    try {
      final account = await _googleSignIn.signIn().timeout(_stepTimeout);
      if (account == null) return 'Sign-In cancelled';

      final googleAuth = await account.authentication;
      final accessToken = googleAuth.accessToken;
      final idToken = googleAuth.idToken;

      if (accessToken == null) {
        return 'Google Sign-In failed: no access token';
      }

      _buildApis(accessToken);

      final credential = GoogleAuthProvider.credential(
        accessToken: accessToken,
        idToken: idToken,
      );
      await auth.signInWithCredential(credential).timeout(_stepTimeout);

      return 'Logged In';
    } on TimeoutException {
      return 'Could not reach Google sign-in servers. Check your internet and try again.';
    } on FirebaseAuthException catch (e) {
      return 'Authentication failed: ${e.message}';
    } catch (e) {
      return 'Sign-In failed: $e';
    }
  }

  /// Silent re-auth via google_sign_in v6 `signInSilently()`.
  /// Returns the cached Google account without showing the picker.
  /// Returns null / false only if the user signed out of Google at the OS level.
  Future<bool> trySilentReauth() async {
    if (_driveApi != null && _sheetsApi != null) return true;

    try {
      final account = await _googleSignIn.signInSilently().timeout(
        _stepTimeout,
      );

      if (account == null) {
        debugPrint('⚠️ [AuthService] signInSilently returned null.');
        return false;
      }

      final googleAuth = await account.authentication;
      final accessToken = googleAuth.accessToken;
      if (accessToken == null) {
        debugPrint('⚠️ [AuthService] signInSilently: no access token.');
        return false;
      }

      _buildApis(accessToken);
      debugPrint('✅ [AuthService] Silent reauth via signInSilently.');
      return true;
    } catch (e) {
      debugPrint('⚠️ [AuthService] signInSilently failed: $e');
      return false;
    }
  }

  Future<void> ensureApisInitialized() async {
    if (_driveApi != null && _sheetsApi != null) return;
    final ok = await trySilentReauth();
    if (!ok) {
      debugPrint(
        '⚠️ [AuthService] Could not restore Google APIs silently. '
        'Drive/Sheets calls will fail until the user re-authorizes.',
      );
    }
  }

  Future<void> signOut() async {
    _driveApi = null;
    _sheetsApi = null;
    try {
      await _googleSignIn.signOut();
      await auth.signOut();
      debugPrint('✅ [AuthService] Signed out successfully.');
    } catch (e) {
      debugPrint('❌ [AuthService] Sign-out error: $e');
    }
  }

  void _buildApis(String accessToken) {
    final headers = {'Authorization': 'Bearer $accessToken'};
    final authHttpClient = _GoogleAuthClient(headers);
    _driveApi = drive.DriveApi(authHttpClient);
    _sheetsApi = sheets.SheetsApi(authHttpClient);
  }
}

class _GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  _GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}
