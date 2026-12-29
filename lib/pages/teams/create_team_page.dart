import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../../services/google_workspace/drive_service.dart';
import '../../services/google_workspace/sheets_service.dart';
import '../../services/google_workspace/team_setup_service.dart';
import '../home/my_teams_page.dart';

class CreateTeamPage extends StatefulWidget {
  const CreateTeamPage({super.key});

  @override
  State<CreateTeamPage> createState() => _CreateTeamPageState();
}

class _CreateTeamPageState extends State<CreateTeamPage> {
  final _teamNameController = TextEditingController();
  bool _isCreating = false;

  @override
  void dispose() {
    _teamNameController.dispose();
    super.dispose();
  }

  Future<void> _createTeam() async {
    final teamName = _teamNameController.text.trim();
    if (teamName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a team name')));
      return;
    }

    setState(() => _isCreating = true);

    final auth = context.read<AuthProvider>();
    final teamProvider = context.read<TeamProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    String? errorMessage;

    try {
      await auth.ensureApisReady();

      final driveApi = auth.driveApi;
      final sheetsApi = auth.sheetsApi;

      if (driveApi == null || sheetsApi == null) {
        throw Exception(
          'Drive/Sheets API not initialized. Sign out and sign in again.',
        );
      }

      final driveService = DriveService(driveApi);
      final sheetsService = SheetsService(sheetsApi);
      final setupService = TeamSetupService(
        driveService,
        sheetsService,
        driveApi,
      );

      final result = await setupService.setupTeam(teamName);

      final team = await teamProvider.createTeam(
        teamName: teamName,
        sheetId: result['sheetId']!,
        sheetUrl: result['sheetUrl']!,
        createdBy: auth.uid!,
      );

      if (team != null) {
        navigator.pushReplacement(
          MaterialPageRoute(builder: (_) => const MyTeamsPage()),
        );
      }
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }

    if (errorMessage != null && mounted) {
      messenger.showSnackBar(SnackBar(content: Text('Error: $errorMessage')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Team')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Team Name',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _teamNameController,
              decoration: const InputDecoration(
                hintText: "e.g. Ali's Edit House",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'A folder named "RenderLine Teams" will be created in your Google Drive with a subfolder containing the task sheet.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
            const Spacer(),
            _isCreating
                ? const Center(child: CircularProgressIndicator())
                : FilledButton(
                    onPressed: _createTeam,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Create Team'),
                  ),
          ],
        ),
      ),
    );
  }
}
