import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../components/common/gradient_watermark.dart';
import '../../components/common/offline_banner.dart';
import '../../components/tasks/task_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/task_provider.dart';
import '../../providers/team_provider.dart';
import '../tasks/create_task_page.dart';
import '../tasks/task_detail_page.dart';
import 'team_details_page.dart';

class TeamTasksPage extends StatefulWidget {
  const TeamTasksPage({super.key});

  @override
  State<TeamTasksPage> createState() => _TeamTasksPageState();
}

class _TeamTasksPageState extends State<TeamTasksPage> {
  bool _initialized = false;
  bool _sheetsUnavailable = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  Future<void> _initialize() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final teamProvider = context.read<TeamProvider>();
    final taskProvider = context.read<TaskProvider>();
    final team = teamProvider.selectedTeam;

    if (team == null) {
      setState(() {
        _sheetsUnavailable = true;
        _initialized = true;
      });
      return;
    }

    await auth.ensureApisReady();
    if (!mounted) return;

    final sheetsApi = auth.sheetsApi;
    if (sheetsApi == null) {
      setState(() {
        _sheetsUnavailable = true;
        _initialized = true;
      });
      return;
    }

    taskProvider.initSheetsApi(sheetsApi);
    setState(() {
      _sheetsUnavailable = false;
      _initialized = true;
    });
    await taskProvider.loadTasks(team.sheetId);
  }

  @override
  Widget build(BuildContext context) {
    final teamProvider = context.watch<TeamProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final team = teamProvider.selectedTeam;

    // If the team was deleted while this page is still on the stack,
    // show a safe placeholder (the caller / back button handles navigation).
    if (team == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(''),
        ),
        body: const Center(child: Text('Team no longer available.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(''),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Team details',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TeamDetailsPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (!taskProvider.isOnline) const OfflineBanner(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: GradientWatermark(
                text: team.teamName.toUpperCase(),
                fontSize: 70,
                color: Colors.grey[400],
              ),
            ),
          ),
          Expanded(
            child: !_initialized
                ? const Center(child: CircularProgressIndicator())
                : _sheetsUnavailable
                ? _SheetsErrorView(onRetry: _initialize)
                : taskProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : taskProvider.tasks.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No tasks yet',
                          style: GoogleFonts.inter(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => taskProvider.loadTasks(team.sheetId),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: taskProvider.tasks.length,
                      itemBuilder: (context, index) {
                        final task = taskProvider.tasks[index];
                        return TaskCard(
                          task: task,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => TaskDetailPage(task: task),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: teamProvider.userRole == 'distributor'
          ? FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CreateTaskPage()),
              ),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

class _SheetsErrorView extends StatelessWidget {
  final VoidCallback onRetry;
  const _SheetsErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Could not connect to Google Sheets',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please check your connection or sign in again.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
