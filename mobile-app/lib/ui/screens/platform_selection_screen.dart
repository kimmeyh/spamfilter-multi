import 'package:flutter/material.dart';
import '../../adapters/email_providers/platform_registry.dart';
import '../../adapters/email_providers/spam_filter_platform.dart';
import '../widgets/app_bar_with_exit.dart';
import 'account_setup_screen.dart';
import 'help_screen.dart';
import 'scan_progress_screen.dart';
import '../widgets/standard_app_bar_actions.dart';
import '../widgets/screen_version_line.dart'; // F229 (Sprint 73)
import '../widgets/system_inset_wrapper.dart'; // F209 (Sprint 69)

/// Platform selection screen - first step in account setup
/// 
/// Displays available email providers (AOL, Gmail, Outlook, Yahoo)
/// and guides user to appropriate setup form
class PlatformSelectionScreen extends StatefulWidget {
  const PlatformSelectionScreen({super.key});

  @override
  State<PlatformSelectionScreen> createState() =>
      _PlatformSelectionScreenState();
}

class _PlatformSelectionScreenState extends State<PlatformSelectionScreen> {
  /// Shared by the Scrollbar and the SingleChildScrollView so the thumb is
  /// always visible (Sprint 87 MV-5, Harold: the page needs a scroll bar on
  /// Windows). Same pattern as the Help screen.
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Get all supported platforms for display (excludes demo - handled separately)
  List<PlatformInfo> _getSupportedPlatforms() {
    final allPlatforms = PlatformRegistry.getSupportedPlatforms();
    return allPlatforms.where((p) => p.phase <= 2 && p.phase != 0).toList();
  }

  /// Navigate directly to Demo Scan screen (no account setup needed)
  void _startDemoMode() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const ScanProgressScreen(
          platformId: 'demo',
          platformDisplayName: 'Demo Mode',
          accountId: 'demo@example.com',
          accountEmail: 'demo@example.com',
        ),
      ),
    );
  }

  /// Navigate to account setup screen for selected platform
  void _selectPlatform(PlatformInfo platformInfo) {
    Navigator.of(context)
        .push<bool>(
      MaterialPageRoute(
        builder: (context) => AccountSetupScreen(
          platformId: platformInfo.id,
          platformDisplayName: platformInfo.displayName,
        ),
      ),
    )
        .then((added) {
      if (added == true && mounted) {
        Navigator.of(context).pop(true);
      }
    });
  }

  /// Show setup instructions for selected platform
  void _showSetupInstructions(PlatformInfo platformInfo) {
    showDialog(
      context: context,
      builder: (context) => _SetupInstructionsDialog(
        platformInfo: platformInfo,
        onProceed: () {
          Navigator.of(context).pop();
          _selectPlatform(platformInfo);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final platforms = _getSupportedPlatforms();

    return SystemInsetWrapper(
      child: Scaffold(
        appBar: AppBarWithExit(
          title: const Text('Select Email Provider'),
          elevation: 0,
          // F55 (Sprint 33): standardized icon order -- Accounts, Help.
          // Settings omitted here: the settings UI needs an accountId context
          // which does not exist on the pre-account-creation screen. X auto-
          // appended on Windows by AppBarWithExit.
          // F134 (Sprint 52): declared via the ONE shared builder. Accounts then
          // Help was already canonical here; the builder keeps it that way and
          // makes it structurally impossible to drift.
          actions: StandardAppBarActions.build(
            context: context,
            helpSection: HelpSection.accountSetup,
            includeNoRuleReview: false,
            includeScanHistory: false,
            includeSettings: false,
          ),
        ),
        body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.max,
        children: [
          const ScreenVersionLine(),
          Expanded(child: Scrollbar(
          controller: _scrollController,
          thumbVisibility: true,
          child: SelectionArea(
          child: SingleChildScrollView(
            controller: _scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header section with introduction
                Container(
                  color: Theme.of(context).colorScheme.surface,
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Choose Your Email Provider',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Select your email provider to get started with spam filtering',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                      const SizedBox(height: 16),
                      // [UPDATED] Sprint 19: Demo Mode as direct-launch card
                      Card(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        child: ListTile(
                          leading: Icon(Icons.science_outlined, color: Colors.purple.shade400),
                          title: const Text('Try Demo Mode'),
                          subtitle: const Text('Test with 50+ sample emails (no email account needed)'),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: _startDemoMode,
                        ),
                      ),
                    ],
                  ),
                ),

                // Platform cards section
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Phase 1 - MVP platforms
                      _buildPhaseHeader('Available Now', 1),
                      const SizedBox(height: 12),
                      ...platforms
                          .where((p) => p.phase == 1)
                          .map((p) => _buildPlatformCard(p))
                          .toList(),

                      // Phase 2 platforms. The header is drawn only when a
                      // phase 2 provider exists (Sprint 88 q45: with none, an
                      // empty "Coming Soon" header showed in the store images).
                      if (platforms.any((p) => p.phase == 2)) ...[
                        const SizedBox(height: 24),
                        _buildPhaseHeader('Coming Soon', 2),
                        const SizedBox(height: 12),
                        ...platforms
                            .where((p) => p.phase == 2)
                            .map((p) => _buildPlatformCard(p)),
                      ],

                      // Info section
                      const SizedBox(height: 32),
                      _buildInfoCard(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ))),
        ],
      ),
      ),
    );
  }

  /// Build section header for platform phases
  Widget _buildPhaseHeader(String label, int phase) {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: Colors.grey[300],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: Colors.grey[300],
          ),
        ),
      ],
    );
  }

  /// Build individual platform card
  Widget _buildPlatformCard(PlatformInfo platformInfo) {
    final isPhase2 = platformInfo.phase == 2;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: SizedBox(
          width: 48,
          height: 48,
          child: Container(
            decoration: BoxDecoration(
              color: isPhase2
                  ? Colors.grey[200]
                  : Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: _getPlatformIcon(platformInfo.id, isPhase2),
            ),
          ),
        ),
        title: Row(
          children: [
            // Flexible: a long name at a phone width or a large system font
            // size wraps instead of overflowing the row (Sprint 88 q45 test).
            Flexible(child: Text(platformInfo.displayName)),
            if (isPhase2)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Phase 2',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[900],
                    ),
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              platformInfo.description,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 4),
            Text(
              _getAuthMethodLabel(platformInfo.authMethod),
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey.shade600,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        trailing: isPhase2
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Soon',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600,
                  ),
                ),
              )
            : const Icon(
                Icons.arrow_forward_ios,
                size: 16,
              ),
        enabled: !isPhase2,
        onTap: isPhase2
            ? () => _showComingSoonDialog(platformInfo)
            : () => _showSetupInstructions(platformInfo),
        selected: false,
      ),
    );
  }

  /// Build information card with helpful tips
  Widget _buildInfoCard() {
    return Card(
      color: Colors.blue[50],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.blue[700],
                ),
                const SizedBox(width: 12),
                Text(
                  'App Passwords',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              // MV-Q5 (Sprint 77): "never ask for your main account
              // password" stopped being true when F192 added Custom IMAP,
              // which asks for exactly that.
              'For security, Gmail, AOL, Yahoo and iCloud never need your main account password.\n\n- Gmail uses Google Sign-In (OAuth 2.0).\n- AOL/Yahoo/iCloud use an App Password.\n- A Custom IMAP Server uses your normal Password for that server.\n\nTap on your provider to see setup steps.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.blue[900],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Show dialog for Phase 2 platforms (coming soon)
  void _showComingSoonDialog(PlatformInfo platformInfo) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Coming Soon'),
        content: SelectionArea(
          child: Text(
            '${platformInfo.displayName} support is planned for Phase 2.\n\n'
            'For now, you can use ${platformInfo.displayName} via our generic IMAP support if you have an app password available.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got It'),
          ),
        ],
      ),
    );
  }

  /// Get auth method display label
  String _getAuthMethodLabel(AuthMethod authMethod) {
    return switch (authMethod) {
      AuthMethod.none => 'No Authentication (Demo)',
      AuthMethod.appPassword => 'App Password Authentication',
      AuthMethod.oauth2 => 'OAuth 2.0 Sign-In',
      AuthMethod.basicAuth => 'Email & Password',
      AuthMethod.apiKey => 'API Key Authentication',
    };
  }

  /// Get platform-specific icon
  Widget _getPlatformIcon(String platformId, bool isDisabled) {
    final color = isDisabled ? Colors.grey[400] : null;
    switch (platformId) {
      case 'aol':
        return Icon(
          Icons.mail,
          color: color,
        );
      case 'gmail':
        return Icon(
          Icons.mail,
          color: color,
        );
      case 'outlook':
        return Icon(
          Icons.mail,
          color: color,
        );
      case 'yahoo':
        return Icon(
          Icons.mail,
          color: color,
        );
      case 'icloud':
        return Icon(
          Icons.mail,
          color: color,
        );
      default:
        return Icon(
          Icons.mail,
          color: color,
        );
    }
  }
}

/// Dialog displaying platform-specific setup instructions
class _SetupInstructionsDialog extends StatefulWidget {
  final PlatformInfo platformInfo;
  final VoidCallback onProceed;

  const _SetupInstructionsDialog({
    required this.platformInfo,
    required this.onProceed,
  });

  @override
  State<_SetupInstructionsDialog> createState() =>
      _SetupInstructionsDialogState();
}

class _SetupInstructionsDialogState extends State<_SetupInstructionsDialog> {
  late bool _understood;

  @override
  void initState() {
    super.initState();
    // Gmail uses OAuth, so no app password checkbox needed
    _understood = widget.platformInfo.id == 'gmail';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.platformInfo.displayName} Setup'),
      content: SelectionArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                // Sprint 75 (Harold Q2 at Manual Validation): Gmail signs in
                // with Google -- the app-password sentence is for the IMAP
                // providers only (it contradicted the "No app password
                // needed" box below). Same id check as the checkbox.
                widget.platformInfo.id == 'gmail'
                    ? 'Here is what happens when you connect:'
                    : widget.platformInfo.id == 'imap'
                        // F192: a custom server is set up from details your
                        // email provider publishes, not from an app password.
                        ? 'Before connecting, find these details from your email provider:'
                        : 'Before connecting, you\'ll need to generate an app password:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            _buildSetupSteps(),
            const SizedBox(height: 16),
            if (widget.platformInfo.id != 'gmail')
              CheckboxListTile(
                value: _understood,
                onChanged: (value) =>
                    setState(() => _understood = value ?? false),
                title: Text(widget.platformInfo.id == 'imap'
                    ? 'I have my server details and password ready'
                    : 'I have my app password ready'),
                contentPadding: EdgeInsets.zero,
              ),
            if (widget.platformInfo.id == 'gmail')
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_open, color: Colors.blue.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Google Sign-In opens when you continue. No app password needed.',
                        style: TextStyle(color: Colors.blue.shade900, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _understood ? widget.onProceed : null,
          child: const Text('Continue'),
        ),
      ],
    );
  }

  /// Build platform-specific setup steps
  Widget _buildSetupSteps() {
    return switch (widget.platformInfo.id) {
      'aol' => _buildAolSteps(),
      'yahoo' => _buildYahooSteps(),
      'icloud' => _buildICloudSteps(),
      'gmail' => _buildGmailSteps(),
      'imap' => _buildCustomImapSteps(),
      _ => _buildGenericSteps(),
    };
  }

  /// F192 (Sprint 77): what to gather before the Custom IMAP form. The words
  /// "server name", "port" and "encryption" match the form's field labels.
  Widget _buildCustomImapSteps() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStep(1, 'The IMAP server name your provider lists (it often '
            'starts with "imap")'),
        _buildStep(2, 'The port and encryption: usually 993 with SSL/TLS, '
            'or 143 with STARTTLS'),
        _buildStep(3, 'Your login name (often your email address) and your '
            'password, or an app password if your provider requires one'),
        _buildStep(4, 'Passwords are never sent without encryption'),
      ],
    );
  }

  Widget _buildGmailSteps() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStep(1, 'Click Continue to open Google sign-in'),
        _buildStep(2, 'Choose the Google account you want to connect'),
        _buildStep(3, 'Approve Gmail access so spam filtering can read messages'),
        _buildStep(4, 'Return to the app to finish setup'),
      ],
    );
  }

  Widget _buildAolSteps() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // AOL runs on the same Yahoo account platform, so it received the
        // same relabelling: "External connections" / "Create app password".
        _buildStep(1, 'Go to login.aol.com/account/security'),
        _buildStep(2, 'Under "External connections", click "Create app '
            'password"'),
        _buildStep(3, 'Enter a name, for example "MyEmailSpamFilter"'),
        _buildStep(4, 'Click "Generate password"'),
        _buildStep(5, 'Copy the password now -- it is shown only once'),
      ],
    );
  }

  // Steps below match each vendor's CURRENT page, verified 2026-09-09 against
  // help.yahoo.com SLN15241 and support.apple.com/en-us/102654. The previous
  // wording described UI that no longer exists and actively misdirected Harold
  // during F191 validation -- see docs/APP_PASSWORD_SETUP.md for the full
  // walkthrough, the preconditions and the known failure modes.
  Widget _buildYahooSteps() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The section is "External connections" and the button is "Create app
        // password". The old "Generate app password" wording, and the "Other
        // App" dropdown step, are both gone from Yahoo's flow.
        _buildStep(1, 'Go to login.yahoo.com/account/security'),
        _buildStep(2, 'Under "External connections", click "Create app '
            'password"'),
        _buildStep(3, 'Enter a name, for example "MyEmailSpamFilter"'),
        _buildStep(4, 'Click "Generate password"'),
        _buildStep(5, 'Copy the password now -- it is shown only once'),
      ],
    );
  }

  Widget _buildICloudSteps() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // FOUR of the six previous steps were wrong: appleid.apple.com (now
        // account.apple.com), "Account Security" (now "Sign-In and Security"),
        // "App Passwords" (now "App-Specific Passwords"), and an "Other
        // (specify)" step that does not exist. Apple ALSO surfaces a
        // Two-Factor Authentication panel on the same page, which is a
        // different thing and is where Harold landed first.
        _buildStep(1, 'Go to account.apple.com and sign in'),
        _buildStep(2, 'Requires two-factor authentication -- Apple does not '
            'offer app-specific passwords without it'),
        _buildStep(3, 'In "Sign-In and Security", select "App-Specific '
            'Passwords" (NOT the Two-Factor Authentication panel)'),
        _buildStep(4, 'Select "Generate an app-specific password"'),
        _buildStep(5, 'Name it, for example "MyEmailSpamFilter"'),
        _buildStep(6, 'Copy it WITH the hyphens (abcd-efgh-ijkl-mnop)'),
      ],
    );
  }

  Widget _buildGenericSteps() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStep(1, 'Visit your email provider\'s account settings'),
        _buildStep(2, 'Look for "Security" or "App Passwords" section'),
        _buildStep(3, 'Generate a new app password'),
        _buildStep(4, 'Copy the generated password'),
      ],
    );
  }

  Widget _buildStep(int number, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$number',
                // 7.7.1 M-2: white on the dark theme's tone-80 primary is
                // ~1.7:1; onPrimary is the contrast pair (as F374 did in
                // app_password_instructions.dart).
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              // Sprint 87 MV-5 (Harold): a fixed grey[700] was dim on the
              // dark dialog; onSurface matches the text above and below in
              // both themes.
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
