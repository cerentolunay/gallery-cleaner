plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Opt-in debug fixture isolation. The ordinary application ID stays unchanged.
val fixtureSandbox = providers.gradleProperty("galleryCleanerFixtureSandbox").orNull == "true"
val fixtureTarget = providers.gradleProperty("target").orNull
val orchestrationProbe = fixtureTarget == "lib/main_android_trash_orchestration_probe.dart"
val fixtureRun = providers.gradleProperty("galleryCleanerFixtureRun").orNull ?: "1"
if (fixtureSandbox) {
    check(fixtureRun in setOf("1", "2") && (orchestrationProbe || fixtureRun == "1")) { "Invalid fixture run" }
    check(fixtureTarget in setOf("lib/main_android_trash_bridge_probe.dart", "lib/main_android_trash_orchestration_probe.dart")) {
        "The fixture sandbox requires a dedicated Android fixture probe target"
    }
}
android {
    namespace = "test.gallerycleaner.gallery_cleaner"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "test.gallerycleaner.gallery_cleaner"
        manifestPlaceholders["galleryCleanerAppLabel"] = "Gallery Cleaner"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        getByName("debug") {
            if (fixtureSandbox) {
                applicationIdSuffix = if (orchestrationProbe) ".eng21sandbox${if (fixtureRun == "1") "" else fixtureRun}" else ".eng19sandbox"
                manifestPlaceholders["galleryCleanerAppLabel"] = if (orchestrationProbe) "Gallery Cleaner ENG21 Test ${fixtureRun}" else "Gallery Cleaner ENG19 Test"
            }
        }
    }

}

androidComponents {
    beforeVariants(selector().all()) { variant ->
        if (fixtureSandbox && variant.buildType != "debug") variant.enable = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    testImplementation("junit:junit:4.13.2")
}
