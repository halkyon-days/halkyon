plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "one.halky.halkyon"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "one.halky.halkyon"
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
        manifestPlaceholders["appLabel"] = "Halkyon"
    }

    // The app's own key signs release builds when tool/release.dart hands it over
    // through the environment: the keystore's path and the key's alias, and the
    // password asked for at each release, never written down. Other release builds
    // are signed with the debug key, so `flutter run --release` works anywhere; the
    // release script refuses to build without the app's key.
    val releaseKeystore = System.getenv("HALKYON_ANDROID_KEYSTORE")
    signingConfigs {
        if (releaseKeystore != null) {
            create("release") {
                storeFile = file(releaseKeystore)
                keyAlias = System.getenv("HALKYON_ANDROID_KEY_ALIAS")
                // A PKCS #12 keystore has one password, for the store and its key.
                storePassword = System.getenv("HALKYON_ANDROID_KEYSTORE_PASSWORD")
                keyPassword = System.getenv("HALKYON_ANDROID_KEYSTORE_PASSWORD")
            }
        }
    }

    buildTypes {
        // A debug build installs beside the release, whose key differs: another ID,
        // and its own name in the launcher, so flutter run never replaces the
        // release and its data (decided 20 Nov 2026, as Myrmex's).
        debug {
            applicationIdSuffix = ".debug"
            manifestPlaceholders["appLabel"] = "Halkyon Debug"
        }
        release {
            // None where GitHub's release workflow builds it (HALKYON_ANDROID_UNSIGNED):
            // the release tool signs that APK with the app's key on the developer's
            // laptop, as the key never goes to GitHub (ADR 0086, D6, D14).
            signingConfig =
                if (System.getenv("HALKYON_ANDROID_UNSIGNED") != null) {
                    null
                } else {
                    signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
                }
        }
    }

    // The native libraries go into the APK compressed. One APK serves every phone, so
    // it holds them for three architectures; stored uncompressed (the default, made
    // for stores that send each phone its own) they made it 110 MB to download and to
    // keep. Compressed it's about half that, and Android unpacks the phone's own
    // libraries as it installs the app.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    // Leaves out the list of dependencies Gradle would otherwise add to the APK,
    // encrypted for Google Play alone; F-Droid's and others' scanners flag it.
    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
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
    // NotificationCompat's ProgressStyle and promoted notifications (Android 16's
    // Live Updates) for the Pomodoro timer, from v1.17 on; the build resolves this
    // version already. v1.19 would need compileSdk 37.
    implementation("androidx.core:core:1.18.0")
}

// UnifiedPush's connector (halkyone_app's push, Halkyon's ADR 0054) takes
// Google's Tink as the plain Java build, `tink`, flutter_secure_storage as
// Android's, `tink-android`: the same classes twice, which the build refuses.
// One Tink, Android's, at the connector's version.
configurations.all {
    resolutionStrategy.dependencySubstitution {
        substitute(module("com.google.crypto.tink:tink"))
            .using(module("com.google.crypto.tink:tink-android:1.23.0"))
    }
}
