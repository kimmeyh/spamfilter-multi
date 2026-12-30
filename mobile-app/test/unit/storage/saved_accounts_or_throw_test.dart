// Sprint 88 5.1.2 F3: `getSavedAccounts` returns [] when the keychain read
// fails, and the iOS scheduler cancels its one task when it sees no account.
// So the scheduler and the iOS worker read through `getSavedAccountsOrThrow`,
// which lets the failure reach their own catch (scheduler: ok false, task
// kept; worker: the R-8 line says "failed: <reason>").
//
// What this does NOT catch: whether iOS really fails the read before first
// unlock (device only), and a NEW caller that does something destructive
// with `getSavedAccounts()` (the source gate names only today's two).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_email_spam_filter/adapters/storage/secure_credentials_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  Object? readResult;
  var readThrows = false;

  setUp(() {
    readResult = null;
    readThrows = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'read') {
        if (readThrows) {
          throw PlatformException(code: 'keychain', message: 'locked');
        }
        return readResult;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('a failed read: OrThrow throws, the lenient read still returns []',
      () async {
    readThrows = true;
    final store = SecureCredentialsStore();
    await expectLater(store.getSavedAccountsOrThrow(), throwsA(anything));
    expect(await store.getSavedAccounts(), isEmpty);
  });

  test('a readable list: both reads agree; absent or empty is []', () async {
    final store = SecureCredentialsStore();
    readResult = 'a@x.com,b@x.com';
    expect(await store.getSavedAccountsOrThrow(), ['a@x.com', 'b@x.com']);
    expect(await store.getSavedAccounts(), ['a@x.com', 'b@x.com']);
    readResult = null;
    expect(await store.getSavedAccountsOrThrow(), isEmpty);
    readResult = '';
    expect(await store.getSavedAccountsOrThrow(), isEmpty);
  });

  test('the iOS scheduler and worker read the account list with OrThrow', () {
    for (final path in [
      'lib/core/services/background_scan_scheduler.dart',
      'lib/core/services/background_scan_ios_worker.dart',
    ]) {
      final src = File(path).readAsStringSync();
      expect(src, contains('getSavedAccountsOrThrow()'), reason: path);
      expect(src.contains('.getSavedAccounts()'), isFalse,
          reason: '$path must not read the lenient list (F3)');
    }
  });
}
