plugins {
    kotlin("multiplatform") version "2.2.21-1.3.0"
    kotlin("plugin.compose") version "2.2.21-1.3.0"
    id("org.jetbrains.compose") version "1.9.2-1.3.0"
}

val composeExport = "org.jetbrains.compose.export:export:1.9.2-1.3.0"

kotlin {
    ohosArm64 {
        binaries.sharedLib {
            baseName = "kn"
            export(composeExport)
            linkerOpts("-lz", "-lnative_drawing", "-limage_source", "-lpixelmap",
                "-lpixelmap_ndk.z", "-lnative_window", "-lace_napi.z", "-lhilog_ndk.z",
                "-lhitrace_ndk.z", "-luv", "-lunwind", "-licu")
        }
    }
    sourceSets {
        commonMain.dependencies {
            implementation(compose.runtime)
            implementation(compose.foundation)
            implementation(compose.ui)
            implementation("org.jetbrains.kotlinx:kotlinx-coroutines-core:1.10.2-1.0.0")
        }
        val ohosArm64Main by getting {
            dependencies { api(composeExport) }
        }
    }
}

tasks.register<Copy>("installWave") {
    dependsOn("linkDebugSharedOhosArm64")
    into("../entry")
    from("build/bin/ohosArm64/debugShared/libkn.so") { into("libs/arm64-v8a") }
    from("build/bin/ohosArm64/debugShared/libkn_api.h") { into("src/main/cpp/include") }
}
