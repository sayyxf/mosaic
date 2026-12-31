// Top-level build file. Plugin versions live in settings.gradle.kts.
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: java.io.File =
    rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: java.io.File = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory.map { it.asFile })
}
