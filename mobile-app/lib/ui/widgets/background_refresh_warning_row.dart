import 'package:flutter/material.dart';

import '../../core/services/ios_background_refresh.dart';

/// F67c R-7 (Sprint 88): Settings > Background warning, shown only when iOS
/// Background App Refresh is off for the app (or not allowed), because then iOS
/// never starts a background scan.
///
/// Shows NOTHING when the status is available, unknown, or could not be read
/// (the card's "could not check" rule: no warning on a guess).
///
/// The status is re-read whenever the app returns to the foreground, because
/// the user changes it in the Settings app, outside the app. Mirrors
/// [BatteryOptimizationRow], the Android counterpart.
///
/// ADR-0042: iOS only (declared exception,
/// `PlatformCapabilities.hasBackgroundRefreshSetting`); the caller shows this
/// row only where that is true.
class BackgroundRefreshWarningRow extends StatefulWidget {
  /// [readStatus] and [openSettings] are test seams.
  const BackgroundRefreshWarningRow({
    super.key,
    this.readStatus,
    this.openSettings,
  });

  final Future<IosBackgroundRefreshStatus> Function()? readStatus;
  final Future<bool> Function()? openSettings;

  /// The text for [IosBackgroundRefreshStatus.denied] (card R-7, device-neutral
  /// for iPhone and iPad, q38 = b).
  static const String offText =
      'Background App Refresh is off for this app. Turn it on in Settings > '
      'General > Background App Refresh, or background scans will not run.';

  /// The text for [IosBackgroundRefreshStatus.restricted].
  static const String restrictedText =
      'Background App Refresh is not allowed on this device right now (Low '
      'Power Mode or a device restriction), so background scans will not run.';

  @override
  State<BackgroundRefreshWarningRow> createState() =>
      _BackgroundRefreshWarningRowState();
}

class _BackgroundRefreshWarningRowState
    extends State<BackgroundRefreshWarningRow> with WidgetsBindingObserver {
  IosBackgroundRefreshStatus? _status;
  bool _openFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final value =
        await (widget.readStatus ?? IosBackgroundRefresh.status)();
    if (!mounted) return;
    setState(() => _status = value);
  }

  Future<void> _open() async {
    final opened =
        await (widget.openSettings ?? IosBackgroundRefresh.openAppSettings)();
    if (!mounted) return;
    setState(() => _openFailed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final String text;
    switch (_status) {
      case IosBackgroundRefreshStatus.denied:
        text = BackgroundRefreshWarningRow.offText;
      case IosBackgroundRefreshStatus.restricted:
        text = BackgroundRefreshWarningRow.restrictedText;
      case IosBackgroundRefreshStatus.available:
      case IosBackgroundRefreshStatus.unknown:
      case IosBackgroundRefreshStatus.couldNotCheck:
      case null:
        return const SizedBox.shrink();
    }
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      key: const Key('background_refresh_warning'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: colors.error, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(text,
                    key: const Key('background_refresh_warning_text'),
                    style: textTheme.bodySmall),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('background_refresh_open_settings'),
              onPressed: _open,
              child: const Text('Open Settings'),
            ),
          ),
          if (_openFailed)
            Text(
                'Could not open Settings. Open the Settings app, then General '
                '> Background App Refresh.',
                style: textTheme.bodySmall),
        ],
      ),
    );
  }
}
