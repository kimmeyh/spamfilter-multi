# iOS Setup (F67a, Sprint 81 Task 1)

Three console jobs that only Harold can do. Each one unblocks Task 2 (F304, the signed iOS build on a GitHub
`macos-26` runner) and the first TestFlight install on Harold's iPhone (iOS 27.1).

Do them in this order. Part A has the longest wait (Apple reviews the enrollment), so start it first.

**Claim status.** Each external claim below is marked:
- **VERIFIED**: read on the vendor's own page, with the read date.
- **UNVERIFIED**: from general knowledge, not read on the vendor page in this sprint. The screen you see wins.
  When a screen differs from this guide, note the difference in "Results" at the end, as `GOOGLE_PLAY_ACCOUNT_SETUP.md`
  did ("Signup walkthrough deviations").

**Never commit** the `.p8` key file, the key contents, a certificate, a provisioning profile, or a client secret. The
client IDs are not secrets in the strict sense (they ship inside the app), but this repo keeps every client ID out of
the tree and injects it at build time, the same as Windows and Android.

## Part A -- Apple Developer Program, Individual (Harold Q1 = 1, 2026-10-23)

Decision: enroll as an **Individual**, the same account type as Microsoft and Google Play (`LEGAL_ENTITY.md`,
"Account type: CLOSED").

Facts:
- **VERIFIED** (developer.apple.com/help/account/membership/D-U-N-S/, read 2026-10-23): *"If you're enrolling as an
  individual, you don't need a D-U-N-S Number."*
- **VERIFIED** (developer.apple.com/programs/enroll/ and /help/account/membership/program-enrollment/, read
  2026-10-28): the fee is 99 USD per membership year. The Apple Account needs two-factor authentication on, and its
  first and last name must be your legal name (an alias or nickname delays approval). *"Your name will be displayed
  as the seller name of your apps on the App Store."* P.O. boxes are not accepted. On the web, an Individual must pay
  with their own credit card, or Apple asks for a government photo ID.
- **VERIFIED** (developer.apple.com/help/account/membership/enrolling-in-the-app/, read 2026-10-28): the Apple
  Developer app path needs an iPhone with Face ID, Touch ID or a passcode, iCloud signed in, and the same device for
  the whole enrollment. It asks for a photo of a passport or driver's license, then Individual, then the License
  Agreement, then an auto-renewing subscription paid from the Apple Account (gift-card balance not accepted).
- **VERIFIED** (program-enrollment page): no membership confirmation within 24 hours of purchase means contact
  Apple Developer Support with your Enrollment ID.
- **UNVERIFIED**: how long Apple's review takes; the pages give no time.

Steps:
1. Choose the Apple Account. Recommended: the same dedicated address as Play (`myemailspamfilter.dev@gmail.com`),
   so the store accounts stay together and off your personal address. Turn on two-factor authentication.
2. On an iPhone, you can enroll through the **Apple Developer** app (UNVERIFIED that this path is still offered for
   Individuals). On the PC, go to `https://developer.apple.com/programs/enroll/` and select **Start your
   enrollment**.
3. Select **Individual / Sole Proprietor** as the entity type (UNVERIFIED label text).
4. Enter your legal name and address as on your ID. Pay the fee.
5. Wait for the approval email. Record the enrollment date and the approval date in "Results".
6. After approval, open `https://developer.apple.com/account` and select **Membership details**. Record the
   **Team ID** (10 characters). Task 2 needs it. The Team ID is an identifier, not a secret.
7. Trader status (F365, Sprint 87). Apple's help page "Manage EU Digital Services Act compliance information"
   (read 2026-11-30) says: "Even if you don't distribute apps in the EU, you'll still need to declare a trader
   status." In App Store Connect, go to **Business**, then **Agreements**, then **Compliance**, and declare the
   status Harold decided (Play is NON-TRADER, register q11 = 1). Record the status and date in "Results" and in
   `docs/STORE_VERSION_STATUS.md` "Trader status and distribution". Before any later change of countries, price,
   in-app products or ads, follow `docs/GOOGLE_PLAY_RELEASE_PROCESS.md` "Changing countries, price, purchases or
   ads".

## Part B -- iOS OAuth client in Google Cloud Console

The Gmail sign-in on iPhone needs its own OAuth client of type **iOS** (ADR-0050: `gmailOAuthClient` = `ios`; Google
requires an iOS client type for iOS, and the loopback redirect Windows uses is not available for iOS clients). Use the
same Google Cloud project as the Android and Windows clients, so the consent screen and its Test users are shared.

Steps:
1. Open `https://console.cloud.google.com/` and select the project that holds the Android client.
2. Go to **APIs & Services > Credentials** (or **Google Auth Platform > Clients**, which newer consoles show
   instead; UNVERIFIED which one your console shows).
3. Select **Create credentials > OAuth client ID** (or **Create client**).
4. Application type: **iOS**.
5. Name: `MyEmailSpamFilter iOS`.
6. Bundle ID: `com.myemailspamfilter` (exactly this; it is set in `mobile-app/ios/Runner.xcodeproj/project.pbxproj`
   and mirrors the Android applicationId, ADR-0026).
7. Leave App Store ID empty (the app has no App Store ID yet). Enter the **Team ID** from Part A step 6 if the form
   asks for it.
8. Select **Create**. The console shows the **Client ID** (ends in `.apps.googleusercontent.com`) and the **iOS URL
   scheme** (the reversed client ID, starts with `com.googleusercontent.apps.`). Keep both for Part D.
9. Record in "Results": the client was created, the date, and the verification status the console shows for the
   restricted Gmail scope. Do NOT paste the client ID into this file.

Notes:
- The consent screen stays in **Testing** (ADR-0029 Phase 1; Sprint 81 Q1 = 1). Every tester's Gmail sign-in expires
  after 7 days. This applies on iPhone exactly as on Android and Windows.
- App Review cannot add itself as a Gmail test user. The App Store reviewer signs in with an IMAP demo account
  instead (F67d, Sprint 83).

## Part C -- App Store Connect API key (for the GitHub runner)

The runner signs and uploads with an App Store Connect API key, so no one has to sign in to Xcode on a Mac.

Steps (after Part A is approved):
1. Open `https://appstoreconnect.apple.com/` and sign in with the Part A Apple Account.
2. Go to **Users and Access > Integrations > App Store Connect API** (UNVERIFIED menu path; older consoles show a
   **Keys** tab under Users and Access).
3. If asked, select **Request Access** and accept the terms (UNVERIFIED that an Individual account must do this).
4. Under **Team Keys**, select **Generate API Key** (or the **+** button).
5. Name: `GitHub iOS build`. Access: **App Manager** (UNVERIFIED that App Manager is enough for automatic signing
   with `-allowProvisioningUpdates`; if the first Task 2 run fails on a permission error, the fix is **Admin**).
6. Record the **Key ID** and the **Issuer ID** shown on that page.
7. Select **Download API Key**. The file is `AuthKey_<KeyID>.p8`. **Apple lets you download it only once**
   (UNVERIFIED wording; widely documented). Save it outside the repo, for example in your tax-and-entity records
   folder, never under `D:\Data\Harold\github\`.

## Part D -- GitHub repository secrets (Task 2 reads these names)

Enter these on GitHub: **kimmeyh/spamfilter-multi > Settings > Secrets and variables > Actions > New repository
secret**. Claude never sees the values.

- `APPLE_TEAM_ID`: the Team ID from Part A step 6.
- `ASC_KEY_ID`: the Key ID from Part C step 6.
- `ASC_ISSUER_ID`: the Issuer ID from Part C step 6.
- `ASC_KEY_P8`: the full text of the `.p8` file, including the `-----BEGIN PRIVATE KEY-----` and
  `-----END PRIVATE KEY-----` lines.
- `IOS_GMAIL_CLIENT_ID`: the Client ID from Part B step 8.
- `IOS_GMAIL_REVERSED_CLIENT_ID`: the iOS URL scheme from Part B step 8.

The `.p8` text is easiest to set from PowerShell with the GitHub CLI (one line, run in the folder that holds the
file; replace the file name):

```
Get-Content .\AuthKey_ABC123.p8 -Raw | gh secret set ASC_KEY_P8
```

**F127 note.** The CI secrets for `ci.yml` stay deliberately unset (F127, 2026-07-24). These six secrets are read only
by `.github/workflows/ios.yml`, because a TestFlight build is a shipped artifact that needs a real client ID and
signing. `ci.yml` does not read them.

## Results (filled in as each part completes)

- Part A: enrollment submitted: 2026-10-27 (web, Enrollment ID `R6QG2A9SHS`); approved: 2026-11-24 (read
  2026-12-01 from App Store Connect > Business: the Free Apps Agreement is Active, effective Nov 24, 2026 - Nov 23,
  2027; the Membership details page shows renewal date November 24, 2027); program: Apple Developer Program,
  enrolled as **Individual**; seller name shown: the account holder's legal name (Individual enrollment; not repeated
  here); **Team ID `8Z9UL4G525`** (Membership details, read 2026-12-01); Team ID recorded in GitHub: no (Part D
  pending).
  - Open on the Business page 2026-12-01: (1) red banner: the EU Digital Services Act trader status is not yet
    declared ("Complete Compliance Requirements", Task 1 / Part A Apple trader step); (2) yellow banner: "The Apple
    Developer Program License Agreement has been updated and needs to be reviewed. In order to update your existing
    apps and submit new apps, the Account Holder must review and accept the updated agreement"; the Free Apps
    Agreement row reads "Active (New Agreement Available)".
  - 2026-12-01: the App Store Connect Terms of Service (V100, last updated 04 June 2018; Apple's generic text, no
    account data) saved OUTSIDE the repo: `D:\Data\Harold\spamfilter-multi\App Store Connect Terms of Service 20261201.pdf`.
- Part B: iOS client created: 2026-12-01 22:59 (GMT-5), Google Auth Platform > Clients, type "Client ID for iOS",
  name `MyEmailSpamFilter iOS`, bundle ID `com.myemailspamfilter`, App Store ID empty, Team ID `8Z9UL4G525`
  (Harold's screenshot). The Client ID and iOS URL scheme go to GitHub secrets in Part D and are not repeated here.
  Restricted-scope status shown (Google Auth Platform > Verification Center, Harold's screenshot 2026-12-01):
  "Verification is not required since your app is configured with a Testing publishing status." Audience page,
  same date: publishing status **Testing**, user type **External**, OAuth user cap "5 users (4 test, 1 other) / 100
  user cap", 4 test users listed (addresses not written here). Consequence for the iPhone: Gmail sign-in works only
  for an account on that Test users list, the same as Windows and Android (one consent screen, ADR-0029).
- Part C: API key created: 2026-12-02 (Harold's report); name `GitHub iOS build`; role: **App Manager**. The `.p8`
  file is kept outside the repo; Key ID and Issuer ID go to GitHub secrets in Part D only.
- Part D: six secrets set: 2026-12-02 00:31-00:35 local (`gh secret list` read 00:36, names and dates only):
  `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`, `IOS_GMAIL_CLIENT_ID`,
  `IOS_GMAIL_REVERSED_CLIENT_ID`.
- Signing prerequisites found by the first TestFlight run (run 46818543105, 2026-12-02, archive step):
  - Automatic signing archives with a development profile, and Apple issues one only to a team with a registered
    device. Log: "Your team has no devices from which to generate a provisioning profile." Apple: "You need a
    registered device to create a development or ad hoc provisioning profile"
    (https://developer.apple.com/help/account/devices/register-a-single-device).
  - One device registered 2026-12-09 (an iPad, type iPad; the UDID is not written here; Devices list screenshot).
    Attempt 2 (00:03) failed with the same "no devices" error because the registration had not been submitted yet;
    attempt 3 started 00:24 after it was. Any registered iOS
    device works: the archive is never installed on it. The Apple Devices app for Windows shows the UDID on the
    device page (Harold's screenshot, 2026-12-08).
  - App ID `com.myemailspamfilter` registered (Identifiers list, name MyEmailSpamFilter) and the App Store Connect
    app record created: name MyEmailSpamFilter, iOS 1.0 "Prepare for Submission" (Harold's screenshots,
    2026-12-08). TestFlight builds upload into this record.
  - Attempt 3 (2026-12-09 00:24): the signed archive PASSED; `-exportArchive` failed in 12 s with
    "error: exportArchive Cloud signing permission error". The App Manager team key (Part C step 5) cannot use a
    cloud-managed distribution certificate. A team key's access cannot be changed after it is generated, so the fix
    is a new **Admin** team key and new `ASC_KEY_ID` and `ASC_KEY_P8` secrets (the Issuer ID is the same). Part C
    step 5 should read **Admin** for this workflow.
  - Attempt 4 (2026-12-09 08:24, new Admin team key, both secrets reset 08:18 and 08:24): PASSED. Run 46818543105
    attempt 4: `** ARCHIVE SUCCEEDED **`, then "Upload succeeded." and `** EXPORT SUCCEEDED **` at 08:41 EST.
    **First TestFlight build: 0.26.1 (25)**, `my_email_spam_filter.ipa`, now processing in App Store Connect.
    App Store Connect warning: "This app was built with the iOS 26.5 SDK. Starting April 2027, iOS and iPadOS apps
    must be built with the iOS 27 SDK or later, included in Xcode 27 or later". The runner image must move to Xcode
    27 before April 2027.
  - Build 25 after the upload (App Store Connect email 08:41): REJECTED for TestFlight, ITMS-90683, missing
    `NSPhotoLibraryUsageDescription` and `NSCameraUsageDescription` (code in `file_picker` 8.3.7, compiled in
    through Swift Package Manager). Register q22 = 1 (Harold, 2026-12-10): both keys added to `Info.plist` with
    "does not use ... required because a file-picker component contains ... code" strings, both added to the
    allowed set in `test/policy/platform_permissions_test.dart`, build raised to 0.26.1 (26) and re-uploaded.
  - Build 26 (run 48618976494, commit c62d6eac, 2026-12-10): `** ARCHIVE SUCCEEDED **`, "Upload succeeded." and
    `** EXPORT SUCCEEDED **` at 19:10 UTC (14:10 EST). In the same run the "iOS Simulator screens" job failed:
    `Unable to find a device matching the provided destination specifier` for the Simulator it had created (only
    "My Mac" listed). The app compiled; the push run of the same commit (48618764208) passed that job. The failed
    job was re-run alone at 14:31. The re-run was cancelled at its 100-minute limit (21:12 UTC): its Xcode build
    took 895.6 s (95 s in the push run), then the capture step wrote no output for 70 minutes. Cause unknown; the
    runner's Simulator logs or a third run would settle it. Not re-run again: the job only captures screenshots, and
    the push run 48618764208 of the same commit passed it (capture step 31 minutes).
  - Build 26 accepted (Harold's App Store Connect screenshots, 2026-12-11 16:23): TestFlight > iOS Builds > 0.26.1
    (26) > Build Metadata reads Binary State "Validated", Bundle Version String 26, App Uses Non-Exempt Encryption
    "No" (export compliance answered by Harold). Test Information: Group (1) "InternalTesting1", Internal, 1 tester.
    Next: TestFlight app install on the iPhone, then MV-4.
- Deviations from this guide:
  - 2026-10-26, Part A step 1: the request to open a new Apple Account failed. Harold: *"could be due to PHP issue
    or other"*; cause unknown. Retry planned 2026-10-27.
  - 2026-10-26/27: about six web attempts over 2 days with `myemailspamfilter.dev@gmail.com` all ended in Apple's
    generic refusal "Your account cannot be created at this time" (Apple support article 120636 lists another
    device, another network, or later; no form error).
  - 2026-10-27, Part A step 1 decision (Harold): use his EXISTING Apple ID -- the same account as the iCloud test
    email account -- instead of a new dedicated one. No new Apple Account is needed. The address is not written
    here (this file is public); it is the iCloud test account. Two-factor authentication on that account is still
    to be confirmed at enrollment.
  - 2026-10-27: the Apple Developer Program License Agreement was saved as a PDF, kept OUTSIDE the repo (the repo is
    public and the text is Apple's): `D:\Data\Harold\spamfilter-multi\Apple_Developer_Program_License_Agreement_LC644S5URF 20261027.pdf`.
    SETTLED 2026-12-01: `LC644S5URF` in the file name is NOT the Apple Team ID (the Membership details page shows
    Team ID `8Z9UL4G525`); it is a reference in Apple's agreement download, not used by the build.
  - 2026-10-28: in the Apple Developer app (iPad), sign-in with the iCloud address showed the account's AOL address
    (inference: the same Apple Account, two addresses), and **Enroll Now** was greyed out. Cause: the web enrollment
    from 2026-10-27 already exists, Enrollment ID `R6QG2A9SHS` (a support reference, not a secret). Continue on the
    web, not in the app. `LC644S5URF` is therefore not the Enrollment ID.
