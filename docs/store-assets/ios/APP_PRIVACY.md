# App Store Connect: App Privacy answers (F67d, Sprint 88, Issue #607)

Harold enters these in App Store Connect > App Privacy. Claude never enters them. The reasoning is ADR-0030
decision 6. Decision: register q44 = a (Harold, 2026-12-26): declare what the GoogleSignIn SDK's privacy manifest
lists, and remove `msal_auth` from the app (done in Sprint 88, so MSAL's eight types are no longer in the build).

## Answers

1. "Do you or your third-party partners collect data from this app?" -> **Yes, we collect data from this app.**
2. Data types to select, from GoogleSignIn's `PrivacyInfo.xcprivacy` in the TestFlight archive of build 27.0.1
   (run 52635760022, 2026-12-29, the first archive without `msal_auth`). For each type: **Linked to the user: Yes.
   Used for tracking: No.**
   - Contact Info > **Name**: App Functionality
   - Contact Info > **Email Address**: App Functionality
   - Contact Info > **Phone Number**: App Functionality
   - Location > **Coarse Location**: App Functionality
   - Identifiers > **User ID**: App Functionality, Analytics
   - Identifiers > **Device ID**: Analytics
   - Usage Data > **Other Usage Data**: Analytics
   - Other Data > **Other Data Types**: App Functionality, Analytics
3. Privacy Policy URL -> **https://myemailspamfilter.com/legal/PRIVACY_POLICY.html**
4. Tracking -> none. `PrivacyInfo.xcprivacy` has `NSPrivacyTracking` false and no tracking domains; no SDK in the
   archive sets tracking.

Checked 2026-12-29 on the 27.0.1 archive: 24 privacy manifests; GoogleSignIn is the only one that lists collected
data types; no manifest sets tracking or tracking domains; no MSAL file is in the app. Two purposes were corrected
from the earlier list, which had App Functionality on Device ID and Other Usage Data: this archive lists Analytics
only for both. Check again on the archive that is submitted for App Review (upload 2); if GoogleSignIn's list has
changed, this file is updated first.

## Why these answers

Apple's App Privacy page (https://developer.apple.com/app-store/app-privacy-details/, read 2026-12-16) says the
developer answers for "you and/or your third-party partners". Xcode's privacy report for the archive adds together
every SDK's privacy manifest, so it shows GoogleSignIn's types. Declaring them makes the answer match the report
Apple sees. Google publishes no guidance on what an app must declare for this SDK (searched 2026-12-16).

What the developer itself receives is unchanged: nothing. The developer has no server. The app's network calls go
only to the user's own mail provider (IMAP host or Gmail API) and to Google's sign-in endpoints (`https://` hosts in
`lib/`, grep 2026-12-16: googleapis.com, accounts.google.com, oauth2.googleapis.com, pki.goog). No analytics, crash
reporting or advertising SDK is in `pubspec.yaml`. The privacy policy says this and names Google's sign-in SDK.

Risk: Apple lists "Emails or Text Messages" as a data type. If App Review says that reading the user's mailbox
counts as collection, add "Emails or Text Messages", purpose App Functionality, not used for tracking.

## Privacy manifest (Task 5 R-1)

`mobile-app/ios/Runner/PrivacyInfo.xcprivacy` (F345): tracking false, no collected data,
`NSPrivacyAccessedAPICategoryFileTimestamp` reason `C617.1`. The archive privacy report check is recorded in the
Sprint 88 plan, Task 5 evidence.
