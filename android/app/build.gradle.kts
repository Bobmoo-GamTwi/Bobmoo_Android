import java.util.Properties
import java.io.FileInputStream
import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("org.jetbrains.kotlin.plugin.compose")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.hwoo.bobmoo"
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
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.hwoo.bobmoo"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    flavorDimensions += "default"
    productFlavors {
        create("dev") {
            dimension = "default"
            resValue(
                type = "string",
                name = "app_name",
                value = "밥묵자 dev")
            applicationIdSuffix = ".dev"
        }
        create("staging") {
            dimension = "default"
            resValue(
                type = "string",
                name = "app_name",
                value = "밥묵자 staging")
            applicationIdSuffix = ".staging"
        }
        create("prod") {
            dimension = "default"
            resValue(
                type = "string",
                name = "app_name",
                value = "밥묵자")
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("release")

            isMinifyEnabled = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
        debug {
            signingConfig = signingConfigs.getByName("release")
        }
    }

    buildFeatures {
        compose = true
    }
}

// BASE_URL 없이 만든 앱은 시작하자마자 꺼지므로 빌드 단계에서 막는다.
// Gradle sync는 통과하도록 설정 시점이 아닌 preBuild 실행 시점에 검사한다.
val hasBaseUrl = (project.findProperty("dart-defines") as String?)
    .orEmpty()
    .split(",")
    .filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it)) }
    .any { it.startsWith("BASE_URL=") && it.length > "BASE_URL=".length }

tasks.matching { it.name == "preBuild" }.configureEach {
    doFirst {
        if (!hasBaseUrl) {
            // Windows에서 Flutter가 Gradle 출력의 한글을 깨뜨려 영어로 쓴다.
            throw GradleException(
                "BASE_URL is missing. Add --dart-define=BASE_URL=<server url>, " +
                    "e.g. flutter build apk --dart-define=BASE_URL=https://example.com"
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation(kotlin("stdlib"))
    implementation("androidx.glance:glance-appwidget:1.1.1")
}

configurations.all {
    resolutionStrategy {
        dependencySubstitution {
            substitute(module("androidx.glance:glance-appwidget"))
                .using(module("androidx.glance:glance-appwidget:1.1.1"))
                .because("Prevent SDK 37 requirement from alpha version")
            substitute(module("androidx.glance:glance"))
                .using(module("androidx.glance:glance:1.1.1"))
                .because("Prevent SDK 37 requirement from alpha version")
        }
    }
}