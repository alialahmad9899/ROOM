import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Isolated device-preview builds can coexist with a production install.
// Normal builds remain on the production application IDs.
val hululPreview = System.getenv("HULUL_PREVIEW") == "true"

android {
    namespace = "de.hulul.hulul"
    compileSdk = 37 // flutter_local_notifications + androidx.core 1.19 need 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications (scheduled reminders) needs desugaring.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "de.hulul.deutschland"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Two apps from one code (owner 2026-11-26): the client app keeps its id,
    // the office app gets its own id + name, so both fit on one phone.
    // Build with --flavor client | admin (tools/build_apk.ps1).
    buildFeatures { resValues = true }
    flavorDimensions += "app"
    productFlavors {
        create("client") {
            dimension = "app"
            if (hululPreview) applicationIdSuffix = ".preview"
            resValue(
                "string",
                "app_name",
                if (hululPreview) "حلول ألمانيا • معاينة" else "حلول ألمانيا",
            )
        }
        create("admin") {
            dimension = "app"
            applicationIdSuffix = if (hululPreview) ".admin.preview" else ".admin"
            resValue(
                "string",
                "app_name",
                if (hululPreview) "حلول – الإدارة • معاينة" else "حلول – الإدارة",
            )
        }
    }

    // Size (2026-11-26): `--target-platform android-arm64` (tools/build_apk.ps1)
    // drops Flutter's own libs for other CPUs, but plugin libs (WebRTC ~23 MB
    // for x86_64 + armeabi-v7a) still came along. Leave them out only then;
    // fat APK and Play AAB builds are unchanged.
    if (project.findProperty("target-platform")?.toString() == "android-arm64") {
        packaging {
            jniLibs {
                excludes += listOf("lib/x86_64/**", "lib/x86/**", "lib/armeabi-v7a/**")
            }
        }
    }

    // Release key (2026-11-26): C:\HULUL_KEYS\hulul-upload.jks, read through
    // android/key.properties (git-ignored). Back up BOTH files off the laptop:
    // without them the Play upload key must be reset through Google support.
    // No key.properties (other machine, CI without secrets) -> debug key.
    val keyProps = Properties()
    val keyFile = rootProject.file("key.properties")
    if (keyFile.exists()) keyFile.inputStream().use { keyProps.load(it) }
    signingConfigs {
        if (keyFile.exists()) {
            create("release") {
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
                storeFile = file(keyProps.getProperty("storeFile"))
                storePassword = keyProps.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keyFile.exists()) signingConfigs.getByName("release")
                else signingConfigs.getByName("debug")
        }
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
