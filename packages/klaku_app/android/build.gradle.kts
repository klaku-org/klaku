// klaku_app's Android part: the system's accent, over a channel.
group = "org.klaku.app"
version = "0.1.0"

plugins {
    id("com.android.library")
    id("kotlin-android")
}

android {
    namespace = "org.klaku.app"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}
