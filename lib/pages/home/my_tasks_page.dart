import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../components/common/gradient_text.dart';
import '../../components/tasks/task_card.dart';
import '../../models/task_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../../providers/task_provider.dart';
import '../tasks/task_detail_page.dart';

class MyTasksPage extends StatefulWidget {
  const MyTasksPage({super.key});

  @override
  State<MyTasksPage> createState() => _MyTasksPageState();
}

class _MyTasksPageState extends State<MyTasksPage> {
  bool _loading = true;
  String? _error;
  List<TaskWithTeam> _myTasks = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMyTasks());
  }

  Future<void> _loadMyTasks() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      final teamProvider = context.read<TeamProvider>();
      final taskProvider = context.read<TaskProvider>();

      // Ensure TaskProvider has a SheetsService. If the user goes straight
      // to My Tasks without ever opening a team, this was previously null.
      if (auth.sheetsApi == null) {
        await auth.ensureApisReady();
      }
      final sheetsApi = auth.sheetsApi;
      if (sheetsApi == null) {
        throw Exception('Google Sheets not available. Sign in again.');
      }
      taskProvider.initSheetsApi(sheetsApi);

      final myEmail = (auth.user?.email ?? '').toLowerCase();
      final teams = teamProvider.teams;

      final result = <TaskWithTeam>[];

      for (final team in teams) {
        await taskProvider.loadTasks(team.sheetId, silent: true);
        // Grab the tasks immediately — loadTasks overwrites _tasks per call.
        final tasks = taskProvider.tasks;
        for (final t in tasks) {
          if (t.assignedToEmail.toLowerCase() == myEmail) {
            result.add(TaskWithTeam(task: t, teamName: team.teamName));
          }
        }
      }

      result.sort((a, b) => b.task.createdAt.compareTo(a.task.createdAt));

      if (mounted) {
        setState(() {
          _myTasks = result;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 16, 4),
          child: GradientText(
            text: 'MY TASKS',
            fontSize: 60,
            color: scheme.onSurface.withValues(alpha: 0.25),
            maxWidthFraction: 0.75,
            letterSpacing: -2,
            height: 0.9,
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadMyTasks,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load tasks: $_error',
                        style: GoogleFonts.inter(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : _myTasks.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 120),
                      Icon(
                        Icons.assignment_outlined,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          'No tasks assigned to you',
                          style: GoogleFonts.inter(color: Colors.grey),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 120),
                    itemCount: _myTasks.length,
                    itemBuilder: (context, index) {
                      final item = _myTasks[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                            child: Text(
                              item.teamName.toUpperCase(),
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          TaskCard(
                            task: item.task,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TaskDetailPage(task: item.task),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class TaskWithTeam {
  final Task task;
  final String teamName;
  TaskWithTeam({required this.task, required this.teamName});
}
