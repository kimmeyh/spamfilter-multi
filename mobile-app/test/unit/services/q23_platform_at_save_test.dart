/// q23 (Sprint 87, MV-4 iPad): a new Gmail App Password (IMAP) account must
/// scan `[Gmail]/Spam` on its FIRST scan.
///
/// The `accounts` row (which stores `gmail-imap`) was written only when a scan
/// started, after the scan screen had already resolved the folders. With no
/// row, `SettingsStore` fell back to the email heuristic, which maps any
/// `@gmail.` address to the Gmail API and its `SPAM` label. The first scan
/// showed "Folder not found: SPAM" and skipped the Spam folder. The fix writes
/// the row (upsert) when the account is saved.
///
/// **What these tests do NOT catch** (CLAUDE.md IMP-1): an account-save path
/// that does not end in `_finishAccountAdded`. Today all of them do (App
/// Password, Google Sign-In and its WebView / manual-token fallbacks, Sign In
/// Again), which the wiring test pins only for that one function. They also do
/// not read an account-level folder OVERRIDE saved under the old sign-in
/// method; that override still wins, by design (`getEffectiveFolders` tier 2).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_email_spam_filter/core/storage/account_store.dart';
import 'package:my_email_spam_filter/core/storage/database_helper.dart';
import 'package:my_email_spam_filter/core/storage/settings_store.dart';
import '../../helpers/database_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(DatabaseTestHelper.initializeFfi);

  late DatabaseTestHelper testHelper;
  late DatabaseHelper dbHelper;
  late AccountStore accounts;
  late SettingsStore settings;

  setUp(() async {
    testHelper = DatabaseTestHelper();
    await testHelper.setUp();
    dbHelper = testHelper.dbHelper;
    accounts = AccountStore(dbHelper);
    settings = SettingsStore(dbHelper);
  });

  tearDown(() async => testHelper.tearDown());

  const id = 'someone@gmail.com'; // bare email: the IMAP account id shape

  group('q23: folders before the first scan', () {
    test('BASELINE (the bug): with no accounts row, a bare @gmail.com id gets '
        'the Gmail API label SPAM', () async {
      final folders = await settings.getEffectiveFolders(id);
      expect(folders, contains('SPAM'));
      expect(folders, isNot(contains('[Gmail]/Spam')));
    });

    test('THE FIX: a gmail-imap account saved with a bare @gmail.com id '
        'resolves [Gmail]/Spam before any scan', () async {
      await accounts.upsertPlatform(
          accountId: id, platformId: 'gmail-imap', email: id);
      final folders = await settings.getEffectiveFolders(id);
      expect(folders, contains('[Gmail]/Spam'));
      expect(folders, isNot(contains('SPAM')));
    });

    test('a Google Sign-In (gmail) account keeps the API label', () async {
      await accounts.upsertPlatform(
          accountId: id, platformId: 'gmail', email: id);
      expect(await settings.getEffectiveFolders(id), contains('SPAM'));
    });
  });

  group('q23: replacing the sign-in method updates the stored platform', () {
    test('App Password -> Google Sign-In: platform becomes gmail, folders '
        'follow', () async {
      await accounts.upsertPlatform(
          accountId: id, platformId: 'gmail-imap', email: id);
      await accounts.upsertPlatform(
          accountId: id, platformId: 'gmail', email: id);
      final row = await accounts.getAccount(id);
      expect(row!['platform_id'], 'gmail',
          reason: 'an insert-if-missing would keep gmail-imap and its '
              '[Gmail]/Spam name on the Gmail API (MV-4 IMG_0051-0052)');
      expect(await settings.getEffectiveFolders(id), contains('SPAM'));
    });

    test('the update keeps the row history (date_added, last_scanned)',
        () async {
      await accounts.upsertPlatform(
          accountId: id, platformId: 'gmail-imap', email: id);
      final db = await dbHelper.database;
      await db.update('accounts', {'last_scanned': 12345},
          where: 'account_id = ?', whereArgs: [id]);
      final before = await accounts.getAccount(id);
      await accounts.upsertPlatform(
          accountId: id, platformId: 'gmail', email: id);
      final after = await accounts.getAccount(id);
      expect(after!['date_added'], before!['date_added']);
      expect(after['last_scanned'], 12345);
      expect((await accounts.getAllAccounts()).length, 1);
    });
  });

  group('q23: the account-save path calls it', () {
    test('_finishAccountAdded stores the platform and awaits it before the '
        'scan screen opens', () {
      final source = File('lib/ui/screens/account_setup_screen.dart')
          .readAsStringSync();
      final start = source.indexOf('Future<void> _finishAccountAdded(');
      expect(start, greaterThan(-1));
      final end = source.indexOf('Future<void> _startGmailOAuth()', start);
      final body = source.substring(start, end);
      final call = body.indexOf('.upsertPlatform(');
      final awaitIt = body.indexOf('await storePlatform;');
      final push = body.indexOf('pushReplacement(');
      expect(call, greaterThan(-1));
      expect(awaitIt, greaterThan(call));
      expect(push, greaterThan(awaitIt),
          reason: 'the scan screen resolves folders as it opens; the row must '
              'exist first');
    });

    // SOURCE-TEXT VERIFIED: the save path needs a real AccountSetupScreen with
    // live sign-in and a database that fails only the accounts write. What
    // would settle it: a widget test with an injectable AccountStore that
    // throws, or a manual run with the accounts table locked, showing the
    // orange "Could not save the sign-in type for ..." message.
    test('7.7.1 M1: a failed platform write is shown to the user, not only '
        'logged', () {
      final source = File('lib/ui/screens/account_setup_screen.dart')
          .readAsStringSync();
      final start = source.indexOf('Future<void> _finishAccountAdded(');
      final end = source.indexOf('Future<void> _startGmailOAuth()', start);
      final body = source.substring(start, end);
      final onError = body.indexOf('platformFailed = true;');
      expect(onError, greaterThan(body.indexOf('.upsertPlatform(')));
      expect(body.contains('if (refreshFailed || platformFailed)'), isTrue,
          reason: 'the orange warning must fire on a platform-write failure');
      expect(body.contains("'save the sign-in type'"), isTrue);
    });
  });
}
