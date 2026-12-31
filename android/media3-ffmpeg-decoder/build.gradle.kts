// Copy of Media3 libraries/decoder_ffmpeg at 1.11.1 (README.md). Google does not publish it on Maven.
import com.android.build.api.artifact.SingleArtifact
import javax.inject.Inject
import org.gradle.process.ExecOperations

plugins {
    id("com.android.library") version "9.5.3"
    `maven-publish`
}

// Keep media3 equal to the Media3 version of the app. The publication version below starts with it.
val media3 = "1.11.1"

android {
    namespace = "androidx.media3.decoder.ffmpeg"
    compileSdk = 37
    // Must match NDK_VERSION in setup_ffmpeg.sh.
    ndkVersion = "30.0.16248370"
    defaultConfig {
        minSdk = 24
        consumerProguardFiles("proguard-rules.txt")
        // The ABIs of the app and of build_ffmpeg.sh.
        ndk { abiFilters += listOf("armeabi-v7a", "arm64-v8a") }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    // Needs the FFmpeg build of setup_ffmpeg.sh. Without it the build fails, so a release never has an empty AAR.
    externalNativeBuild { cmake { path = file("src/main/jni/CMakeLists.txt"); version = "3.22.1" } }
    publishing { singleVariant("release") }
}

dependencies {
    api("androidx.media3:media3-decoder:$media3")
    implementation("androidx.media3:media3-exoplayer:$media3")
    implementation("androidx.annotation:annotation:1.11.0")
    compileOnly("org.checkerframework:checker-qual:4.4.0")
}

// The function names of libffmpegJNI.so, for readable crash reports: <abi>/libffmpegJNI.so.sym. The AAR holds the stripped
// library. The options and the file name are those of the Android Gradle Plugin for SYMBOL_TABLE
// (ExtractNativeDebugMetadataTask.kt).
abstract class ExtractNativeSymbols @Inject constructor(private val exec: ExecOperations) : DefaultTask() {
    @get:InputDirectory abstract val libraries: DirectoryProperty
    @get:Internal abstract val ndk: DirectoryProperty
    @get:OutputDirectory abstract val symbols: DirectoryProperty

    @TaskAction
    fun extract() {
        val output = symbols.get().asFile
        output.deleteRecursively()
        val objcopy = ndk.get().asFile.resolve("toolchains/llvm/prebuilt").listFiles().orEmpty().single { it.isDirectory }.resolve("bin/llvm-objcopy")
        libraries.get().asFileTree.matching { include("**/*.so") }.forEach { library ->
            val target = output.resolve("${library.parentFile.name}/${library.name}.sym").apply { parentFile.mkdirs() }
            exec.exec { commandLine(objcopy, "--strip-debug", library, target) }
        }
    }
}

val nativeSymbols = tasks.register<Zip>("nativeSymbols") {
    archiveClassifier = "native-symbols"
    destinationDirectory = layout.buildDirectory.dir("native-symbols")
}
androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        val extract = tasks.register<ExtractNativeSymbols>("extractNativeSymbols") {
            libraries = variant.artifacts.get(SingleArtifact.MERGED_NATIVE_LIBS)
            ndk = sdkComponents.ndkDirectory
            symbols = layout.buildDirectory.dir("intermediates/native-symbols")
        }
        nativeSymbols.configure { from(extract) }
    }
}

// publishReleasePublicationToMavenRepository writes the AAR into m2/ (a Maven repository directory).
publishing {
    publications {
        create<MavenPublication>("release") {
            groupId = "com.mstfcck.player.libs"
            artifactId = "media3-ffmpeg-decoder"
            // <Media3 version>-lgpl.<n> (README.md, Versions). The release tag is android-media3-ffmpeg-decoder-v<version>.
            version = "1.11.1-lgpl.5"
            afterEvaluate { from(components["release"]) }
            artifact(nativeSymbols)
            // Both licences apply: FFmpeg is linked into libffmpegJNI.so, the Java and JNI files come from Media3 (README.md).
            pom {
                licenses {
                    license {
                        name = "LGPL-2.1-or-later"
                        url = "https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt"
                        comments = "FFmpeg"
                    }
                    license {
                        name = "Apache-2.0"
                        url = "https://www.apache.org/licenses/LICENSE-2.0.txt"
                        comments = "Media3 decoder_ffmpeg"
                    }
                }
            }
        }
    }
    repositories { maven { url = uri(rootDir.resolve("m2")) } }
}
