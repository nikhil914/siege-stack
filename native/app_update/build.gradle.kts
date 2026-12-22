// The versions of the Android plugin, Kotlin, the SDK and fragment are those of Godot 4.6.3's
// own Gradle build. Change them together with Godot.
plugins {
    id("com.android.library") version "8.6.1"
    id("org.jetbrains.kotlin.android") version "2.1.21"
}

android {
    namespace = "com.redbrickdev.siegestack.appupdate"
    compileSdk = 36
    buildToolsVersion = "36.1.0"

    defaultConfig {
        minSdk = 24
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }
}

dependencies {
    compileOnly("org.godotengine:godot:4.6.3.stable")
    // Keep in step with addons/app_update/plugin.gd, which adds it to the game.
    implementation("com.google.android.play:app-update:2.1.0")
    // The Play library alone brings a fragment too old for the Activity Result API.
    implementation("androidx.fragment:fragment:1.8.6")

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.18.1")
}
