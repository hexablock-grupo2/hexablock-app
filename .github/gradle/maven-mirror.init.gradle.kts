// Gradle init script used by CI only. Maven Central answers 429 (too many
// requests) to shared GitHub runners, and the Flutter Gradle plugin build
// inside the Flutter SDK resolves its dependencies from Central through the
// Gradle plugin portal. This puts Google's mirror of Central ahead of it in
// every build, including that one, whose settings we cannot edit.
val centralMirror = "https://maven-central.storage-download.googleapis.com/maven2/"

beforeSettings {
    pluginManagement {
        repositories {
            maven(centralMirror)
            gradlePluginPortal()
        }
    }
    dependencyResolutionManagement {
        repositories {
            maven(centralMirror)
        }
    }
}
