import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_email_spam_filter/core/services/windows_task_scheduler_service.dart';

void main() {
  group('WindowsTaskSchedulerService', () {
    // Sprint 87 F349: every test here runs against a fake runner. Before, three
    // tests ran the real `powershell.exe` (6-26 s each on the dev machine) and
    // deleted the real legacy task name. No test here starts PowerShell or
    // touches a real Task Scheduler task now. What this does NOT catch: the real
    // Get-ScheduledTask / Unregister-ScheduledTask behavior, or the production
    // runner (`powershell.exe` mapping). The get-status script's own missing-task
    // output shape is pinned below; the cmdlets are manual-validation territory.
    final calls = <String>[];
    late Future<PowerShellResult> Function(String) originalRunner;

    setUp(() {
      calls.clear();
      originalRunner = WindowsTaskSchedulerService.powerShellRunner;
      WindowsTaskSchedulerService.powerShellRunner = (scriptPath) async {
        // The script file exists only until cleanupScripts(), so capture its
        // text here. The result is the real get-status script's output for a
        // task that does not exist (generateGetStatusScript's catch branch).
        calls.add(File(scriptPath).readAsStringSync());
        return PowerShellResult(
          success: true,
          exitCode: 0,
          output: '{"exists": false}',
          error: '',
        );
      };
    });

    tearDown(() {
      WindowsTaskSchedulerService.powerShellRunner = originalRunner;
    });

    group('PowerShellResult', () {
      test('creates result with success status', () {
        // Arrange & Act
        final result = PowerShellResult(
          success: true,
          exitCode: 0,
          output: 'Task created successfully',
          error: '',
        );

        // Assert
        expect(result.success, isTrue);
        expect(result.exitCode, equals(0));
        expect(result.output, equals('Task created successfully'));
        expect(result.error, isEmpty);
      });

      test('creates result with failure status', () {
        // Arrange & Act
        final result = PowerShellResult(
          success: false,
          exitCode: 1,
          output: '',
          error: 'Task creation failed',
        );

        // Assert
        expect(result.success, isFalse);
        expect(result.exitCode, equals(1));
        expect(result.error, equals('Task creation failed'));
      });

      test('toString returns formatted string', () {
        // Arrange
        final result = PowerShellResult(
          success: true,
          exitCode: 0,
          output: 'test output',
          error: 'test error',
        );

        // Act
        final str = result.toString();

        // Assert
        expect(str, contains('success: true'));
        expect(str, contains('exitCode: 0'));
        expect(str, contains('output: test output'));
        expect(str, contains('error: test error'));
      });
    });

    group('createScheduledTask', () {
      test('returns false for disabled frequency', () async {
        // Act
        final result = await WindowsTaskSchedulerService.createScheduledTask(
          intervalMinutes: 0,
        );

        // Assert
        expect(result, isFalse);
      });

      // NOTE: Actual task creation tests would require Windows environment
      // and proper permissions. These are integration tests.
      // Unit tests focus on logic and error handling.
    });

    group('updateScheduledTask', () {
      test('calls deleteScheduledTask when frequency is disabled', () async {
        // Act
        final result = await WindowsTaskSchedulerService.updateScheduledTask(
          intervalMinutes: 0,
        );

        // Assert: it ran the delete script through the fake runner (the fake
        // reports success). What this does NOT catch: the real delete.
        expect(result, isTrue);
        expect(calls, hasLength(1));
        expect(calls.single, contains('Unregister-ScheduledTask'));
      });
    });

    group('getScheduleStatus', () {
      test('returns status map with exists field', () async {
        // Act
        final status = await WindowsTaskSchedulerService.getScheduleStatus();

        // Assert
        expect(status, isA<Map<String, dynamic>>());
        expect(status.containsKey('exists'), isTrue);
      });

      test('returns false exists when task does not exist', () async {
        // What this does NOT catch: a real Task Scheduler answering differently
        // from the fake's `{"exists": false}` (the real script's catch branch).
        final status = await WindowsTaskSchedulerService.getScheduleStatus();

        expect(status['exists'], isFalse);
        // Proves the fake was used: exactly one script ran, and it was the
        // read-only status query, not a delete or create.
        expect(calls, hasLength(1));
        expect(calls.single, contains('Get-ScheduledTask'));
        expect(calls.single, isNot(contains('Unregister-ScheduledTask')));
      });
    });

    group('getNextScheduledTime', () {
      test('returns null when task does not exist', () async {
        // What this does NOT catch: the real status JSON carrying a nextRunTime
        // for an existing task (parsed by the same method, not exercised here).
        final nextTime = await WindowsTaskSchedulerService.getNextScheduledTime();

        expect(nextTime, isNull);
        expect(calls, hasLength(1)); // the fake answered; no real query ran
      });
    });

    group('taskExists', () {
      test('returns false when task does not exist', () async {
        // What this does NOT catch: a real task that exists being reported as
        // missing (needs a live Task Scheduler; manual validation).
        final exists = await WindowsTaskSchedulerService.taskExists();

        expect(exists, isFalse);
        expect(calls, hasLength(1)); // the fake answered; no real query ran
      });
    });

    group('F264 AC-7: verifyAndRepairTaskPath uses the minutes it is GIVEN', () {
      // SOURCE-TEXT VERIFIED: the repair path shells out to Task Scheduler, so
      // a host test cannot run it; the defect it guards (guessing the interval
      // from the trigger's text: `contains('15')`, `'PT1H'`) is a property of
      // the source. What this does NOT catch: the caller passing the wrong
      // minutes -- main.dart's call is pinned by startup_interval_reconcile_test.
      late String body;
      setUpAll(() {
        final src = File('lib/core/services/windows_task_scheduler_service.dart')
            .readAsStringSync();
        final start = src.indexOf('static Future<bool> verifyAndRepairTaskPath(');
        final end = src.indexOf('static Future<List<String>>', start);
        expect(start, greaterThan(-1));
        expect(end, greaterThan(start));
        body = src.substring(start, end);
      });

      test('it requires the interval from its caller', () {
        expect(body.contains('required int intervalMinutes'), isTrue);
      });

      test('it recreates with that interval and parses no trigger string', () {
        expect(
            body.contains(
                'createScheduledTask(intervalMinutes: intervalMinutes'),
            isTrue);
        expect(body.contains('triggerFrequency'), isFalse,
            reason: 'recovering the interval from the trigger text was latent '
                'bug 3: 115 contains "15", and 90 matched nothing');
        expect(body.contains(".contains('15')"), isFalse);
        expect(body.contains('PT1H'), isFalse);
      });
    });
  });
}
