// ═══════════════════════════════════════════════════════
// CONNECTIVITY SERVICE
// Monitors network status and provides real-time
// connectivity updates. Used by TaskProvider to trigger
// outbox sync when connection is restored.
// ═══════════════════════════════════════════════════════

import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  // ─── Singleton Pattern ───────────────────────────────
  ConnectivityService._internal();
  static final ConnectivityService instance = ConnectivityService._internal();
  factory ConnectivityService() => instance;

  // ─── Dependencies ────────────────────────────────────
  final Connectivity _connectivity = Connectivity();

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  //  PUBLIC: REAL-TIME STREAM
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  /// Returns a stream that emits `true` when online, `false` when offline.
  /// Listens to connectivity changes from the device.
  Stream<bool> get connectivityStream {
    print('📶 [ConnectivityService] Starting connectivity stream...');
    return _connectivity.onConnectivityChanged.map((result) {
      // Handle both old API (single result) and new API (list of results)
      final res = result as dynamic;
      final isOnline = res is List
          ? !res.contains(ConnectivityResult.none)
          : res != ConnectivityResult.none;

      print(
        '📶 [ConnectivityService] Connectivity changed: ${isOnline ? "ONLINE" : "OFFLINE"}',
      );
      return isOnline;
    });
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  //  PUBLIC: ONE-TIME CHECK
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  /// Checks current connectivity status once.
  /// Returns `true` if online, `false` if offline.
  Future<bool> checkConnectivity() async {
    print('📶 [ConnectivityService] Checking connectivity...');
    try {
      final result = await _connectivity.checkConnectivity();
      final res = result as dynamic;
      final isOnline = res is List
          ? !res.contains(ConnectivityResult.none)
          : res != ConnectivityResult.none;

      print(
        '✅ [ConnectivityService] Current status: ${isOnline ? "ONLINE" : "OFFLINE"}',
      );
      return isOnline;
    } catch (e) {
      print('❌ [ConnectivityService] Error checking connectivity: $e');
      return false;
    }
  }
}
