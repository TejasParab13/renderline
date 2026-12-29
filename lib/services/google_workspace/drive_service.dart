import 'package:googleapis/drive/v3.dart' as drive;

class DriveService {
  final drive.DriveApi _driveApi;

  DriveService(this._driveApi);

  static const String _rootFolderName = 'RenderLine Teams';

  /// Ensures the root folder + team folder exist, returns the team folder ID.
  Future<String> createTeamFolder(String teamName) async {
    print('📁 [DriveService] Creating folder for: $teamName');
    final rootFolderId = await _getOrCreateFolder(_rootFolderName, 'root');
    return _getOrCreateFolder(teamName, rootFolderId);
  }

  /// Renames the team folder from [oldName] to [newName].
  Future<void> renameTeamFolder(String oldName, String newName) async {
    try {
      final rootFolderId = await _getOrCreateFolder(_rootFolderName, 'root');
      final files = await _driveApi.files.list(
        q: "name = '$oldName' and mimeType = 'application/vnd.google-apps.folder' and '$rootFolderId' in parents and trashed = false",
        spaces: 'drive',
        $fields: 'files(id)',
      );

      if (files.files != null && files.files!.isNotEmpty) {
        final folderId = files.files!.first.id!;
        final folderFile = drive.File()..name = newName;
        await _driveApi.files.update(folderFile, folderId);
        print('✅ [DriveService] Folder renamed to $newName');
      }
    } catch (e) {
      print('❌ [DriveService] Error renaming folder: $e');
      rethrow;
    }
  }

  /// Renames any Drive file (e.g. a spreadsheet) to [newName].
  Future<void> renameFile(String fileId, String newName) async {
    try {
      final file = drive.File()..name = newName;
      await _driveApi.files.update(file, fileId);
      print('✅ [DriveService] File $fileId renamed to $newName');
    } catch (e) {
      print('❌ [DriveService] Error renaming file: $e');
      rethrow;
    }
  }

  /// Deletes the team's folder under `RenderLine Teams/` (and everything in it).
  Future<void> deleteTeamFolder(String teamName) async {
    try {
      final rootFolderId = await _getOrCreateFolder(_rootFolderName, 'root');
      final files = await _driveApi.files.list(
        q: "name = '$teamName' and mimeType = 'application/vnd.google-apps.folder' and '$rootFolderId' in parents and trashed = false",
        spaces: 'drive',
        $fields: 'files(id)',
      );

      final folderId = files.files?.isNotEmpty == true
          ? files.files!.first.id
          : null;
      if (folderId == null) {
        print('ℹ️ [DriveService] Folder "$teamName" not found (already gone)');
        return;
      }

      await _driveApi.files.delete(folderId);
      print('✅ [DriveService] Folder "$teamName" deleted');
    } on drive.DetailedApiRequestError catch (e) {
      if (e.status == 404) {
        print('ℹ️ [DriveService] Folder "$teamName" already gone (404)');
        return;
      }
      print('❌ [DriveService] Error deleting folder: $e');
    } catch (e) {
      print('❌ [DriveService] Error deleting folder: $e');
    }
  }

  /// Sets the Drive file so that anyone with the link can view it.
  Future<void> makeFileLinkShareable(String fileId) async {
    try {
      final permission = drive.Permission()
        ..type = 'anyone'
        ..role = 'reader';
      await _driveApi.permissions.create(
        permission,
        fileId,
        sendNotificationEmail: false,
      );
      print('✅ [DriveService] File $fileId set to anyone-with-link (viewer)');
    } catch (e) {
      // Permission may already exist / domain restrictions — don't fail setup.
      print('⚠️ [DriveService] Could not set link-share on $fileId: $e');
    }
  }

  /// Permanently deletes a Drive file/folder. 404 (already gone) is ignored.
  Future<void> deleteFile(String fileId) async {
    try {
      await _driveApi.files.delete(fileId);
      print('✅ [DriveService] File $fileId deleted');
    } on drive.DetailedApiRequestError catch (e) {
      if (e.status == 404) {
        print('ℹ️ [DriveService] File $fileId already gone (404)');
        return;
      }
      print('❌ [DriveService] Error deleting file: $e');
    } catch (e) {
      print('❌ [DriveService] Error deleting file: $e');
    }
  }

  /// Grants [email] reader access to a Drive file.
  Future<void> shareFileWithUser(String fileId, String email) async {
    try {
      final permission = drive.Permission()
        ..type = 'user'
        ..role = 'reader'
        ..emailAddress = email;

      await _driveApi.permissions.create(
        permission,
        fileId,
        sendNotificationEmail: false,
      );
      print('✅ [DriveService] Shared $fileId with $email');
    } catch (e) {
      print('❌ [DriveService] Error sharing file: $e');
    }
  }

  /// Lists Drive files matching a query.
  Future<List<drive.File>> listFiles(String query) async {
    final files = await _driveApi.files.list(
      q: query,
      spaces: 'drive',
      $fields: 'files(id,name,mimeType)',
    );
    return files.files ?? const [];
  }

  Future<String> _getOrCreateFolder(String folderName, String parentId) async {
    final files = await _driveApi.files.list(
      q: "name = '$folderName' and mimeType = 'application/vnd.google-apps.folder' and '$parentId' in parents and trashed = false",
      spaces: 'drive',
      $fields: 'files(id)',
    );

    if (files.files != null && files.files!.isNotEmpty) {
      return files.files!.first.id!;
    }

    final folder = drive.File()
      ..name = folderName
      ..mimeType = 'application/vnd.google-apps.folder'
      ..parents = [parentId];

    final created = await _driveApi.files.create(folder);
    return created.id!;
  }
}
