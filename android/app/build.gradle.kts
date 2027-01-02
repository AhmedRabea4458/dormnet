import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyPropertiesFile = rootProject.file("key.properties")
val signingProperties = Properties()
var signingProblem: String? = null
var uploadStoreFile: File? = null

val requiredSigningProperties = listOf(
    "storeFile",
    "storePassword",
    "keyAlias",
    "keyPassword",
)

if (!keyPropertiesFile.isFile) {
    signingProblem =
        "Release signing is not configured: android/key.properties was not found. " +
            "Configure android/key.properties with storeFile, storePassword, keyAlias, and keyPassword."
} else {
    try {
        keyPropertiesFile.inputStream().use { signingProperties.load(it) }
    } catch (_: Exception) {
        signingProblem =
            "Release signing configuration could not be read from android/key.properties. " +
                "Verify the file is readable and uses the standard key.properties format."
    }

    if (signingProblem == null) {
        val missingProperties = requiredSigningProperties.filter {
            signingProperties.getProperty(it).isNullOrBlank()
        }
        if (missingProperties.isNotEmpty()) {
            signingProblem =
                "Release signing configuration is incomplete: android/key.properties is missing " +
                    "or has an empty value for ${missingProperties.joinToString(", ")}."
        }
    }
}

if (signingProblem == null) {
    val configuredStoreFile = signingProperties.getProperty("storeFile").trim()
        .let { File(it) }
        .let { if (it.isAbsolute) it else rootProject.file(it.path) }
    uploadStoreFile = configuredStoreFile

    if (!configuredStoreFile.isFile) {
        signingProblem =
            "Release signing configuration is invalid: keystore file was not found at " +
                "'${configuredStoreFile.path}'. Update storeFile in android/key.properties."
    } else if (!configuredStoreFile.canRead()) {
        signingProblem =
            "Release signing configuration is invalid: keystore file at " +
                "'${configuredStoreFile.path}' is not readable. Check file permissions."
    }
}

gradle.taskGraph.whenReady {
    if (signingProblem != null && allTasks.any { task ->
            task.project == project && task.name.contains("Release")
        }) {
        throw GradleException(
            "Production release signing is not configured.\n" +
                "$signingProblem\n" +
                "Debug signing is never used for release builds.",
        )
    }
}

android {
    namespace = "com.dormnet.dormnet_mini"
    compileSdk = 37
    ndkVersion = "30.0.16248370"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.dormnet.dormnet_mini"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (signingProblem == null && uploadStoreFile != null) {
            create("release") {
                keyAlias = signingProperties.getProperty("keyAlias").trim()
                keyPassword = signingProperties.getProperty("keyPassword")
                storeFile = uploadStoreFile
                storePassword = signingProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            if (signingProblem == null) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

flutter {
    source = "../.."
}
