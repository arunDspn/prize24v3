allprojects {
    repositories {
        google()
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

// A Kotlin task defaults to the JDK that runs Gradle, while AGP compiles Java at
// the module's own target. A plugin that sets no jvmTarget then fails on a newer
// JDK ("Inconsistent JVM-target compatibility", Kotlin 25 vs Java 17). Default each
// Kotlin task to the target of the same module's Java task, which is what Kotlin's
// consistency check compares. A convention, so a target a module sets itself wins.
// The catalog javaVersion is the fallback for a module with no Java task.
// Read only when a module has no Java task, so a project without the catalog
// still configures.
val catalogJavaVersion: String by lazy {
    val catalog = generateSequence(rootDir) { it.parentFile }
        .take(8)
        .map { File(it, "gradle/libs.versions.toml") }
        .firstOrNull { it.exists() }
        ?: throw GradleException("gradle/libs.versions.toml not found above $rootDir")
    catalog.readLines()
        .firstNotNullOfOrNull { Regex("""^javaVersion\s*=\s*"([^"]*)"""").find(it.trim())?.groupValues?.get(1) }
        ?: throw GradleException("No javaVersion in $catalog")
}

subprojects {
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
        val javaTask = name.replace("Kotlin", "JavaWithJavac")
        compilerOptions.jvmTarget.convention(
            provider {
                org.jetbrains.kotlin.gradle.dsl.JvmTarget.fromTarget(
                    project.tasks.withType<JavaCompile>().findByName(javaTask)?.targetCompatibility
                        ?: catalogJavaVersion,
                )
            },
        )
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
