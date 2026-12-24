import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../components/common/info_row.dart';
import '../../components/teams/team_member_tile.dart';
import '../../models/team_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../../services/google_workspace/drive_service.dart';

class TeamDetailsPage extends StatefulWidget {
  const TeamDetailsPage({super.key});

  @override
  State<TeamDetailsPage> createState() => _TeamDetailsPageState();
}

class _TeamDetailsPageState extends State<TeamDetailsPage> {
  List<Map<String, dynamic>> _members = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMembers());
  }

  Future<void> _loadMembers() async {
    final team = context.read<TeamProvider>().selectedTeam;
    if (team == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    final members = await context.read<TeamProvider>().getTeamMembers(
      team.teamId,
    );
    if (mounted) {
      setState(() {
        _members = members;
        _isLoading = false;
      });
    }
  }

  Future<void> _showEditTeamDialog(BuildContext context, Team team) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _EditTeamDialog(team: team),
    );
  }

  void _confirmDeleteTeam(BuildContext context, Team team) {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final teamProvider = context.read<TeamProvider>();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Delete Team',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        content: Text(
          'Are you sure you want to delete "${team.teamName}"? This will remove all team data and cannot be undone.',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              navigator.pop();

              final success = await teamProvider.deleteTeam(team.teamId);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(success ? 'Team deleted!' : 'Failed to delete'),
                ),
              );
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teamProvider = context.watch<TeamProvider>();
    final team = teamProvider.selectedTeam;

    if (team == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Team Details',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
          ),
        ),
        body: const Center(child: Text('Team no longer available.')),
      );
    }

    final isDistributor = teamProvider.userRole == 'distributor';
    final initial = team.teamName.isNotEmpty
        ? team.teamName[0].toUpperCase()
        : '?';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Team Details',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (isDistributor)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit team',
              onPressed: () => _showEditTeamDialog(context, team),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primaryContainer,
                                child: Text(
                                  initial,
                                  style: GoogleFonts.inter(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      team.teamName,
                                      style: GoogleFonts.inter(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Role: ${teamProvider.userRole}',
                                      style: GoogleFonts.inter(
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 32),
                          InfoRow(
                            label: 'Invite Code',
                            value: team.inviteCode,
                            icon: Icons.vpn_key,
                          ),
                          const SizedBox(height: 12),
                          InfoRow(
                            label: 'Sheet ID',
                            value: team.sheetId,
                            icon: Icons.table_chart,
                            isLink: true,
                            onLinkTap: () {
                              final url = Uri.parse(team.sheetUrl);
                              launchUrl(url);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Team Members (${_members.length})',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_members.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No members found',
                            style: GoogleFonts.inter(color: Colors.grey),
                          ),
                        ),
                      ),
                    )
                  else
                    ..._members.map((member) => TeamMemberTile(member: member)),
                  const SizedBox(height: 24),
                  if (isDistributor)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _confirmDeleteTeam(context, team),
                        icon: const Icon(Icons.delete, color: Colors.red),
                        label: const Text(
                          'Delete Team',
                          style: TextStyle(color: Colors.red),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: Colors.red),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// Owns its own TextEditingController so it is disposed only after the dialog
/// route is fully torn down — avoids "controller used after dispose" crashes.
class _EditTeamDialog extends StatefulWidget {
  final Team team;
  const _EditTeamDialog({required this.team});

  @override
  State<_EditTeamDialog> createState() => _EditTeamDialogState();
}

class _EditTeamDialogState extends State<_EditTeamDialog> {
  late final TextEditingController _nameController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.team.teamName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final newName = _nameController.text.trim();
    if (newName.isEmpty || newName == widget.team.teamName) {
      Navigator.pop(context);
      return;
    }

    setState(() => _isSaving = true);

    final authProvider = context.read<AuthProvider>();
    final teamProvider = context.read<TeamProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    await authProvider.ensureApisReady();

    if (authProvider.driveApi != null) {
      final driveService = DriveService(authProvider.driveApi!);
      try {
        await driveService.renameTeamFolder(widget.team.teamName, newName);
        await driveService.renameFile(widget.team.sheetId, newName);
      } catch (e) {
        debugPrint('⚠️ [TeamDetails] Drive rename failed: $e');
      }
    }

    final success = await teamProvider.updateTeam(widget.team.teamId, newName);

    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(content: Text(success ? 'Team updated!' : 'Failed to update')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Edit Team',
        style: GoogleFonts.inter(fontWeight: FontWeight.bold),
      ),
      content: TextField(
        controller: _nameController,
        decoration: const InputDecoration(
          labelText: 'Team Name',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
