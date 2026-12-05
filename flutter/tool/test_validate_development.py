import contextlib
import io
import json
import shutil
import tempfile
import unittest
from pathlib import Path

from validate_development import validate


class DevelopmentMappingTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.workspace = Path(self.temp.name) / "flutter"
        source = Path(__file__).resolve().parents[1]
        project = json.loads((source / "config/clients/p24.json").read_text())["environments"]["development"]["firebaseProjectId"]
        files = [
            "config/clients/p24.json",
            "apps/p24/android/app/src/development/google-services.json",
            "apps/p24/android/app/flavorizr.gradle.kts",
            "apps/p24/ios/config/development/GoogleService-Info.plist",
            "apps/p24/ios/Runner.xcodeproj/project.pbxproj",
            "apps/p24/lib/firebase_options_development.dart",
            "../firebase/.firebaserc",
            "../firebase/firebase.json",
            f"../firebase/functions/.env.{project}",
        ]
        for name in files:
            target = self.workspace / name
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source / name, target)

    def test_configured_mapping_passes(self):
        with contextlib.redirect_stdout(io.StringIO()):
            validate(self.workspace)

    def test_rejects_android_configuration_from_another_project(self):
        path = self.workspace / "apps/p24/android/app/src/development/google-services.json"
        data = json.loads(path.read_text())
        data["project_info"]["project_id"] = "another-client"
        path.write_text(json.dumps(data))
        with self.assertRaisesRegex(ValueError, "Android project mismatch"):
            validate(self.workspace)

    def test_rejects_missing_firestore_region(self):
        path = self.workspace.parent / "firebase/firebase.json"
        data = json.loads(path.read_text())
        del data["firestore"]["location"]
        path.write_text(json.dumps(data))
        with self.assertRaisesRegex(ValueError, "Firestore region must be explicit"):
            validate(self.workspace)

    def test_rejects_project_number_mismatch(self):
        path = self.workspace / "apps/p24/android/app/src/development/google-services.json"
        data = json.loads(path.read_text())
        data["project_info"]["project_number"] = "0000000000000"
        path.write_text(json.dumps(data))
        with self.assertRaisesRegex(ValueError, "Android project number mismatch"):
            validate(self.workspace)

    def test_rejects_dart_options_from_another_app(self):
        android_path = self.workspace / "apps/p24/android/app/src/development/google-services.json"
        app_id = json.loads(android_path.read_text())["client"][0]["client_info"]["mobilesdk_app_id"]
        path = self.workspace / "apps/p24/lib/firebase_options_development.dart"
        path.write_text(path.read_text().replace(app_id, "android:wrong-client"))
        with self.assertRaisesRegex(ValueError, "Dart/native Firebase app ID mismatch"):
            validate(self.workspace)


if __name__ == "__main__":
    unittest.main()
