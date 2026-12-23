// halkyone_app's Android half (Halkyon's ADR 0042): Java alone, built by each
// app's Gradle with the app's Android Gradle Plugin.
group = "one.halky.halkyone_app"
version = "1.0"

plugins {
    id("com.android.library")
}

android {
    namespace = "one.halky.halkyone_app"
    compileSdk = flutter.compileSdkVersion

    defaultConfig {
        minSdk = 24
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

dependencies {
    // FileProvider, for a file opened in another app (ADR 0043).
    implementation("androidx.core:core:1.13.1")
    // Passkeys (ADR 0077, D3): Credential Manager alone, which on Android 14 on asks the
    // password managers through the system; never credentials-play-services-auth, which
    // would bring Google's services (ADR 0053).
    implementation("androidx.credentials:credentials:1.5.0")
}
