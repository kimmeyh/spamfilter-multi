# App Store Listing Copy, iPhone and iPad (F67d, Sprint 88, Issue #607)

This is the listing-copy master for the App Store. Harold enters it in App Store Connect; Claude never enters or
submits anything there. Every claim is traced to the screen a user reaches (the Sprint 66 IMP-3 rule recorded at the
top of `docs/store-assets/android/LISTING_COPY.md`), and the copy blocks are blockquoted so the exact submitted text
is unambiguous. `mobile-app/test/policy/ios_listing_assets_test.dart` measures every limited field.

Field limits are Apple's, read 2026-12-16 from https://developer.apple.com/help/app-store-connect/reference/app-information/
and https://developer.apple.com/help/app-store-connect/reference/platform-version-information/:
name 2-30 characters; subtitle 30 characters; promotional text 170 characters; description 4000 characters, "HTML
format isn't supported"; keywords "up to 100 bytes", each keyword more than two characters; App Review notes "up to
4000 bytes".

## App name (30 character limit)

> MyEmailSpamFilter

Same name as the Microsoft Store and Google Play listings (`docs/store-assets/android/LISTING_COPY.md` "App name").

## Subtitle (30 character limit)

> Spam rules that stay on device

## Promotional text (170 character limit)

> Filter spam with rules you control. Everything runs on your iPhone or iPad: no servers, no tracking, no data
> collection. Try Demo Mode before you connect an account.

## Description (4000 character limit)

> MyEmailSpamFilter scans your email and identifies spam using rules that run entirely on your device. Nothing is
> sent to any server: there is no backend, no analytics, and no advertising of any kind.
>
> Connect Your Account
> Connect Gmail, AOL, Yahoo, iCloud or any other IMAP mail account with an app password from your provider. Manage
> your accounts in one place and scan them for spam. Gmail can also sign in through Google; that option is open to
> invited testers while Google's review of the app is in progress.
>
> Customizable Rules
> The built-in default rules work for most spam out of the box. Build your own rules to match sender addresses,
> domains, or a phrase anywhere in the message body: type the phrase in plain language and the app builds the
> matching pattern for you. Advanced users can write full regular expression patterns for precise control. Import
> and export your rule set in a portable YAML format to back it up or move it to another device.
>
> Safe Sender List
> Add trusted senders to your safe sender list so their messages always reach your inbox, bypassing every block
> rule. Choose exact address, exact domain, or entire domain to match how broadly you trust each sender.
>
> Background Scanning
> Turn on background scanning and the app checks your accounts when iOS allows, then tells you what it found. Open
> the app any time to scan on demand and to review scan history.
>
> Manual and Demo Scanning
> Run a scan whenever you want an immediate check. Try Demo Mode first: it loads a sample inbox with dozens of
> realistic messages so you can explore every feature, including deleting matched spam, before you connect a real
> account.
>
> Review No-Rule Items
> Emails that do not match any rule are collected in one place so you can decide, one at a time: block the sender,
> mark them safe, or skip for now. Every decision re-applies to the rest of the list at once.
>
> Read-Only by Default
> Every scan can run in read-only mode first, showing you what would be deleted or moved without changing anything.
> Switch to active mode only when you are satisfied with your rules.
>
> Privacy First
> The app does not collect analytics, telemetry, crash reports, or usage data of any kind. Email credentials are
> stored in the iOS keychain. Message content is read only to evaluate your rules; most evaluation uses message
> headers alone, and a message body is fetched only when a rule you created needs it. A short excerpt (up to 100
> characters) is kept only for messages awaiting your review, and full message bodies are never stored. Remove an
> account at any time to delete its stored data.
>
> No Subscription
> MyEmailSpamFilter is free, with no account, subscription, or in-app purchase required.

Every paragraph is traced:
- "Connect Your Account": `platform_selection_screen.dart:39` shows every provider with `phase <= 2` except demo;
  in `platform_registry.dart` `getSupportedPlatforms()` AOL, Gmail, Yahoo, iCloud and Custom IMAP are all
  `phase: 1` (read 2026-12-16), so all five are selectable on every platform. Gmail offers two methods on
  every platform (`account_setup_screen.dart:854-880`, no platform check): "App Password (IMAP) (Recommended)",
  open to any user, and "Google Sign-In", worded as "invited testers" because the Google consent screen is in
  Testing mode, limited to 100 listed users (ADR-0029, "Without verification: App limited to 100 users"). The
  first version of this paragraph (2026-12-16) said only invited testers could use Gmail; corrected 2026-12-17
  (F386). The Play and Windows copy use the same wording.
- "Customizable Rules": F186 Body Phrase rule type (Sprint 64), shared code.
- "Background Scanning": F67c (Sprint 88 Task 2), `BGTaskScheduler` through workmanager; "when iOS allows" because
  iOS decides when a background task runs (ADR-0050 Exception 1). No interval is promised. Task 2's 7-day iPad
  table is the evidence; if it shows runs are rare, this paragraph is reworded before submission.
- "tells you what it found": F383 (Sprint 88 Task 3) scan notifications on iOS.
- "Demo Mode ... deleting matched spam": GP-18 reviewer path (`docs/GOOGLE_PLAY_ACCOUNT_SETUP.md` "App access").
- "Review No-Rule Items", "Read-Only by Default": shared screens, the same as the Play listing traces.
- "Privacy First": `docs/legal/PRIVACY_POLICY.md` (iOS keychain wording added Sprint 88). Uninstall is not claimed
  to remove everything (register q43).
- "No Subscription": no billing code in `lib/`.

## Keywords (100 byte limit)

> spam,filter,email,mail,junk,blocker,rules,inbox,cleaner,privacy,imap,aol,yahoo,icloud

Commas with no spaces, as App Store Connect expects; the app name and category are not repeated (Apple indexes them
already). All keywords are ASCII, so bytes equal characters.

## Support URL

> https://myemailspamfilter.com/

Apple: "This URL must lead to actual contact information". The site's footer and the privacy policy give the
contact address (`docs/legal/PRIVACY_POLICY.md` "Contact").

## Privacy policy URL

> https://myemailspamfilter.com/legal/PRIVACY_POLICY.html

The same URL as Play and the in-app link (Settings > Privacy & Logging > Privacy policy).

## Category

Primary: **Productivity**. Secondary: **Utilities**. The same as the other two stores.

## Age rating answers

Harold answers Apple's age-rating questionnaire in App Store Connect. The app has no user-generated content shared
with others, no web browsing inside the app (links open the system browser), no social features, no ads, no
gambling, no medical content, and no purchases. Answer **None / No** to every content question. The exact question
list was not read in this task (unverified); answer from the form itself.

## App Review notes (4000 byte limit)

> MyEmailSpamFilter filters spam in the user's own mailbox. It has no server and no account of its own: the user
> signs in to their mail provider directly.
>
> Fastest path, no sign-in needed: on the first screen tap "Try Demo Mode instead". It loads a sample inbox of 59
> messages. Tap "Start Demo Scan (Testing)"; the demo rules match 26 of them for deletion. Open the results, then
> Settings > Scan Mode to switch to active mode and see matched spam deleted from the sample inbox.
>
> Real mailbox: choose "AOL Mail" and sign in with the demo account in the Sign-In Information fields. AOL uses an
> app password, which is what the password field holds.
>
> Gmail: any Gmail user can connect with a Google app password. Sign-in through Google uses a consent screen in
> Testing mode while Google's review is in progress, so only invited test users can use that option. Please use
> Demo Mode or the AOL account.
>
> Background scanning: Settings > Background > turn on, then allow notifications. iOS decides when background
> tasks run, so a result may take hours to appear.
>
> Sign in with Apple is not offered: the app is a client for the user's own mail accounts and the user signs in to
> that mail account directly (App Review Guideline 4.8, last exception).

Traced:
- Guideline 2.1(a) (https://developer.apple.com/app-store/review/guidelines/, last updated October 16, 2026): "include
  demo account info ... if your app includes a login. If you are unable to provide a demo account due to legal or
  security obligations, you may include a built-in demo mode in lieu of a demo account with prior approval by
  Apple." So the AOL demo account is the primary path; Demo Mode is offered as the quicker look, not as a
  replacement. Apple's field text: "The demo account is used during the App Review process and must not expire."
  An AOL app password does not expire unless revoked.
- Guideline 4.8 exception, quoted: "Your app is a client for a specific third-party service and users are required
  to sign in to their mail, social media, or other third-party account directly to access their content."
- Demo counts (59 messages, 26 matched): the GP-18 traced path in `docs/GOOGLE_PLAY_ACCOUNT_SETUP.md`. Re-check on
  the iPad before submission (Task 5 AC-4); the Demo Mode path and the Scan Mode location are rehearsed in Phase
  5.1.9.
- The AOL demo account credentials are NEVER written in this repository. Harold enters them in App Store Connect
  "Sign-In Information" only.

## Screenshots

Captured by Task 6 (F386). Apple (https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications/,
read 2026-12-16): 1 to 10 screenshots per size, `.png` or `.jpeg`, no alpha channel.
- iPhone, required: "At least one screenshot for iPhone with Dynamic Island (medium display)": 1179 x 2556 or
  1206 x 2622 portrait. Apple also lists the 6.5-inch Face ID size (1284 x 2778 or 1242 x 2688) as "Required if
  app runs on iPhone and screenshots for iPhone with Dynamic Island (large display) aren't provided"; supplying the
  large Dynamic Island size (1260 x 2736, 1290 x 2796 or 1320 x 2868) avoids that. Files: `iphone_01_choose_provider.png`
  to `iphone_05_background_scan.png`.
- iPad: "Required if app runs on iPad": 13-inch, 2064 x 2752 or 2048 x 2732 portrait. Files:
  `ipad_01_choose_provider.png` to `ipad_05_background_scan.png`.

The five subjects match the Play set: choose provider, scan results, review no-rule items, manage rules, background
scan settings.

---

## Cross-store claim comparison

| Claim | Microsoft Store | Google Play | App Store (this document) | Agreement |
|---|---|---|---|---|
| App name | MyEmailSpamFilter | MyEmailSpamFilter | MyEmailSpamFilter | Same. |
| Publisher | Kimmey Consulting LLC | Kimmey Consulting LLC | Kimmey Consulting LLC (Apple developer account) | Same. |
| Category | Productivity / Utilities & Tools | Productivity | Productivity, then Utilities | Same substance. |
| Privacy policy | stale `/privacy` URL (Play copy's follow-up) | `/legal/PRIVACY_POLICY.html` | `/legal/PRIVACY_POLICY.html` | Same as Play; the Windows follow-up stands. |
| Providers | Gmail, AOL, Yahoo, iCloud, IMAP by app password; Google Sign-In for invited testers | the same | the same | Same on all three. The Windows and Play copy named only AOL and Gmail until F386 (Sprint 88 Task 6, 2026-12-17) brought them in line with the provider screen. |
| Local processing | "All processing happens locally" | "rules that run entirely on your device" | "rules that run entirely on your device" | Same. |
| Background scanning | every 5 minutes to daily | "Set the frequency that fits" | "when iOS allows" | Same capability; iOS decides when a task runs (ADR-0050 Exception 1), so no frequency is promised. |
| Demo mode | 50+ sample emails | dozens of messages, deleting matched spam | dozens of messages, deleting matched spam | Same as Play. |
| Privacy / storage | "never stored" (stale) | 100-character excerpt | 100-character excerpt, iOS keychain | Same as Play. |
| Uninstall removes everything | not stated | "uninstall the app to remove everything" | not claimed | Deliberate difference: iOS can keep keychain items after deletion (register q43). |
| Price | Free | Free | Free | Same. |
| Import / export | YAML | YAML | YAML | Same. |
