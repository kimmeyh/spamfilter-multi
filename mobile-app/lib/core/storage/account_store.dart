import 'package:logger/logger.dart';
import '../../util/redact.dart';
import 'database_helper.dart';

/// Store for account operations
class AccountStore {
  final DatabaseHelper _dbHelper;
  final Logger _logger = Logger();

  AccountStore(this._dbHelper);

  /// Get all accounts
  Future<List<Map<String, dynamic>>> getAllAccounts() async {
    try {
      final db = await _dbHelper.database;
      final result = await db.query('accounts');
      _logger.d('Retrieved ${result.length} accounts from database');
      return result;
    } catch (e) {
      _logger.e('Failed to get all accounts', error: e);
      rethrow;
    }
  }

  /// Get account by ID
  Future<Map<String, dynamic>?> getAccount(String accountId) async {
    try {
      final db = await _dbHelper.database;
      final result = await db.query(
        'accounts',
        where: 'account_id = ?',
        whereArgs: [accountId],
        limit: 1,
      );

      if (result.isEmpty) {
        return null;
      }

      return result.first;
    } catch (e) {
      _logger.e('Failed to get account', error: e);
      rethrow;
    }
  }

  /// Insert a new account
  Future<void> insertAccount({
    required String accountId,
    required String platformId,
    required String email,
    String? displayName,
  }) async {
    try {
      final db = await _dbHelper.database;
      await db.insert(
        'accounts',
        {
          'account_id': accountId,
          'platform_id': platformId,
          'email': email,
          'display_name': displayName,
          'date_added': DateTime.now().millisecondsSinceEpoch,
        },
      );
      _logger.d('Inserted account: ${Redact.accountId(accountId)}');
    } catch (e) {
      _logger.e('Failed to insert account', error: e);
      rethrow;
    }
  }

  /// q23 (Sprint 87): record [platformId] for [accountId] when the account is
  /// SAVED, inserting the row if it is missing and updating the platform if it
  /// exists.
  ///
  /// Why at save time: folder defaults are read from this row
  /// (`SettingsStore._providerDefaultsFor`) BEFORE the first scan starts, and
  /// the scan was the only writer (`EmailScanProvider._ensureAccountRow`,
  /// insert-if-missing). With no row, a bare `@gmail.com` App Password (IMAP)
  /// account fell back to the email heuristic, which maps it to the Gmail API
  /// (`SPAM`), so its first scan skipped `[Gmail]/Spam` (MV-4 iPad).
  ///
  /// Why update: one address can be re-added with a different sign-in method
  /// (MV-4 IMG_0051: Google Sign-In replaced the App Password account). An
  /// insert-if-missing would keep the OLD platform and its folder names.
  /// Only `platform_id` changes on an existing row; date_added, last_scanned
  /// and last_history_id (the user's history) are kept.
  Future<void> upsertPlatform({
    required String accountId,
    required String platformId,
    required String email,
  }) async {
    final db = await _dbHelper.database;
    final updated = await db.update(
      'accounts',
      {'platform_id': platformId},
      where: 'account_id = ?',
      whereArgs: [accountId],
    );
    if (updated == 0) {
      await db.insert('accounts', {
        'account_id': accountId,
        'platform_id': platformId,
        'email': email,
        'date_added': DateTime.now().millisecondsSinceEpoch,
      });
    }
    _logger.d('Stored platform $platformId for ${Redact.accountId(accountId)}');
  }

  /// Delete account by ID
  Future<void> deleteAccount(String accountId) async {
    try {
      final db = await _dbHelper.database;
      await db.delete(
        'accounts',
        where: 'account_id = ?',
        whereArgs: [accountId],
      );
      _logger.d('Deleted account: ${Redact.accountId(accountId)}');
    } catch (e) {
      _logger.e('Failed to delete account', error: e);
      rethrow;
    }
  }
}
