import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release imza bilgileri android/key.properties dosyasından okunur. Bu dosya ve .jks anahtarı
// .gitignore'da olduğu için depoya girmez; nasıl oluşturulacağı ana README'de anlatılıyor.
val imzaDosyasi = rootProject.file("key.properties")
val imzaBilgileri = Properties()
if (imzaDosyasi.exists()) {
    FileInputStream(imzaDosyasi).use { imzaBilgileri.load(it) }
}

android {
    namespace = "com.example.mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.mobile"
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

    signingConfigs {
        if (imzaDosyasi.exists()) {
            create("release") {
                keyAlias = imzaBilgileri.getProperty("keyAlias")
                keyPassword = imzaBilgileri.getProperty("keyPassword")
                storeFile = file(imzaBilgileri.getProperty("storeFile"))
                storePassword = imzaBilgileri.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // key.properties varsa APK kendi anahtarımızla imzalanır. Yoksa (ör. anahtarı olmayan
            // bir bilgisayarda) `flutter run --release` çalışabilsin diye debug anahtarı kullanılır.
            signingConfig = if (imzaDosyasi.exists()) {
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
