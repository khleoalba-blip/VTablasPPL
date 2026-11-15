val espejoCentral = "https://maven-central.storage-download.googleapis.com/maven2"

allprojects {
    // Los plugins (path_provider_android, etc.) resuelven su propio buildscript:
    // se les añaden los mismos espejos para no depender de repo.maven.apache.org
    buildscript {
        repositories {
            google()
            maven(espejoCentral)
            mavenCentral()
        }
    }
    repositories {
        google()
        maven(espejoCentral)
        mavenCentral()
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
