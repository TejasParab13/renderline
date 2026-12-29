import 'dart:async';

import 'package:flutter/material.dart';
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../models/task_model.dart';
import '../services/google_workspace/sheets_service.dart';
import '../services/network/connectivity_service.dart';

enum OutboxOp { create, update, delete, markDone }

class _OutboxItem {
  final OutboxOp op;
  final Task task;
  const _OutboxItem(this.op, this.task);

  Map<String, dynamic> toMap() => {'op': op.name, ...task.toMap()};

  static _OutboxItem fromMap(Map<String, dynamic> map) {
    final opName = map['op']?.toString() ?? 'create';
    final op = OutboxOp.values.firstWhere(
      (e) => e.name == opName,
      orElse: () => OutboxOp.create,
    );
    return _OutboxItem(op, Task.fromMap(map));
  }
}

class TaskProvider with ChangeNotifier {
  SheetsService? _sheetsService;
  final ConnectivityService _connectivity = ConnectivityService();
  final _uuid = const Uuid();

  List<Task> _tasks = [];
  List<_OutboxItem> _outbox = [];
  bool _isLoading = false;
  bool _isOnline = true;
  String _currentSheetId = '';

  StreamSubscription<bool>? _connectivitySub;

  List<Task> get tasks => _tasks;
  bool get isLoading => _isLoading;
  bool get isOnline => _isOnline;

  TaskProvider() {
    _connectivitySub = _connectivity.connectivityStream.listen((isOnline) {
      _isOnline = isOnline;
      if (isOnline && _currentSheetId.isNotEmpty) {
        _syncOutbox();
      }
      notifyListeners();
    });
  }

  void initSheetsApi(sheets.SheetsApi sheetsApi) {
    _sheetsService = SheetsService(sheetsApi);
  }

  Future<void> loadTasks(String sheetId, {bool silent = false}) async {
    if (_sheetsService == null) {
      debugPrint('❌ [TaskProvider] SheetsService not initialized.');
      return;
    }

    if (_currentSheetId != sheetId) {
      _currentSheetId = sheetId;
      await _loadOutboxForSheet(sheetId);
    }

    _isLoading = !silent;
    notifyListeners();

    try {
      final box = await Hive.openBox('tasks_$sheetId');
      _tasks = box.values
          .map((map) => Task.fromMap(Map<String, dynamic>.from(map)))
          .toList();
      notifyListeners();

      if (_isOnline) {
        final tasks = await _sheetsService!.getTasks(sheetId);
        _tasks = tasks;

        await box.clear();
        for (var task in tasks) {
          await box.add(task.toMap());
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('❌ [TaskProvider] Error loading tasks: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createTask({
    required String projectTitle,
    required String rawLink,
    required String description,
    required String assignedToName,
    required String assignedToEmail,
    String finalLink = '',
    DateTime? deadline,
  }) async {
    if (_sheetsService == null) return false;

    final task = Task(
      taskId: _uuid.v4(),
      projectTitle: projectTitle,
      rawLink: rawLink,
      finalLink: finalLink,
      description: description,
      assignedToName: assignedToName,
      assignedToEmail: assignedToEmail,
      deadline: deadline,
      status: 'pending',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      addedByApp: true,
    );

    _tasks.insert(0, task);
    notifyListeners();

    if (_isOnline) {
      final success = await _sheetsService!.createTask(_currentSheetId, task);
      if (!success) {
        _outbox.add(_OutboxItem(OutboxOp.create, task));
        await _saveOutbox();
      }
      return success;
    } else {
      _outbox.add(_OutboxItem(OutboxOp.create, task));
      await _saveOutbox();
      return true;
    }
  }

  Future<bool> updateTask(Task updatedTask) async {
    if (_sheetsService == null) return false;

    final index = _tasks.indexWhere((t) => t.taskId == updatedTask.taskId);
    if (index != -1) {
      _tasks[index] = updatedTask.copyWith(updatedAt: DateTime.now());
      notifyListeners();
    }

    if (_isOnline) {
      final success = await _sheetsService!.updateTask(
        _currentSheetId,
        updatedTask,
      );
      if (!success) {
        _outbox.add(_OutboxItem(OutboxOp.update, updatedTask));
        await _saveOutbox();
      }
      return success;
    } else {
      _outbox.add(_OutboxItem(OutboxOp.update, updatedTask));
      await _saveOutbox();
      return true;
    }
  }

  Future<bool> deleteTask(String taskId) async {
    if (_sheetsService == null) return false;

    final index = _tasks.indexWhere((t) => t.taskId == taskId);
    Task? removed;
    if (index != -1) {
      removed = _tasks.removeAt(index);
      notifyListeners();
    }

    if (_isOnline) {
      final success = await _sheetsService!.deleteTask(_currentSheetId, taskId);
      if (!success && removed != null) {
        _tasks.insert(index == -1 ? 0 : index, removed);
        notifyListeners();
      }
      return success;
    } else {
      if (removed != null) {
        _outbox.add(_OutboxItem(OutboxOp.delete, removed));
        await _saveOutbox();
      }
      return true;
    }
  }

  Future<bool> claimTask({
    required Task task,
    required String workerName,
    required String workerEmail,
  }) async {
    if (_sheetsService == null || !_isOnline) return false;

    final success = await _sheetsService!.claimTask(
      sheetId: _currentSheetId,
      taskId: task.taskId,
      workerName: workerName,
      workerEmail: workerEmail,
    );

    if (success) {
      final index = _tasks.indexWhere((t) => t.taskId == task.taskId);
      if (index != -1) {
        _tasks[index] = task.copyWith(
          status: 'worked on',
          currentWorkerName: workerName,
          currentWorkerEmail: workerEmail,
          updatedAt: DateTime.now(),
        );
        notifyListeners();
      }
    }
    return success;
  }

  Future<bool> markTaskDone(Task task) async {
    if (_sheetsService == null) return false;

    final doneTask = task.copyWith(status: 'done', updatedAt: DateTime.now());
    final index = _tasks.indexWhere((t) => t.taskId == task.taskId);
    if (index != -1) {
      _tasks[index] = doneTask;
      notifyListeners();
    }

    if (_isOnline) {
      final success = await _sheetsService!.markTaskDone(
        _currentSheetId,
        task.taskId,
      );
      if (!success) {
        _outbox.add(_OutboxItem(OutboxOp.markDone, doneTask));
        await _saveOutbox();
      }
      return success;
    } else {
      _outbox.add(_OutboxItem(OutboxOp.markDone, doneTask));
      await _saveOutbox();
      return true;
    }
  }

  Future<void> _syncOutbox() async {
    if (_sheetsService == null || _outbox.isEmpty) return;

    final pending = List<_OutboxItem>.from(_outbox);
    for (final item in pending) {
      try {
        switch (item.op) {
          case OutboxOp.create:
            await _sheetsService!.createTask(_currentSheetId, item.task);
            break;
          case OutboxOp.update:
            await _sheetsService!.updateTask(_currentSheetId, item.task);
            break;
          case OutboxOp.delete:
            await _sheetsService!.deleteTask(_currentSheetId, item.task.taskId);
            break;
          case OutboxOp.markDone:
            await _sheetsService!.markTaskDone(
              _currentSheetId,
              item.task.taskId,
            );
            break;
        }
        _outbox.remove(item);
      } catch (e) {
        debugPrint('❌ [TaskProvider] Outbox item failed: $e');
      }
    }

    await _saveOutbox();
    await loadTasks(_currentSheetId, silent: true);
  }

  Future<void> _loadOutboxForSheet(String sheetId) async {
    try {
      final box = await Hive.openBox('outbox_$sheetId');
      _outbox = box.values
          .map((m) => _OutboxItem.fromMap(Map<String, dynamic>.from(m)))
          .toList();
    } catch (e) {
      _outbox = [];
    }
  }

  Future<void> _saveOutbox() async {
    final box = await Hive.openBox('outbox_$_currentSheetId');
    await box.clear();
    for (final item in _outbox) {
      await box.add(item.toMap());
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
