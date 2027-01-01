import java.util.Properties
import java.io.FileInputStream
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services") version "4.4.4" apply false
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

val requestedTasks = gradle.startParameter.taskNames.map { it.substringAfterLast(':') }
val releasePackagingRequested = requestedTasks.any { task ->
    task in listOf("assemble", "build", "bundle") ||
        (task.contains("Release") &&
            listOf("assemble", "bundle", "package").any(task::startsWith))
}
if (releasePackagingRequested) {
    check(
        keystorePropertiesFile.isFile &&
            listOf("keyAlias", "keyPassword", "storeFile", "storePassword")
                .all { !keystoreProperties.getProperty(it).isNullOrBlank() } &&
            keystoreProperties.getProperty("storeFile")?.let { file(it).isFile } == true
    ) {
        "Release packaging requires valid credentials in android/key.properties and an existing keystore file."
    }
}

dependencies {
    implementation(platform("com.google.firebase:firebase-bom:34.6.0"))
    implementation("com.google.android.material:material:1.13.0")
    // TalktoFit exercise player (upstream talktofit-3d-exercises v2.2.4, MIT), used as a plain View without Compose.
    // Source: https://github.com/cihataykas/talktofit-3d-exercises/releases/download/v2.2.4/exercise-player.aar
    // sha256: 5d6d9e59efabc75934ebb437642cc4d97053a98ff7d4e3e0db1b617941affee2
    // A local AAR has no POM, so it adds no Gradle dependencies. Check the hash before replacing the file.
    implementation(files("libs/exercise-player.aar"))
}


android {
    namespace = "com.fabs.fitsanny"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlin {
        compilerOptions {
            jvmTarget.set(JvmTarget.JVM_11)
        }
    }

    defaultConfig {
        applicationId = "com.fabs.fitsanny"
        // Android 13. The exercise player AAR needs 31; the owner decided to raise the whole app to 33.
        minSdk = 33
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

flutter {
    source = "../.."
}
