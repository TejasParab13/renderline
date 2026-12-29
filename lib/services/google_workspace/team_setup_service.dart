import 'package:googleapis/drive/v3.dart' as drive;

import 'drive_service.dart';
import 'sheets_service.dart';

/// Orchestrates the Drive + Sheets pipeline to set up a team's sheet assets:
/// 1. Ensure the `RenderLine Teams` root folder + team subfolder exist (Drive).
/// 2. Create a new blank spreadsheet (Sheets).
/// 3. Move the spreadsheet from Drive root into the team folder (Drive).
/// 4. Configure tabs, headers, frozen row, and formatting (Sheets).
///
/// Stateless — safe to construct per call.
class TeamSetupService {
  final DriveService _drive;
  final SheetsService _sheets;
  final drive.DriveApi _driveApi;

  TeamSetupService(this._drive, this._sheets, this._driveApi);

  /// Runs the full setup pipeline and returns:
  ///   - `sheetId`: the new spreadsheet ID
  ///   - `sheetUrl`: browser URL to the new sheet
  ///   - `folderId`: the team folder ID in Drive
  Future<Map<String, String>> setupTeam(String teamName) async {
    // 1. Drive: ensure folder structure, get team folder id.
    final folderId = await _drive.createTeamFolder(teamName);

    // 2. Sheets: create the blank spreadsheet (lands in Drive root by default).
    final sheetId = await _sheets.createSpreadsheet(teamName);

    // 3. Drive: move the new spreadsheet into the team folder.
    final existing =
        await _driveApi.files.get(sheetId, $fields: 'parents') as drive.File;
    final previousParents = (existing.parents ?? []).join(',');

    await _driveApi.files.update(
      drive.File(),
      sheetId,
      addParents: folderId,
      removeParents: previousParents,
      $fields: 'id,parents',
    );

    // 3b. Drive: make the sheet viewable via link (no per-user share needed).
    await _drive.makeFileLinkShareable(sheetId);

    // 4. Sheets: set up tabs, headers, and formatting.
    await _sheets.setupTabs(sheetId);

    return {
      'sheetId': sheetId,
      'sheetUrl': 'https://docs.google.com/spreadsheets/d/$sheetId/edit',
      'folderId': folderId,
    };
  }
}
