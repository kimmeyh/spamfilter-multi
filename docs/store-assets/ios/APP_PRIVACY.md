# App Store Connect: App Privacy answers (F67d, Sprint 88, Issue #607)

Harold enters these in App Store Connect > App Privacy. Claude never enters them. The reasoning is ADR-0030
decision 6.

**[PENDING register q44]**: the archive's GoogleSignIn and MSAL privacy manifests declare collected data types (see
q44 for the full list). Until q44 is answered, the answers below are option c, and they may change to declaring the
GoogleSignIn types. Do not enter them before q44 is answered.

## Answers

1. "Do you or your third-party partners collect data from this app?" -> **No, we do not collect data from this
   app.** The product page then shows "Data Not Collected".
2. Privacy Policy URL -> **https://myemailspamfilter.com/legal/PRIVACY_POLICY.html**
3. Tracking -> none. `PrivacyInfo.xcprivacy` has `NSPrivacyTracking` false and no tracking domains.

## Why "Data Not Collected" (our reading of Apple's text, not an Apple ruling)

Apple's definitions (https://developer.apple.com/app-store/app-privacy-details/, read 2026-12-16):
- *"'Collect' refers to transmitting data off the device in a way that allows you and/or your third-party partners
  to access it for a period longer than what is necessary to service the transmitted request in real time."*
- *"Data that is processed only on device is not 'collected' and does not need to be disclosed in your answers."*

Facts that the answer rests on, each checked in the code:
- The developer has no server. The app's network calls go only to the user's own mail provider (IMAP host or Gmail
  API) and to Google's OAuth endpoints for Gmail sign-in (`https://` hosts in `lib/`, grep 2026-12-16:
  googleapis.com, accounts.google.com, oauth2.googleapis.com, pki.goog; Microsoft endpoints exist only in the
  unimplemented Outlook adapter).
- No analytics, crash reporting or advertising SDK is in `pubspec.yaml`.
- Mail data that reaches the provider is the user's own request to their own provider. The developer and no
  partner can read it.

Risk: Apple lists "Emails or Text Messages" as a data type. If App Review says that reading the user's mailbox
counts as collection, the answer changes to "Emails or Text Messages", purpose "App Functionality", not linked to
identity for tracking. The policy text already describes the on-device handling either way.

## Privacy manifest (Task 5 R-1)

`mobile-app/ios/Runner/PrivacyInfo.xcprivacy` (F345): tracking false, no collected data,
`NSPrivacyAccessedAPICategoryFileTimestamp` reason `C617.1`. The archive privacy report check is recorded in the
Sprint 88 plan, Task 5 evidence.
