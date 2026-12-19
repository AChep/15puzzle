import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.artemchep.fifteenpuzzle"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.artemchep.fifteenpuzzle"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "app"
    productFlavors {
        create("playstore") {
            dimension = "app"
        }
        create("opensource") {
            dimension = "app"
            applicationIdSuffix = ".os"
        }
    }

    // CI can build unsigned artifacts without access to the Play upload key.
    val signingFile = file("15puzzle-release.properties")
    if (signingFile.isFile) {
        val keys = Properties().apply { signingFile.reader().use { load(it) } }
        signingConfigs.create("release") {
            storeFile = file("15puzzle-release.jks")
            keyAlias = keys.getProperty("key_alias")
            // Preserve the historical property names used by release automation.
            keyPassword = keys.getProperty("password_store")
            storePassword = keys.getProperty("password_key")
        }
    }

    buildTypes {
        debug {
            applicationIdSuffix = ".debug"
            versionNameSuffix = "-DEBUG"
        }
        release {
            signingConfig = signingConfigs.findByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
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
    "playstoreImplementation"("com.google.android.gms:play-services-games-v2:22.1.0")
    "playstoreImplementation"("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.11.0")
    "playstoreImplementation"("org.jetbrains.kotlinx:kotlinx-coroutines-play-services:1.11.0")
}
