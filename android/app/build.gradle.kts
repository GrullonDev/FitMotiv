plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.grullondev.fitMotiv"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
        isCoreLibraryDesugaringEnabled = true
    }

    /* kotlinOptions {
        jvmTarget = JavaVersion.VERSION_21.toString()
    } */

    defaultConfig {
        applicationId = "com.grullondev.fitMotiv"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "environment"
    productFlavors {
        create("dev") {
            dimension = "environment"
//            applicationIdSuffix = ".dev"
            // No versionNameSuffix: the installed version must match pubspec.yaml.
        }
        create("prod") {
            dimension = "environment"
        }
    }

    buildTypes {
        release {
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }

//    applicationVariants.all {
//        outputs.all {
//            val output = this as com.android.build.gradle.internal.api.ApkVariantOutputImpl
//            output.outputFileName = "app.apk"
//        }
//    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
