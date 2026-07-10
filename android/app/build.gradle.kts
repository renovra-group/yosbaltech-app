import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Lee una variable del archivo .env.<entorno> ubicado en la raíz del proyecto
// Flutter (../../). Devuelve [fallback] si el archivo o la clave no existen.
fun envValue(environment: String, key: String, fallback: String): String {
    val fileName = if (environment == "prod") ".env.prod" else ".env.dev"
    val envFile = rootProject.file("../$fileName")
    if (!envFile.exists()) return fallback
    val props = Properties()
    envFile.inputStream().use { props.load(it) }
    val value = props.getProperty(key)
    return if (value.isNullOrBlank()) fallback else value
}

// Placeholder usado cuando no hay key configurada (la app degrada sin mapas).
val googleMapsKeyFallback = "YOUR_GOOGLE_MAPS_ANDROID_API_KEY"

android {
    namespace = "com.yosbaltech.yosbaltech_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.yosbaltech.app"
        // minSdk 23 requerido por OneSignal y Google Maps recientes.
        minSdk = 23
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Por defecto (debug y profile) usa la key de .env.dev.
        manifestPlaceholders["googleMapsApiKey"] =
            envValue("dev", "GOOGLE_MAPS_ANDROID_API_KEY", googleMapsKeyFallback)
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")

            // Release usa la key de .env.prod.
            manifestPlaceholders["googleMapsApiKey"] =
                envValue("prod", "GOOGLE_MAPS_ANDROID_API_KEY", googleMapsKeyFallback)
        }
    }
}

flutter {
    source = "../.."
}
