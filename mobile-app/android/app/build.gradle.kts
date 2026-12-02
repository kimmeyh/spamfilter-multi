plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Add the Google services Gradle plugin for Firebase configuration
    id("com.google.gms.google-services")
}

android {
    namespace = "com.myemailspamfilter"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // Sprint 77 R76-1 (Issue #464): AGP 8 no longer generates BuildConfig by
    // default. MailNotificationListener passes BuildConfig.DEBUG to the policy
    // so the debug-only test package is never accepted in a release build.
    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Enable core library desugaring for Java 8+ features (required by flutter_local_notifications)
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.myemailspamfilter"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // F108 (Sprint 44): flutter_secure_storage 10 requires Android API 23+.
        // F157 (Sprint 60): adopted the Flutter gradle migrator's tracking form
        // (it kept rewriting a literal pin on every `flutter build apk`), but
        // wrapped in maxOf so the F108 floor stays EXPLICIT in code rather than
        // depending on Flutter's default never dropping below 23. Current
        // toolchain resolves flutter.minSdkVersion = 24, so 24 is the effective
        // floor today; it rises automatically with Flutter.
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // SEC-9 (Sprint 64): flutter_appauth redirect scheme (reversed Android
        // OAuth client ID), sourced from a gradle property instead of a
        // hardcoded literal. build-with-secrets.py supplies
        // -PandroidGmailClientId=<id> per -Env, reading the SAME
        // ANDROID_GMAIL_CLIENT_ID key from secrets.*.json that the Dart side
        // reads via --dart-define (single source of truth, both sides in
        // lockstep). Loud-fail policy (F119 lesson, adapted for CI): a
        // RELEASE build with no value fails the build outright -- a signed
        // release with an empty/placeholder redirect scheme cannot sign in
        // and must never ship silently. A DEBUG build (including the CI
        // Android-build-verification job, which passes no client-id property
        // per the F127 decision) logs a loud warning and falls back to an
        // OBVIOUSLY-FAKE placeholder so the compile still succeeds -- CI
        // never runs the app, so the fallback only needs to be build-shaped,
        // never a real (even if non-secret) credential. This keeps the real
        // id fragment out of gradle entirely (test/policy/
        // android_client_id_test.dart pins the source file, not just the
        // resolved manifest scheme).
        val androidGmailClientId = (project.findProperty("androidGmailClientId") as String?)
            ?.takeIf { it.isNotBlank() }
        val fallbackClientId = "000000000000-debugbuildplaceholderfallback"
        val resolvedClientId = if (androidGmailClientId != null) {
            androidGmailClientId
        } else {
            val isReleaseBuild = gradle.startParameter.taskNames.any {
                it.contains("Release", ignoreCase = true)
            }
            if (isReleaseBuild) {
                throw GradleException(
                    "SEC-9: androidGmailClientId gradle property is missing for a " +
                    "RELEASE build. Build with " +
                    "-PandroidGmailClientId=<id> (build-with-secrets.py supplies " +
                    "this from secrets.*.json's ANDROID_GMAIL_CLIENT_ID key). " +
                    "A release build must never ship with an empty OAuth redirect " +
                    "scheme (F119 lesson)."
                )
            }
            logger.warn(
                "SEC-9 WARNING: androidGmailClientId gradle property not set; " +
                "falling back to a placeholder value for this DEBUG build only " +
                "(Gmail sign-in will NOT work with this build). Pass " +
                "-PandroidGmailClientId=<id> to override. This is expected in " +
                "CI (F127 decision) but NOT for a real device build that needs " +
                "working Gmail sign-in."
            )
            fallbackClientId
        }
        // secrets.*.json's ANDROID_GMAIL_CLIENT_ID carries the FULL OAuth
        // client id (e.g. "<prefix>.apps.googleusercontent.com"), matching
        // the Google Cloud Console copy-paste format and the Dart-side
        // dart-define value. The redirect scheme needs only the id prefix
        // (before the first dot) -- mirrors the Dart _mobileRedirectUri
        // getter's `.split('.').first`.
        val schemeIdPrefix = resolvedClientId.substringBefore(".")
        manifestPlaceholders["appAuthRedirectScheme"] = "com.googleusercontent.apps.$schemeIdPrefix"
    }

    // F94 (Sprint 63): dev/prod flavors mirroring the Windows ADR-0035 split.
    // The applicationId split is the DECLARED ADR-0042 platform exception:
    // Android side-by-side install requires distinct OS-level identity, which
    // Windows achieves with mutex + data-dir suffix alone. Pass
    // --dart-define=APP_ENV in LOCKSTEP with --flavor (build-with-secrets.py
    // -Env does both) so AppEnvironment/AppPaths agree with the installed
    // package. The launcher label carries the same [DEV] suffix as the
    // Windows window title.
    //
    // GOOGLE SIGN-IN STATUS: the PROD flavor keeps today's registered
    // package (com.myemailspamfilter) and working sign-in. The DEV flavor's
    // suffixed package builds against a committed structurally-valid STUB
    // google-services config (android/ci/google-services.dev-stub.json,
    // copied to src/dev/ by the build script -- same F158 pattern CI uses);
    // dev-flavor sign-in activates when Harold's four console registrations
    // land (Firebase SHA-1 x2 + GCP OAuth client x2, F94 prerequisites).
    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appLabelSuffix"] = " [DEV]"
        }
        create("prod") {
            dimension = "env"
            manifestPlaceholders["appLabelSuffix"] = ""
        }
    }

    // GP-2 (Sprint 64, executes ADR-0027 Option B -- Accepted 2026-02-15):
    // release signing via BUILD-TIME INJECTION, not key.properties (the ADR's
    // rejected Option A). Four parameters arrive as gradle -P properties
    // (build-with-secrets.py supplies them from a signing JSON stored
    // OUTSIDE the repository) with environment-variable fallback for CI/CD
    // futures. The keystore file itself also lives outside the repository;
    // .gitignore additionally bans *.jks/*.keystore as a belt-and-suspenders
    // guard (test/policy/android_signing_test.dart pins all of this).
    fun signingParam(prop: String, env: String): String? =
        (project.findProperty(prop) as String?)?.takeIf { it.isNotBlank() }
            ?: System.getenv(env)?.takeIf { it.isNotBlank() }

    val ksPath = signingParam("androidKeystorePath", "ANDROID_KEYSTORE_PATH")
    val ksStorePassword = signingParam("androidKeystorePassword", "ANDROID_KEYSTORE_PASSWORD")
    val ksAlias = signingParam("androidKeyAlias", "ANDROID_KEY_ALIAS")
    val ksKeyPassword = signingParam("androidKeyPassword", "ANDROID_KEY_PASSWORD")
    val haveAllSigningParams =
        listOf(ksPath, ksStorePassword, ksAlias, ksKeyPassword).all { it != null }

    signingConfigs {
        if (haveAllSigningParams) {
            create("release") {
                storeFile = file(ksPath!!)
                storePassword = ksStorePassword
                keyAlias = ksAlias
                keyPassword = ksKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // GP-9 (Sprint 64): R8 code shrinking + resource shrinking ON for
            // release builds. proguard-rules.pro carries only the keep rules
            // our actual plugin set needs beyond what each plugin's own
            // consumer-rules.pro (auto-applied from its AAR) already
            // provides -- see the file's header for the plugin-by-plugin
            // audit. Debug builds are untouched (R-3): isMinifyEnabled /
            // isShrinkResources default to false there and are not set here.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )

            if (haveAllSigningParams) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                val isReleaseBuild = gradle.startParameter.taskNames.any {
                    it.contains("Release", ignoreCase = true)
                }
                if (isReleaseBuild) {
                    throw GradleException(
                        "GP-2: release signing parameters are missing for a RELEASE " +
                        "build (need androidKeystorePath / androidKeystorePassword / " +
                        "androidKeyAlias / androidKeyPassword gradle properties, or " +
                        "their ANDROID_* environment variables). " +
                        "build-with-secrets.py --build-type release supplies them from " +
                        "the signing JSON outside the repository (ADR-0027). A release " +
                        "build must never fall back to debug signing silently."
                    )
                }
                // Debug tasks still configure the release buildType; keep the
                // historical debug-signing fallback there so debug workflows
                // are untouched. Only an actual Release task hits the throw
                // above.
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    // GP-12 (Sprint 63): firebase-bom + firebase-analytics REMOVED per
    // ADR-0030 ("zero telemetry") / ADR-0033 (Accepted 2026-02-15). Nothing
    // else consumed the BOM (verified at planning: zero Dart-side Firebase
    // usage; pubspec has no firebase package). The google-services PLUGIN and
    // google-services.json stay -- Google Sign-In requires them (ADR-0030
    // implementation notes; do not remove them with any future cleanup).

    // Core library desugaring for Java 8+ compatibility (required by flutter_local_notifications)
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")

    // F235 (Sprint 73): androidx.work on the APP module's classpath.
    //
    // The workmanager PLUGIN already depends on this, but a plugin's
    // implementation dependencies are not visible to the app module -- so
    // DozeScanTrigger, which enqueues a one-off through WorkManager, failed to
    // compile with "Unresolved reference 'WorkManager'". Caught by the build,
    // not by flutter analyze, because Dart analysis cannot see Kotlin.
    //
    // Version PINNED to match workmanager_android 0.10.6's own
    // (`work_version = "2.11.2"`). A different version here would risk two
    // copies of WorkManager on the classpath, and the symptom of that is
    // scheduled work silently not running -- the exact defect this card fixes.
    implementation("androidx.work:work-runtime:2.11.2")

    // ---------------------------------------------------------------------
    // WORKAROUND -- NOW INDEFINITE. Originally approved by Harold 2026-09-14
    // as ONE-TIME for the 0.15.1 Play release, to be removed "when the Flutter
    // SDK upgrade lands (F218)".
    //
    // F218 LANDED IN SPRINT 70 AND DISPROVED THAT PREMISE. The SDK was
    // upgraded 3.38.5 -> 3.47.4 (nine months, 4,163 commits), the workaround
    // was removed, and the AAB build failed with the IDENTICAL error:
    //   GeneratedPluginRegistrant.java:64: error: package
    //   dev.flutter.plugins.integration_test does not exist
    // The workaround was restored deliberately, which the F218 card's own
    // Definition of Done pre-authorised as a legitimate outcome.
    //
    // DO NOT remove this on the strength of another SDK upgrade -- that
    // experiment has been run and the answer was no. Removing it needs a
    // DIFFERENT approach: the dev-dependency plugin registration itself, or an
    // upstream fix. Until then this ships a test-only library in the release
    // AAB, which is the cost being knowingly accepted.
    // ---------------------------------------------------------------------
    //
    // THE DEFECT (Flutter 3.38.5): `flutter build appbundle --release` fails
    // with
    //
    //   GeneratedPluginRegistrant.java:64: error: package
    //   dev.flutter.plugins.integration_test does not exist
    //
    // `GeneratedPluginRegistrant.java` is generated output, compiled into
    // EVERY variant, and the generator writes an `integration_test`
    // registration into it unconditionally -- even though
    // `.flutter-plugins-dependencies` correctly marks that plugin
    // `dev_dependency: true`.
    //
    // PROVEN BY ASKING GRADLE, not inferred. `:integration_test` IS an
    // included Gradle project (`gradlew projects` lists it), and:
    //
    //   prodDebugCompileClasspath    -> project :integration_test  PRESENT
    //   prodReleaseCompileClasspath  -> (absent)
    //
    // So the registrant references a class that the release variant's
    // classpath does not carry. That asymmetry is SDK behaviour, not
    // anything this project configures -- nothing in our Gradle files
    // filters dev-dependency plugins.
    //
    // WHY A DEPENDENCY RATHER THAN STRIPPING THE REGISTRANT: the file is
    // gitignored generated output and `flutter pub get` rewrites it on every
    // build, so an edit there does not survive. Adding the project to the
    // release classpath makes the existing reference resolve, which is the
    // narrower change.
    //
    // WHY NOT MOVE integration_test OUT OF dev_dependencies: that would ship
    // a test harness in the production bundle. Not an option.
    //
    // COST, STATED PLAINLY: this puts the integration_test plugin on the
    // release classpath, so a small test-only library is linked into the
    // shipped AAB. That is the price of the workaround and the reason it is
    // one-time rather than permanent.
    //
    // The SDK upgrade (F218) was tried in Sprint 70 and did NOT fix this; a different approach is required. This exists so the 0.15.1 Play
    // release -- which carries the F208 and F209 tester fixes and is what
    // unblocks their on-device validation -- is not held hostage to a
    // 9-month SDK jump performed under release-day pressure.
    releaseImplementation(project(":integration_test"))

    // F253 (Sprint 76): JVM unit tests for pure Kotlin decision code (the
    // new-mail notification rule). Test-only -- not linked into any APK/AAB.
    // Run with `gradlew :app:testDevDebugUnitTest` from mobile-app/android;
    // CI runs `flutter test` only, so these run locally (recorded in the card).
    testImplementation("junit:junit:4.13.2")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
