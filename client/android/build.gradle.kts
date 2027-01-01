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

subprojects {
    plugins.withId("com.android.library") {
        val androidExt =
            extensions.getByName("android")
                as com.android.build.gradle.LibraryExtension
        if (androidExt.compileSdk == null) {
            androidExt.compileSdk = 37
        }
        // tobias (Alipay SDK) pins Java 11 while the root script
        // forces Kotlin JVM 17; align library Java targets or
        // :tobias:compileReleaseKotlin fails on JVM mismatch.
        androidExt.compileOptions.sourceCompatibility =
            JavaVersion.VERSION_17
        androidExt.compileOptions.targetCompatibility =
            JavaVersion.VERSION_17
    }
}

gradle.projectsEvaluated {
    allprojects {
        tasks.withType<JavaCompile>().configureEach {
            sourceCompatibility = JavaVersion.VERSION_17.toString()
            targetCompatibility = JavaVersion.VERSION_17.toString()
        }
        tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
            compilerOptions {
                // tobias (Alipay SDK) compiles its Java at 11; match
                // its Kotlin target instead of forcing 17, which
                // fails the JVM-target consistency check.
                jvmTarget.set(
                    if (project.name == "tobias") {
                        org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11
                    } else {
                        org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
                    },
                )
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
