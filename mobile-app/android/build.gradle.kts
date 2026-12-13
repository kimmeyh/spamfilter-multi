plugins {
    // Add the dependency for the Google services Gradle plugin
    id("com.google.gms.google-services") version "4.4.4" apply false
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// F373 (Sprint 87): under AGP 9.0.1 the release bundle fails
// ":battery_plus:checkReleaseAarMetadata" -- battery_plus 5.0.3 declares
// compileSdkVersion 33 while its own androidx dependencies need 34 or later.
// Raise any Android library plugin module below 36 to 36 (no pubspec change).
// Remove when the plugin itself declares 34 or later.
// [WARNING] 36 is written here by hand. The app module reads its value from
// flutter.compileSdkVersion (app/build.gradle.kts), so a Flutter upgrade can
// change the app's value without changing this one. Keep the two equal
// (register q29 = 3, Sprint 87; backlog card to read the app's value).
subprojects {
    if (project.name != "app") {
        afterEvaluate {
            extensions.findByType(com.android.build.gradle.LibraryExtension::class.java)?.let { lib ->
                val appCompileSdk = 36
                val current = lib.compileSdkVersion?.removePrefix("android-")?.toIntOrNull() ?: 0
                if (current in 1 until appCompileSdk) {
                    lib.compileSdkVersion(appCompileSdk)
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
