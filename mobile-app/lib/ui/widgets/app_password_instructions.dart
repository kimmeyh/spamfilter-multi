import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// [ISSUE #178] Gmail App Password setup instructions.
///
/// Step-by-step instructions for creating a Google App Password.
/// These steps are current as of February 2026.
///
/// F374 (Sprint 87): extracted from `account_setup_screen.dart` so a widget
/// test can render it without the screen's providers and stores. Shared Dart,
/// the same on Windows, Android and iPhone (ADR-0042): there is no platform
/// branch in this file.
class AppPasswordInstructions extends StatelessWidget {
  const AppPasswordInstructions({super.key});

  @override
  Widget build(BuildContext context) {
    // F374: the panel's surface and text colors come from the theme, so the
    // panel follows the system theme (ThemeMode.system) and keeps the text on
    // its own surface. The help icon's orange is a fixed accent, not text
    // (7.7.1 L-1: the comment said "every color"; validated as is in MV-5).
    final scheme = Theme.of(context).colorScheme;
    final headingStyle = TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 13,
      color: scheme.onSurface,
    );
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      leading: Icon(Icons.help_outline, color: Colors.orange.shade700, size: 20),
      title: const Text(
        'How to create a Gmail App Password',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: SelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Prerequisites', style: headingStyle),
                const SizedBox(height: 4),
                _buildInstructionItem(
                  '2-Step Verification must be enabled on your Google Account.',
                ),
                _buildInstructionItem(
                  'App Passwords do not work with accounts that use '
                  'Advanced Protection.',
                ),
                const Divider(height: 24),
                Text('Steps to create an App Password', style: headingStyle),
                const SizedBox(height: 8),
                _buildNumberedStepWithLink(
                  scheme,
                  1,
                  'Go to your Google Account at ',
                  'myaccount.google.com',
                  'https://myaccount.google.com',
                ),
                _buildNumberedStep(scheme, 2,
                  'Select "Security & Sign-in" from the left navigation panel',
                ),
                _buildNumberedStep(scheme, 3,
                  'Under "How you sign in to Google", verify that '
                  '"2-Step Verification" is ON',
                ),
                _buildNumberedStepWithLink(
                  scheme,
                  4,
                  'Go to ',
                  'myaccount.google.com/apppasswords',
                  'https://myaccount.google.com/apppasswords',
                  suffix: ' (or search "App passwords" in the Security page)',
                ),
                _buildNumberedStep(scheme, 5,
                  'In the "App name" field, type a name '
                  '(e.g., "MyEmailSpamFilter")',
                ),
                _buildNumberedStep(scheme, 6,
                  'Click "Create"',
                ),
                _buildNumberedStep(scheme, 7,
                  'Google will display a 16-character app password. '
                  'Copy this password.',
                ),
                _buildNumberedStep(scheme, 8,
                  'Paste the 16-character password into the '
                  '"App Password" field above. Spaces are optional.',
                ),
                const Divider(height: 24),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber,
                        color: scheme.onErrorContainer, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Important: The app password is shown only once. '
                          'If you lose it, you must revoke and create a new one.',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Build a numbered step with a tappable link embedded in the text
  Widget _buildNumberedStepWithLink(
    ColorScheme scheme,
    int number,
    String prefix,
    String linkText,
    String url, {
    String suffix = '',
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            // F374: the circle uses the theme's primary pair. The former
            // white-on-orange.shade700 measured 2.70:1, below WCAG AA.
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                color: scheme.onPrimary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(fontSize: 12),
                  children: [
                    TextSpan(text: prefix),
                    WidgetSpan(
                      child: Builder(builder: (context) => GestureDetector(
                        // Copilot (PR #590): await launchUrl and catch, as the
                        // Help screen does, so a link with no handler shows a
                        // message instead of an unhandled async error.
                        onTap: () async {
                          final messenger = ScaffoldMessenger.maybeOf(context);
                          var launched = false;
                          try {
                            launched = await launchUrl(Uri.parse(url),
                                mode: LaunchMode.externalApplication);
                          } catch (_) {
                            launched = false;
                          }
                          if (!launched) {
                            messenger?.showSnackBar(SnackBar(
                                content: Text('Could not open $linkText.')));
                          }
                        },
                        child: Text(
                          linkText,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      )),
                    ),
                    if (suffix.isNotEmpty) TextSpan(text: suffix),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('  • ', style: TextStyle(fontSize: 13)),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberedStep(ColorScheme scheme, int number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            // F374: the circle uses the theme's primary pair. The former
            // white-on-orange.shade700 measured 2.70:1, below WCAG AA.
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                color: scheme.onPrimary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(text, style: const TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }
}
