class Task {
  final String taskId;
  final bool addedByApp;

  final String projectTitle;
  final String description;
  final String rawLink;
  final String finalLink;

  final String assignedToName;
  final String assignedToEmail;
  final String currentWorkerName;
  final String currentWorkerEmail;
  final String status; // 'pending', 'worked on', 'done'
  final String approved; // '', 'submitted', 'approved', 'revision'

  final DateTime? deadline;
  final DateTime createdAt;
  final DateTime updatedAt;

  Task({
    required this.taskId,
    this.projectTitle = '',
    required this.description,
    required this.rawLink,
    this.finalLink = '',
    required this.assignedToName,
    required this.assignedToEmail,
    this.currentWorkerName = '',
    this.currentWorkerEmail = '',
    required this.status,
    this.approved = '',
    this.deadline,
    required this.createdAt,
    required this.updatedAt,
    this.addedByApp = true,
  });

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      taskId: map['TaskID']?.toString() ?? '',
      projectTitle: map['ProjectTitle']?.toString() ?? '',
      description:
          (map['Description'] ?? map['Instructions'])?.toString() ?? '',
      rawLink: (map['RawLink'] ?? map['DriveLink'])?.toString() ?? '',
      finalLink: map['FinalLink']?.toString() ?? '',
      assignedToName: map['AssignedToName']?.toString() ?? '',
      assignedToEmail: map['AssignedToEmail']?.toString() ?? '',
      currentWorkerName: map['CurrentWorkerName']?.toString() ?? '',
      currentWorkerEmail: map['CurrentWorkerEmail']?.toString() ?? '',
      status: map['Status']?.toString() ?? 'pending',
      approved: map['Approved']?.toString() ?? '',
      deadline: _parseNullableDate(map['DueAt'] ?? map['Deadline']),
      createdAt: _parseDate(map['AddedOn'] ?? map['CreatedAt']),
      updatedAt: _parseDate(map['UpdatedAt']),
      addedByApp: map['AddedByApp'] == 'TRUE' || map['AddedByApp'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'TaskID': taskId,
      'ProjectTitle': projectTitle,
      'Description': description,
      'RawLink': rawLink,
      'FinalLink': finalLink,
      'AssignedToName': assignedToName,
      'AssignedToEmail': assignedToEmail,
      'CurrentWorkerName': currentWorkerName,
      'CurrentWorkerEmail': currentWorkerEmail,
      'Status': status,
      'Approved': approved,
      'DueAt': deadline?.toIso8601String() ?? '',
      'AddedOn': createdAt.toIso8601String(),
      'UpdatedAt': updatedAt.toIso8601String(),
      'AddedByApp': addedByApp ? 'TRUE' : '',
    };
  }

  Task copyWith({
    String? status,
    String? currentWorkerName,
    String? currentWorkerEmail,
    String? approved,
    DateTime? deadline,
    bool clearDeadline = false,
    DateTime? updatedAt,
    String? description,
    String? rawLink,
    String? finalLink,
    String? assignedToName,
    String? assignedToEmail,
    String? projectTitle,
  }) {
    return Task(
      taskId: taskId,
      projectTitle: projectTitle ?? this.projectTitle,
      description: description ?? this.description,
      rawLink: rawLink ?? this.rawLink,
      finalLink: finalLink ?? this.finalLink,
      assignedToName: assignedToName ?? this.assignedToName,
      assignedToEmail: assignedToEmail ?? this.assignedToEmail,
      currentWorkerName: currentWorkerName ?? this.currentWorkerName,
      currentWorkerEmail: currentWorkerEmail ?? this.currentWorkerEmail,
      status: status ?? this.status,
      approved: approved ?? this.approved,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      addedByApp: addedByApp,
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  static DateTime? _parseNullableDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
