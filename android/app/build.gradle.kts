import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing — real keystore, credentials kept out of source control
// (`android/key.properties`, `android/keystore/*.jks` are both gitignored).
// A local checkout may still build with the debug key for iteration, but CI or
// a release operator can require the real keystore with
// `REQUIRE_RELEASE_SIGNING=true` (or `-PrequireReleaseSigning=true`).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
val requireReleaseSigning = providers.gradleProperty("requireReleaseSigning").orNull == "true" ||
    System.getenv("REQUIRE_RELEASE_SIGNING") == "true"
if (requireReleaseSigning && !keystorePropertiesFile.exists()) {
    throw GradleException(
        "Release signing is required, but android/key.properties is missing. " +
            "Provide the ignored key.properties and keystore before packaging."
    )
}
val configuredReleaseKeystore = keystoreProperties["storeFile"]?.toString()?.let(rootProject::file)
if (requireReleaseSigning && configuredReleaseKeystore?.isFile != true) {
    throw GradleException(
        "Release signing is required, but the configured keystore file is missing. " +
            "Restore the ignored .jks file before packaging."
    )
}

android {
    namespace = "com.vikzar.vikzar"
    // permission_handler_android requires compileSdk 37 — the Flutter SDK's
    // own default (flutter.compileSdkVersion) is 36, one behind. Overridden
    // explicitly per the exact fix Gradle's own error output recommended;
    // compileSdk is backward-compatible and independent of minSdk/targetSdk.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.vikzar.vikzar"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = keystoreProperties["storeFile"]?.let { file(it) }
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Real release keystore when `android/key.properties` is present;
            // the debug fallback is only for local iteration. Production CI
            // must set REQUIRE_RELEASE_SIGNING=true.
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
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
