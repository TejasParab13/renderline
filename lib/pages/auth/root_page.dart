import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../home/home_page.dart';

/// Owns the authenticated session: kicks off the single teams stream and
/// renders HomePage. AuthGate has already verified authentication.
class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  String? _loadedUid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.watch<AuthProvider>().uid;
    if (uid != null && uid != _loadedUid) {
      _loadedUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<TeamProvider>().loadTeams(uid);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // AuthGate already gated on auth. Just render Home; Home shows a
    // spinner while TeamProvider loads.
    return const HomePage();
  }
}
