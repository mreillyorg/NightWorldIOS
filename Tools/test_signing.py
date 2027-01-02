import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import subprocess

import setup_signing as signing


class SigningTests(unittest.TestCase):
    def test_validate_and_preserve_custom_widget_suffix(self):
        self.assertEqual(signing.signing_values("ABCD123456", "org.example.nightworld",
                                                "org.example.nightworld.extension"),
                         ("ABCD123456", "org.example.nightworld", ".extension"))
        with self.assertRaises(ValueError):
            signing.signing_values("ABCD123456", "org.example.nightworld", "org.other.widget")
        with self.assertRaises(ValueError):
            signing.signing_values("bad", "org.example.nightworld")
        with self.assertRaises(ValueError):
            signing.signing_values("ABCD123456", "org.example.nightworld\nINJECT")

    def test_config_is_never_overwritten(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "Config/Signing.xcconfig"
            signing.write_config(path, signing.signing_values("ABCD123456", "org.example.nightworld"))
            original = path.read_bytes()
            self.assertIn(b"DEVELOPMENT_TEAM = ABCD123456", original)
            with self.assertRaises(FileExistsError):
                signing.write_config(path, signing.signing_values("EFGH123456", "org.other.app"))
            self.assertEqual(original, path.read_bytes())

    def test_import_resolved_xcode_settings(self):
        with tempfile.TemporaryDirectory() as directory:
            project = Path(directory) / "NightWorld.xcodeproj"
            project.mkdir()
            (project / "project.pbxproj").touch()

            def fake_run(command, **kwargs):
                target = command[command.index("-target") + 1]
                bundle_id = "org.example.nightworld" + (".customwidget" if target.endswith("Widgets") else "")
                response = [{"target": target, "buildSettings":
                             {"PRODUCT_BUNDLE_IDENTIFIER": bundle_id, "DEVELOPMENT_TEAM": "ABCD123456"}}]
                return subprocess.CompletedProcess(command, 0, json.dumps(response), "")

            with patch("setup_signing.subprocess.run", side_effect=fake_run) as run:
                self.assertEqual(signing.import_project(project),
                                 ("ABCD123456", "org.example.nightworld", ".customwidget"))
                self.assertEqual(run.call_count, 4)

            def inconsistent(project, target, configuration):
                return {"PRODUCT_BUNDLE_IDENTIFIER":
                            "org.example.nightworld" + (".widget" if target.endswith("Widgets") else ""),
                        "DEVELOPMENT_TEAM": "ABCD123456" if configuration == "Debug" else "EFGH123456"}
            with patch("setup_signing.read_settings", side_effect=inconsistent):
                with self.assertRaises(ValueError):
                    signing.import_project(project)


if __name__ == "__main__":
    unittest.main()
