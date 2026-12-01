allprojects {
    repositories {
        google()
        mavenCentral()

        flatDir {
            dirs(file("${project(":unityLibrary").projectDir}/libs"))
        }
    }
}

val localProperties = java.util.Properties().apply {
    val localPropertiesFile = rootProject.file("local.properties")
    if (localPropertiesFile.isFile) {
        localPropertiesFile.inputStream().use { load(it) }
    }
}
val externalBuildDirPath = localProperties.getProperty("gradle.buildDir")
val newBuildDir: Directory = if (externalBuildDirPath.isNullOrBlank()) {
    rootProject.layout.buildDirectory.dir("../../build").get()
} else {
    rootProject.layout.buildDirectory.set(file(externalBuildDirPath))
    rootProject.layout.buildDirectory.get()
}
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    // A vendored Flutter plugin can share its Gradle name with its old Pub package.
    // Keep the two Kotlin incremental compilation histories separate.
    val localPackages = rootProject.file("../packages").toPath().toAbsolutePath().normalize()
    val outputRoot = if (projectDir.toPath().toAbsolutePath().normalize().startsWith(localPackages)) {
        newBuildDir.dir("local-packages")
    } else {
        newBuildDir
    }
    val newSubprojectBuildDir: Directory = outputRoot.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
