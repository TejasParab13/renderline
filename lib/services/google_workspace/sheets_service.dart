import 'package:googleapis/sheets/v4.dart' as sheets;

import '../../models/task_model.dart';

class SheetsService {
  final sheets.SheetsApi _api;

  SheetsService(this._api);

  static const String _sheetName = 'Active_Queue';
  static const List<String> _tabNames = [
    'Active_Queue',
    'Recent_Completed',
    'Archive',
  ];

  // Row 1: HUMAN DATA (A-G) | APP DATA (I-O)
  // Row 2: column headers
  // Row 3+: data
  static const List<String> _headers = [
    'ProjectTitle', // A
    'Description', // B
    'DriveLink', // C
    'AssignedToName', // D
    'Status', // E
    'CurrentWorkerName', // F
    'Approved', // G
    '          ', // H — separator (spaces, was '')
    'AddedOn', // I
    'UpdatedAt', // J
    'DueAt', // K
    'AssignedToEmail', // L
    'CurrentWorkerEmail', // M
    'AddedByApp', // N
    'TaskID', // O
  ];

  static const int _metaStartCol = 7; // H (0-based)
  static const int _totalCols = 15; // A-O

  Future<String> createSpreadsheet(String name) async {
    final spreadsheet = sheets.Spreadsheet(
      properties: sheets.SpreadsheetProperties(title: name),
    );
    final created = await _api.spreadsheets.create(spreadsheet);
    return created.spreadsheetId!;
  }

  Future<void> setupTabs(String spreadsheetId) async {
    final spreadsheet = await _api.spreadsheets.get(spreadsheetId);
    final existingSheetId = spreadsheet.sheets!.first.properties!.sheetId!;

    final requests = <sheets.Request>[
      sheets.Request(
        updateSheetProperties: sheets.UpdateSheetPropertiesRequest(
          properties: sheets.SheetProperties(
            sheetId: existingSheetId,
            title: _tabNames.first,
            gridProperties: sheets.GridProperties(
              columnCount: _totalCols,
              frozenRowCount: 2,
            ),
          ),
          fields:
              'title,gridProperties.columnCount,gridProperties.frozenRowCount',
        ),
      ),
      for (final tab in _tabNames.skip(1))
        sheets.Request(
          addSheet: sheets.AddSheetRequest(
            properties: sheets.SheetProperties(
              title: tab,
              gridProperties: sheets.GridProperties(
                columnCount: _totalCols,
                frozenRowCount: 2,
              ),
            ),
          ),
        ),
    ];

    await _api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(requests: requests),
      spreadsheetId,
    );

    for (final tab in _tabNames) {
      await _setupTabContent(spreadsheetId, tab);
    }
  }

  Future<void> _setupTabContent(String spreadsheetId, String tabName) async {
    // Row 1: section labels
    await _api.spreadsheets.values.update(
      sheets.ValueRange()
        ..range = "'$tabName'!A1"
        ..values = [
          ['HUMAN DATA', '', '', '', '', '', '', '', 'APP DATA'],
        ],
      spreadsheetId,
      "'$tabName'!A1",
      valueInputOption: 'RAW',
    );

    // Row 2: column headers
    await _api.spreadsheets.values.update(
      sheets.ValueRange()
        ..range = "'$tabName'!A2"
        ..values = [_headers],
      spreadsheetId,
      "'$tabName'!A2",
      valueInputOption: 'RAW',
    );

    await _formatTab(spreadsheetId, tabName);
  }

  Future<void> _formatTab(String spreadsheetId, String tabName) async {
    final spreadsheet = await _api.spreadsheets.get(spreadsheetId);
    final sheet = spreadsheet.sheets!.firstWhere(
      (s) => s.properties?.title == tabName,
    );
    final sheetId = sheet.properties!.sheetId!;

    final requests = <sheets.Request>[
      // Ensure grid has exactly _totalCols columns on existing sheets
      sheets.Request(
        updateSheetProperties: sheets.UpdateSheetPropertiesRequest(
          properties: sheets.SheetProperties(
            sheetId: sheetId,
            gridProperties: sheets.GridProperties(
              columnCount: _totalCols,
              frozenRowCount: 2,
            ),
          ),
          fields: 'gridProperties.columnCount,gridProperties.frozenRowCount',
        ),
      ),
      // Merge A1:G1 = HUMAN DATA
      sheets.Request(
        mergeCells: sheets.MergeCellsRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 0,
            endRowIndex: 1,
            startColumnIndex: 0,
            endColumnIndex: _metaStartCol,
          ),
          mergeType: 'MERGE_ALL',
        ),
      ),
      // Merge I1:O1 = APP DATA
      sheets.Request(
        mergeCells: sheets.MergeCellsRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 0,
            endRowIndex: 1,
            startColumnIndex: _metaStartCol + 1,
            endColumnIndex: _totalCols,
          ),
          mergeType: 'MERGE_ALL',
        ),
      ),
      // Style row 1 HUMAN DATA
      sheets.Request(
        repeatCell: sheets.RepeatCellRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 0,
            endRowIndex: 1,
            startColumnIndex: 0,
            endColumnIndex: _metaStartCol,
          ),
          cell: sheets.CellData(
            userEnteredFormat: sheets.CellFormat(
              textFormat: sheets.TextFormat(
                bold: true,
                foregroundColor: sheets.Color(
                  red: 0.13,
                  green: 0.33,
                  blue: 0.13,
                ),
              ),
              horizontalAlignment: 'CENTER',
              backgroundColor: sheets.Color(red: 0.90, green: 0.97, blue: 0.90),
            ),
          ),
          fields:
              'userEnteredFormat(textFormat,horizontalAlignment,backgroundColor)',
        ),
      ),
      // Style row 1 APP DATA
      sheets.Request(
        repeatCell: sheets.RepeatCellRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 0,
            endRowIndex: 1,
            startColumnIndex: _metaStartCol + 1,
            endColumnIndex: _totalCols,
          ),
          cell: sheets.CellData(
            userEnteredFormat: sheets.CellFormat(
              textFormat: sheets.TextFormat(
                bold: true,
                foregroundColor: sheets.Color(
                  red: 0.33,
                  green: 0.13,
                  blue: 0.13,
                ),
              ),
              horizontalAlignment: 'CENTER',
              backgroundColor: sheets.Color(red: 0.97, green: 0.90, blue: 0.90),
            ),
          ),
          fields:
              'userEnteredFormat(textFormat,horizontalAlignment,backgroundColor)',
        ),
      ),
      // Row 1 H separator amber
      sheets.Request(
        repeatCell: sheets.RepeatCellRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 0,
            endRowIndex: 1,
            startColumnIndex: _metaStartCol,
            endColumnIndex: _metaStartCol + 1,
          ),
          cell: sheets.CellData(
            userEnteredFormat: sheets.CellFormat(
              backgroundColor: sheets.Color(red: 1.0, green: 0.95, blue: 0.80),
            ),
          ),
          fields: 'userEnteredFormat.backgroundColor',
        ),
      ),
      // Row 2 headers: bold + light background
      sheets.Request(
        repeatCell: sheets.RepeatCellRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 1,
            endRowIndex: 2,
            startColumnIndex: 0,
            endColumnIndex: _totalCols,
          ),
          cell: sheets.CellData(
            userEnteredFormat: sheets.CellFormat(
              textFormat: sheets.TextFormat(bold: true),
              backgroundColor: sheets.Color(red: 0.95, green: 0.95, blue: 0.98),
            ),
          ),
          fields: 'userEnteredFormat(textFormat,backgroundColor)',
        ),
      ),
      // Amber separator column H (whole column)
      sheets.Request(
        repeatCell: sheets.RepeatCellRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 0,
            startColumnIndex: _metaStartCol,
            endColumnIndex: _metaStartCol + 1,
          ),
          cell: sheets.CellData(
            userEnteredFormat: sheets.CellFormat(
              backgroundColor: sheets.Color(red: 1.0, green: 0.95, blue: 0.80),
            ),
          ),
          fields: 'userEnteredFormat.backgroundColor',
        ),
      ),
      // Grey metadata cells I-O (data rows only: row 3+)
      sheets.Request(
        repeatCell: sheets.RepeatCellRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 2,
            startColumnIndex: _metaStartCol + 1,
            endColumnIndex: _totalCols,
          ),
          cell: sheets.CellData(
            userEnteredFormat: sheets.CellFormat(
              backgroundColor: sheets.Color(red: 0.95, green: 0.95, blue: 0.95),
            ),
          ),
          fields: 'userEnteredFormat.backgroundColor',
        ),
      ),
    ];

    await _api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(requests: requests),
      spreadsheetId,
    );
  }

  // ── Task CRUD (data starts at row 3) ────────────────────────────────

  Future<List<Task>> getTasks(String spreadsheetId) async {
    try {
      final response = await _api.spreadsheets.values.get(
        spreadsheetId,
        "'$_sheetName'!A3:O",
      );

      final rows = response.values;
      if (rows == null || rows.isEmpty) return [];

      return rows.map((row) {
        final r = List<dynamic>.from(row);
        while (r.length < _totalCols) {
          r.add('');
        }
        return Task.fromMap({
          'ProjectTitle': r[0],
          'Description': r[1],
          'DriveLink': r[2],
          'AssignedToName': r[3],
          'Status': r[4],
          'CurrentWorkerName': r[5],
          'Approved': r[6],
          'AddedOn': r[8],
          'UpdatedAt': r[9],
          'DueAt': r[10],
          'AssignedToEmail': r[11],
          'CurrentWorkerEmail': r[12],
          'AddedByApp': r[13],
          'TaskID': r[14],
        });
      }).toList();
    } catch (e) {
      print('❌ [SheetsService] getTasks error: $e');
      return [];
    }
  }

  Future<bool> createTask(String spreadsheetId, Task task) async {
    try {
      // Find the next free row explicitly (no append — append detects the
      // table boundary at the blank H separator and writes from I, and also
      // pads to the current grid width, spilling into P-W).
      final nextRow = await _findNextRow(spreadsheetId);

      // Exact single-row range A{row}:O{row} so nothing is written past O.
      await _api.spreadsheets.values.update(
        sheets.ValueRange()..values = [_taskToRow(task)],
        spreadsheetId,
        "'$_sheetName'!A$nextRow:O$nextRow",
        valueInputOption: 'USER_ENTERED',
      );
      return true;
    } catch (e) {
      print('❌ [SheetsService] createTask error: $e');
      return false;
    }
  }

  Future<bool> updateTask(String spreadsheetId, Task task) async {
    try {
      final rowIndex = await _findRowIndex(spreadsheetId, task.taskId);
      if (rowIndex == -1) return false;

      await _api.spreadsheets.values.update(
        sheets.ValueRange()..values = [_taskToRow(task)],
        spreadsheetId,
        "'$_sheetName'!A$rowIndex:O$rowIndex",
        valueInputOption: 'USER_ENTERED',
      );
      return true;
    } catch (e) {
      print('❌ [SheetsService] updateTask error: $e');
      return false;
    }
  }

  Future<bool> deleteTask(String spreadsheetId, String taskId) async {
    try {
      final rowIndex = await _findRowIndex(spreadsheetId, taskId);
      if (rowIndex == -1) return false;

      await _api.spreadsheets.values.clear(
        sheets.ClearValuesRequest(),
        spreadsheetId,
        "'$_sheetName'!A$rowIndex:O$rowIndex",
      );
      return true;
    } catch (e) {
      print('❌ [SheetsService] deleteTask error: $e');
      return false;
    }
  }

  Future<bool> claimTask({
    required String sheetId,
    required String taskId,
    required String workerName,
    required String workerEmail,
  }) async {
    try {
      final rowIndex = await _findRowIndex(sheetId, taskId);
      if (rowIndex == -1) return false;

      await _api.spreadsheets.values.batchUpdate(
        sheets.BatchUpdateValuesRequest(
          valueInputOption: 'USER_ENTERED',
          data: [
            sheets.ValueRange()
              ..range = "'$_sheetName'!E$rowIndex"
              ..values = [
                ['worked on'],
              ],
            sheets.ValueRange()
              ..range = "'$_sheetName'!F$rowIndex"
              ..values = [
                [workerName],
              ],
            sheets.ValueRange()
              ..range = "'$_sheetName'!M$rowIndex"
              ..values = [
                [workerEmail],
              ],
            sheets.ValueRange()
              ..range = "'$_sheetName'!J$rowIndex"
              ..values = [
                [DateTime.now().toIso8601String()],
              ],
          ],
        ),
        sheetId,
      );
      return true;
    } catch (e) {
      print('❌ [SheetsService] claimTask error: $e');
      return false;
    }
  }

  Future<bool> markTaskDone(String spreadsheetId, String taskId) async {
    try {
      final rowIndex = await _findRowIndex(spreadsheetId, taskId);
      if (rowIndex == -1) return false;

      await _api.spreadsheets.values.batchUpdate(
        sheets.BatchUpdateValuesRequest(
          valueInputOption: 'USER_ENTERED',
          data: [
            sheets.ValueRange()
              ..range = "'$_sheetName'!E$rowIndex"
              ..values = [
                ['done'],
              ],
            sheets.ValueRange()
              ..range = "'$_sheetName'!J$rowIndex"
              ..values = [
                [DateTime.now().toIso8601String()],
              ],
          ],
        ),
        spreadsheetId,
      );
      return true;
    } catch (e) {
      print('❌ [SheetsService] markTaskDone error: $e');
      return false;
    }
  }

  List<dynamic> _taskToRow(Task task) {
    return [
      task.projectTitle, // A
      task.description, // B
      task.driveLink, // C
      task.assignedToName, // D
      task.status, // E
      task.currentWorkerName, // F
      task.approved, // G
      '', // H — separator
      task.createdAt.toIso8601String(), // I — AddedOn
      task.updatedAt.toIso8601String(), // J — UpdatedAt
      task.deadline?.toIso8601String() ?? '', // K — DueAt
      task.assignedToEmail, // L
      task.currentWorkerEmail, // M
      task.addedByApp ? 'TRUE' : '', // N
      task.taskId, // O — TaskID
    ];
  }

  /// TaskID is in column O, data starts at row 3.
  Future<int> _findRowIndex(String spreadsheetId, String taskId) async {
    final response = await _api.spreadsheets.values.get(
      spreadsheetId,
      "'$_sheetName'!O3:O",
    );
    final rows = response.values;
    if (rows == null) return -1;

    for (var i = 0; i < rows.length; i++) {
      if (rows[i].isNotEmpty && rows[i][0]?.toString() == taskId) {
        return i + 3;
      }
    }
    return -1;
  }

  /// Finds the first empty data row by scanning column O (TaskID).
  Future<int> _findNextRow(String spreadsheetId) async {
    final response = await _api.spreadsheets.values.get(
      spreadsheetId,
      "'$_sheetName'!O3:O",
    );
    final rows = response.values;
    if (rows == null || rows.isEmpty) return 3;

    for (var i = 0; i < rows.length; i++) {
      final cell = rows[i].isNotEmpty ? rows[i][0]?.toString() ?? '' : '';
      if (cell.trim().isEmpty) return i + 3;
    }
    return rows.length + 3;
  }
}
