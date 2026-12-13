allprojects {
    repositories {
        google()
        mavenCentral()
        // Só para uma peça do pacote do Spotify (spotify_sdk) que fica no JitPack.
        maven {
            url = uri("https://jitpack.io")
            content { includeGroup("com.github.stuhlmeier") }
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
