import java.io.File

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Opt-in test isolation. The ordinary application ID stays unchanged.
val fixtureSandbox = providers.gradleProperty("galleryCleanerFixtureSandbox").orNull == "true"
val safetySandbox = providers.gradleProperty("galleryCleanerSafetySandbox").orNull == "true"
val performanceSandboxValue = providers.gradleProperty("galleryCleanerPerformanceSandbox").orNull
check(performanceSandboxValue == null || performanceSandboxValue in setOf("false", "true")) {
    "galleryCleanerPerformanceSandbox must be true or false"
}
val performanceSandbox = performanceSandboxValue == "true"
check(listOf(fixtureSandbox, safetySandbox, performanceSandbox).count { it } <= 1) {
    "Select only one isolated test application"
}
val repositoryRoot = rootProject.projectDir.parentFile
val performanceTarget = File(
    repositoryRoot, "integration_test/android_eng28_performance_test.dart"
).canonicalFile
val selectedTarget = providers.gradleProperty("target").orNull?.let { target ->
    val targetFile = File(target)
    (if (targetFile.isAbsolute) targetFile else File(repositoryRoot, target)).canonicalFile
}
check(performanceSandbox == (selectedTarget == performanceTarget)) {
    "The ENG-28 performance target and its isolated sandbox must be selected together"
}
if (fixtureSandbox) {
    check(providers.gradleProperty("target").orNull == "lib/main_android_trash_bridge_probe.dart") {
        "The ENG-19 sandbox requires the dedicated fixture probe target"
    }
}
if (safetySandbox) {
    check(providers.gradleProperty("target").orNull in setOf(
        "integration_test/android_mvp_synthetic_test.dart",
        "lib/main_permission_probe.dart"
    )) { "The ENG-27 sandbox requires a synthetic integration or permission-only target" }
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
                applicationIdSuffix = ".eng19sandbox"
                manifestPlaceholders["galleryCleanerAppLabel"] = "Gallery Cleaner ENG19 Test"
            }
            if (safetySandbox) {
                applicationIdSuffix = ".eng27sandbox"
                manifestPlaceholders["galleryCleanerAppLabel"] = "Gallery Cleaner ENG27 Test"
            }
            if (performanceSandbox) {
                applicationIdSuffix = ".eng28sandbox"
                manifestPlaceholders["galleryCleanerAppLabel"] = "Gallery Cleaner ENG28 Profile"
            }
        }
        getByName("profile") {
            if (performanceSandbox) {
                applicationIdSuffix = ".eng28sandbox"
                manifestPlaceholders["galleryCleanerAppLabel"] = "Gallery Cleaner ENG28 Profile"
            }
        }
    }

}

androidComponents {
    beforeVariants(selector().all()) { variant ->
        if ((fixtureSandbox || safetySandbox) && variant.buildType != "debug") variant.enable = false
        if (performanceSandbox && variant.buildType !in setOf("debug", "profile")) variant.enable = false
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
