plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "dev.androidtools.smoke"
    compileSdk = 36
    defaultConfig { minSdk = 24 }
    buildFeatures { compose = true }
}

dependencies {
    implementation("androidx.compose.foundation:foundation:1.10.2")
    implementation("androidx.compose.ui:ui-tooling-preview:1.10.2")
    debugImplementation("androidx.compose.ui:ui-tooling:1.10.2")
}
