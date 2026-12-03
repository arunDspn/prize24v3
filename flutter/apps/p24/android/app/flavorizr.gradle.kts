import com.android.build.gradle.AppExtension

val android = project.extensions.getByType(AppExtension::class.java)

android.apply {
    flavorDimensions("flavor-type")

    productFlavors {
        create("development") {
            dimension = "flavor-type"
            applicationId = "com.prize24.p24.dev"
            resValue(type = "string", name = "app_name", value = "P24 [Dev]")
        }
        create("staging") {
            dimension = "flavor-type"
            applicationId = "com.prize24.p24.stg"
            resValue(type = "string", name = "app_name", value = "P24 [STG]")
        }
        create("production") {
            dimension = "flavor-type"
            applicationId = "com.prize24.p24"
            resValue(type = "string", name = "app_name", value = "P24")
        }
    }

    buildFeatures.resValues = true
}