import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/user_model.dart';

final FirebaseAuth auth = FirebaseAuth.instance;
final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

class AuthService {
  AuthService._internal();
  static final AuthService instance = AuthService._internal();
  factory AuthService() => instance;

  final List<String> _scopes = [
    drive.DriveApi.driveFileScope,
    sheets.SheetsApi.spreadsheetsScope,
  ];

  static const _tokenKey = 'google_access_token';
  static const _tokenEmailKey = 'google_access_token_email';

  static const _stepTimeout = Duration(seconds: 25);

  bool _initialized = false;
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

  Future<void> init() => _ensureInitialized();

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    try {
      await _googleSignIn.initialize();
      _initialized = true;
    } catch (e) {
      debugPrint('❌ [AuthService] GoogleSignIn init error: $e');
    }
  }

  Future<String> signInWithGoogle() async {
    try {
      await _ensureInitialized();

      final account = await _googleSignIn
          .authenticate(scopeHint: _scopes)
          .timeout(_stepTimeout);

      final authorization = await account.authorizationClient
          .authorizeScopes(_scopes)
          .timeout(_stepTimeout);

      _buildApis(authorization.accessToken);
      await _persistToken(authorization.accessToken, account.email);

      final credential = GoogleAuthProvider.credential(
        accessToken: authorization.accessToken,
      );
      await auth.signInWithCredential(credential).timeout(_stepTimeout);

      return 'Logged In';
    } on TimeoutException {
      return 'Could not reach Google sign-in servers. Check your internet/DNS and try again.';
    } on GoogleSignInException catch (e) {
      return 'Google Sign-In failed: ${e.description}';
    } on FirebaseAuthException catch (e) {
      return 'Authentication failed: ${e.message}';
    } catch (e) {
      return 'Sign-In failed: $e';
    }
  }

  Future<bool> trySilentReauth() async {
    if (_driveApi != null && _sheetsApi != null) return true;

    await _ensureInitialized();

    try {
      final accountFuture = _googleSignIn.attemptLightweightAuthentication();
      final account = accountFuture == null
          ? null
          : await accountFuture.timeout(_stepTimeout);
      if (account != null) {
        final authorization = await account.authorizationClient
            .authorizeScopes(_scopes)
            .timeout(_stepTimeout);
        _buildApis(authorization.accessToken);
        await _persistToken(authorization.accessToken, account.email);
        debugPrint('✅ [AuthService] Silent reauth via Google account.');
        return true;
      }
    } catch (e) {
      debugPrint('⚠️ [AuthService] Lightweight reauth failed: $e');
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_tokenKey);
      final cachedEmail = prefs.getString(_tokenEmailKey);
      final currentEmail = auth.currentUser?.email;

      if (cached != null &&
          cached.isNotEmpty &&
          cachedEmail != null &&
          cachedEmail == currentEmail) {
        _buildApis(cached);
        debugPrint('✅ [AuthService] Silent reauth via cached token.');
        return true;
      }
    } catch (e) {
      debugPrint('⚠️ [AuthService] Cached token restore failed: $e');
    }

    return false;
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
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_tokenEmailKey);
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

  Future<void> _persistToken(String token, String? email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      if (email != null) await prefs.setString(_tokenEmailKey, email);
    } catch (_) {}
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
