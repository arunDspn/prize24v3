"""Check the configured client's development Firebase/native mapping without credentials."""

import json
import plistlib
import re
from pathlib import Path


def validate(workspace: Path) -> None:
    client = json.loads((workspace / "config/clients/p24.json").read_text())
    dev = client["environments"]["development"]
    app = workspace / "apps" / client["hostApp"]
    android = json.loads(
        (app / "android/app/src/development/google-services.json").read_text()
    )
    with (app / "ios/config/development/GoogleService-Info.plist").open("rb") as f:
        ios = plistlib.load(f)
    options = (app / "lib/firebase_options_development.dart").read_text()
    backend = json.loads((workspace.parent / "firebase/firebase.json").read_text())
    aliases = json.loads((workspace.parent / "firebase/.firebaserc").read_text())
    region = (workspace.parent / f"firebase/functions/.env.{dev['firebaseProjectId']}").read_text()

    def require(condition: bool, message: str) -> None:
        if not condition:
            raise ValueError(message)

    project = dev["firebaseProjectId"]
    require(backend["firestore"].get("location") == dev["functionsRegion"], "Firestore region must be explicit and match Functions")
    require(aliases["projects"]["development"] == project, "Backend project mismatch")
    require(android["project_info"]["project_id"] == project, "Android project mismatch")
    require(ios["PROJECT_ID"] == project, "iOS project mismatch")
    number = dev["firebaseProjectNumber"]
    require(android["project_info"]["project_number"] == number, "Android project number mismatch")
    require(ios["GCM_SENDER_ID"] == number, "iOS project number mismatch")
    require(set(re.findall(r"messagingSenderId:\s*'([^']+)'", options)) == {number}, "Dart project number mismatch")
    require(ios["BUNDLE_ID"] == dev["iosBundleId"], "iOS bundle ID mismatch")
    matching_android = [
        item for item in android["client"]
        if item["client_info"]["android_client_info"]["package_name"]
        == dev["androidPackageName"]
    ]
    require(len(matching_android) == 1, "Android package mapping missing or ambiguous")
    project_ids = re.findall(r"projectId:\s*'([^']+)'", options)
    require(len(project_ids) == 2 and set(project_ids) == {project}, "Dart project mismatch")
    for app_id in [matching_android[0]["client_info"]["mobilesdk_app_id"], ios["GOOGLE_APP_ID"]]:
        require(f"appId: '{app_id}'" in options, "Dart/native Firebase app ID mismatch")
    android_flavors = (app / "android/app/flavorizr.gradle.kts").read_text()
    development = re.search(r'create\("development"\)\s*\{(.*?)\n\s*\}', android_flavors, re.S)
    require(development is not None, "Android development flavor missing")
    require(
        f'applicationId = "{dev["androidPackageName"]}"' in development.group(1),
        "Android native flavor mismatch",
    )
    xcode = (app / "ios/Runner.xcodeproj/project.pbxproj").read_text()
    require(f'PRODUCT_BUNDLE_IDENTIFIER = {dev["iosBundleId"]};' in xcode, "iOS native ID missing")
    require(f'P24_FUNCTIONS_REGION={dev["functionsRegion"]}' in region, "Functions region mismatch")
    print(f"Development mapping valid: {client['clientId']} -> {project}")


if __name__ == "__main__":
    validate(Path(__file__).resolve().parents[1])
