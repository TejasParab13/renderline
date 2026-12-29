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

  // Row 1: HUMAN DATA (A-H) | APP DATA (J-P)
  // Row 2: column headers
  // Row 3+: data
  static const List<String> _headers = [
    'ProjectTitle', // A
    'Description', // B
    'RawLink', // C
    'AssignedToName', // D
    'Status', // E
    'CurrentWorkerName', // F
    'Approved', // G
    'FinalLink', // H
    '          ', // I — separator (spaces)
    'AddedOn', // J
    'UpdatedAt', // K
    'DueAt', // L
    'AssignedToEmail', // M
    'CurrentWorkerEmail', // N
    'AddedByApp', // O
    'TaskID', // P
  ];

  static const int _humanCols = 8; // A-H (human-editable incl. FinalLink)
  static const int _metaStartCol = 8; // I (0-based index of separator)
  static const int _totalCols = 16; // A-P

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
      // Merge A1:H1 = HUMAN DATA
      sheets.Request(
        mergeCells: sheets.MergeCellsRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 0,
            endRowIndex: 1,
            startColumnIndex: 0,
            endColumnIndex: _humanCols,
          ),
          mergeType: 'MERGE_ALL',
        ),
      ),
      // Merge J1:P1 = APP DATA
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
            endColumnIndex: _humanCols,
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
      // Row 1 separator (I) amber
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
      // Amber separator column I (whole column)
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
      // Grey metadata cells J-P (data rows only: row 3+)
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
        "'$_sheetName'!A3:P",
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
          'RawLink': r[2],
          'AssignedToName': r[3],
          'Status': r[4],
          'CurrentWorkerName': r[5],
          'Approved': r[6],
          'FinalLink': r[7],
          // r[8] is separator I
          'AddedOn': r[9],
          'UpdatedAt': r[10],
          'DueAt': r[11],
          'AssignedToEmail': r[12],
          'CurrentWorkerEmail': r[13],
          'AddedByApp': r[14],
          'TaskID': r[15],
        });
      }).toList();
    } catch (e) {
      print('❌ [SheetsService] getTasks error: $e');
      return [];
    }
  }

  Future<bool> createTask(String spreadsheetId, Task task) async {
    try {
      final nextRow = await _findNextRow(spreadsheetId);

      await _api.spreadsheets.values.update(
        sheets.ValueRange()..values = [_taskToRow(task)],
        spreadsheetId,
        "'$_sheetName'!A$nextRow:P$nextRow",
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
        "'$_sheetName'!A$rowIndex:P$rowIndex",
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
        "'$_sheetName'!A$rowIndex:P$rowIndex",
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
              ..range = "'$_sheetName'!N$rowIndex"
              ..values = [
                [workerEmail],
              ],
            sheets.ValueRange()
              ..range = "'$_sheetName'!K$rowIndex"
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
              ..range = "'$_sheetName'!K$rowIndex"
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
      task.rawLink, // C — RawLink
      task.assignedToName, // D
      task.status, // E
      task.currentWorkerName, // F
      task.approved, // G
      task.finalLink, // H — FinalLink
      '', // I — separator
      task.createdAt.toIso8601String(), // J — AddedOn
      task.updatedAt.toIso8601String(), // K — UpdatedAt
      task.deadline?.toIso8601String() ?? '', // L — DueAt
      task.assignedToEmail, // M
      task.currentWorkerEmail, // N
      task.addedByApp ? 'TRUE' : '', // O
      task.taskId, // P — TaskID
    ];
  }

  /// TaskID is in column P, data starts at row 3.
  Future<int> _findRowIndex(String spreadsheetId, String taskId) async {
    final response = await _api.spreadsheets.values.get(
      spreadsheetId,
      "'$_sheetName'!P3:P",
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

  /// Finds the first empty data row by scanning column P (TaskID).
  Future<int> _findNextRow(String spreadsheetId) async {
    final response = await _api.spreadsheets.values.get(
      spreadsheetId,
      "'$_sheetName'!P3:P",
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
