import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/task_model.dart';
import '../../providers/task_provider.dart';
import '../../providers/team_provider.dart';
import '../../utils/date_formatter.dart';

class CreateTaskPage extends StatefulWidget {
  final Task? initialTask;

  const CreateTaskPage({super.key, this.initialTask});

  @override
  State<CreateTaskPage> createState() => _CreateTaskPageState();
}

class _CreateTaskPageState extends State<CreateTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final _projectTitleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _rawLinkController = TextEditingController();
  final _finalLinkController = TextEditingController();
  DateTime? _deadline;
  bool _clearedDeadline = false;
  String? _selectedUserId;
  List<Map<String, dynamic>> _members = [];
  bool _loadingMembers = true;
  bool _isSubmitting = false;

  bool get _isEditing => widget.initialTask != null;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTask;
    if (t != null) {
      _projectTitleController.text = t.projectTitle;
      _descriptionController.text = t.description;
      _rawLinkController.text = t.rawLink;
      _finalLinkController.text = t.finalLink;
      _deadline = t.deadline;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMembers());
  }

  @override
  void dispose() {
    _projectTitleController.dispose();
    _descriptionController.dispose();
    _rawLinkController.dispose();
    _finalLinkController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    final team = context.read<TeamProvider>().selectedTeam;
    if (team == null) {
      if (mounted) setState(() => _loadingMembers = false);
      return;
    }
    final members = await context.read<TeamProvider>().getTeamMembers(
      team.teamId,
    );

    if (mounted) {
      String? preselected;
      final t = widget.initialTask;
      if (t != null && t.assignedToEmail.isNotEmpty) {
        final targetEmail = t.assignedToEmail.toLowerCase();
        for (final m in members) {
          final email = (m['email'] ?? '').toString().toLowerCase();
          if (email == targetEmail) {
            preselected = m['userId']?.toString();
            break;
          }
        }
      }

      setState(() {
        _members = members;
        _selectedUserId = preselected;
        _loadingMembers = false;
      });
    }
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline ?? now),
    );
    if (time == null) return;

    setState(() {
      _deadline = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _clearedDeadline = false;
    });
  }

  void _clearDeadline() {
    setState(() {
      _deadline = null;
      _clearedDeadline = true;
    });
  }

  Future<void> _submitTask() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedUserId == null) return;

    final member = _members.firstWhere(
      (m) => m['userId'] == _selectedUserId,
      orElse: () => {},
    );
    if (member.isEmpty) return;

    setState(() => _isSubmitting = true);

    final taskProvider = context.read<TaskProvider>();
    final newTitle = _projectTitleController.text.trim();
    final newDesc = _descriptionController.text.trim();
    final newRawLink = _rawLinkController.text.trim();
    final newFinalLink = _finalLinkController.text.trim();
    final newName = (member['name'] ?? '').toString();
    final newEmail = (member['email'] ?? '').toString();

    bool success;

    if (_isEditing) {
      final t = widget.initialTask!;
      final updated = t.copyWith(
        projectTitle: newTitle,
        description: newDesc,
        rawLink: newRawLink,
        finalLink: newFinalLink,
        assignedToName: newName,
        assignedToEmail: newEmail,
        deadline: _clearedDeadline ? null : _deadline,
        clearDeadline: _clearedDeadline,
      );
      success = await taskProvider.updateTask(updated);
    } else {
      success = await taskProvider.createTask(
        projectTitle: newTitle,
        rawLink: newRawLink,
        finalLink: newFinalLink,
        description: newDesc,
        assignedToName: newName,
        assignedToEmail: newEmail,
        deadline: _deadline,
      );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing ? 'Task updated!' : 'Task created successfully!',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing ? 'Failed to update task.' : 'Failed to create task.',
          ),
        ),
      );
    }
  }

  String _memberLabel(Map<String, dynamic> m) {
    final name = (m['name'] ?? 'Unknown').toString();
    final role = (m['role'] ?? '').toString();
    if (role.isEmpty) return name;
    return '$name (${role == 'distributor' ? 'Distributor' : 'Editor'})';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Task' : 'New Task',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _projectTitleController,
                decoration: const InputDecoration(
                  labelText: 'Project Title',
                  hintText: 'e.g. Nike Ad Campaign - Episode 3',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'e.g. Color grade this clip, add transitions',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                validator: (val) => val!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _rawLinkController,
                decoration: const InputDecoration(
                  labelText: 'Raw Link',
                  hintText: 'https://drive.google.com/...',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // Final Link only shown in edit mode (distributor pastes the
              // approved final video link after the work is done).
              if (_isEditing) ...[
                TextFormField(
                  controller: _finalLinkController,
                  decoration: const InputDecoration(
                    labelText: 'Final Link (optional)',
                    hintText: 'https://drive.google.com/...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (_loadingMembers)
                const LinearProgressIndicator()
              else if (_members.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.red.shade200),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'No team members found. Ask the distributor to invite members first.',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.red.shade700,
                    ),
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _selectedUserId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Assigned To',
                    border: OutlineInputBorder(),
                  ),
                  items: _members
                      .map(
                        (m) => DropdownMenuItem<String>(
                          value: m['userId']?.toString() ?? '',
                          child: Text(
                            _memberLabel(m),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedUserId = v),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),

              const SizedBox(height: 16),

              InkWell(
                onTap: _pickDeadline,
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Deadline (optional)',
                    border: const OutlineInputBorder(),
                    suffixIcon: _deadline == null
                        ? const Icon(Icons.calendar_today_outlined)
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            tooltip: 'Clear deadline',
                            onPressed: _clearDeadline,
                          ),
                  ),
                  child: Text(
                    _deadline == null
                        ? 'Select date & time'
                        : formatDeadline(_deadline),
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: _deadline == null
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface,
                    ),
                  ),
                ),
              ),
              if (_deadline != null) ...[
                const SizedBox(height: 6),
                Text(
                  getDeadlineStatus(_deadline),
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: isOverdue(_deadline) ? Colors.red : scheme.primary,
                  ),
                ),
              ],

              const SizedBox(height: 32),

              _isSubmitting
                  ? const Center(child: CircularProgressIndicator())
                  : FilledButton(
                      onPressed: _members.isEmpty || _loadingMembers
                          ? null
                          : _submitTask,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(_isEditing ? 'Save Changes' : 'Create Task'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
