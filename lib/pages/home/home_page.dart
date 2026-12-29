import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../components/common/floating_nav_bar.dart';
import '../../components/common/gradient_text.dart';
import '../../components/home/home_drawer.dart';
import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../teams/create_team_page.dart';
import 'my_tasks_page.dart';
import 'my_teams_page.dart';
import 'side_drawer.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey<SideDrawerState> _drawerKey = GlobalKey<SideDrawerState>();
  final PageController _pageController = PageController();
  int _tabIndex = 0;

  static const _tabs = [
    NavTab(icon: Icons.people_alt_rounded, label: 'Teams'),
    NavTab(icon: Icons.assignment_ind_rounded, label: 'My Tasks'),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openDrawer() => _drawerKey.currentState?.toggle();

  void _onTabSelected(int i) {
    setState(() => _tabIndex = i);
    _pageController.animateToPage(
      i,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _onPageChanged(int i) {
    setState(() => _tabIndex = i);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SideDrawer(
      key: _drawerKey,
      drawer: HomeDrawer(onClose: () => _drawerKey.currentState?.close()),
      child: Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: _openDrawer,
          ),
          titleSpacing: 0,
          centerTitle: false,
          title: Row(
            children: [
              const SizedBox(width: 4),
              SizedBox(
                height: 22,
                child: GradientText(
                  text: 'RENDERLINE',
                  fontSize: 42,
                  color: scheme.onSurface.withValues(alpha: 0.15),
                  maxWidthFraction: 0.75,
                  letterSpacing: -1.5,
                  height: 1.0,
                ),
              ),
            ],
          ),
          elevation: 0,
          backgroundColor: scheme.surface,
          actions: const [],
        ),
        body: PageView(
          controller: _pageController,
          onPageChanged: _onPageChanged,
          children: [
            MyTeamsPage(onAddPressed: () => _showCreateOrJoinDialog(context)),
            const MyTasksPage(),
          ],
        ),
        bottomNavigationBar: FloatingNavBar(
          tabs: _tabs,
          selectedIndex: _tabIndex,
          onTabSelected: _onTabSelected,
          showAdd: _tabIndex == 0,
          onAddPressed: _tabIndex == 0
              ? () => _showCreateOrJoinDialog(context)
              : null,
        ),
      ),
    );
  }

  void _showCreateOrJoinDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) =>
          _CreateOrJoinSheet(onClose: () => Navigator.pop(sheetContext)),
    );
  }
}

class _CreateOrJoinSheet extends StatelessWidget {
  final VoidCallback onClose;
  const _CreateOrJoinSheet({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          top: 16,
          left: 24,
          right: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Teams',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.add_rounded, color: scheme.primary),
              ),
              title: Text(
                'Create New Team',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Create a folder and sheet in Drive',
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600]),
              ),
              onTap: () {
                onClose();
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateTeamPage()),
                );
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.group_add_rounded, color: scheme.secondary),
              ),
              title: Text(
                'Join Existing Team',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Enter an invite code',
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600]),
              ),
              onTap: () {
                onClose();
                _showJoinDialog(context);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

Future<void> _showJoinDialog(BuildContext context) async {
  final success = await showDialog<bool>(
    context: context,
    builder: (_) => const _JoinTeamDialog(),
  );
  if (!context.mounted || success == null) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(success ? 'Joined team!' : 'Invalid code')),
  );
}

class _JoinTeamDialog extends StatefulWidget {
  const _JoinTeamDialog();

  @override
  State<_JoinTeamDialog> createState() => _JoinTeamDialogState();
}

class _JoinTeamDialogState extends State<_JoinTeamDialog> {
  final _controller = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);

    final auth = context.read<AuthProvider>();
    final tp = context.read<TeamProvider>();
    await auth.ensureApisReady();
    final success = await tp.joinTeam(
      userId: auth.uid!,
      inviteCode: _controller.text.trim(),
    );

    if (!mounted) return;
    Navigator.pop(context, success);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Join a Team',
        style: GoogleFonts.inter(fontWeight: FontWeight.bold),
      ),
      content: TextField(
        controller: _controller,
        enabled: !_submitting,
        decoration: const InputDecoration(
          labelText: 'Invite Code',
          border: OutlineInputBorder(),
          hintText: 'e.g. TEAM-ABC',
        ),
        textCapitalization: TextCapitalization.characters,
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Join'),
        ),
      ],
    );
  }
}
