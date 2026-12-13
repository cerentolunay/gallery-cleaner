"""Synthetic XML/log fixtures only; no device, real media, network or ADB."""

from contextlib import redirect_stderr, redirect_stdout
import io
import json
from pathlib import Path
import tempfile
import unittest

from tools.audit_android_privacy import main


_EXCLUDE = '<exclude domain="file" path="gallery_cleaner_database" />'
_MANIFEST = """<manifest xmlns:android="http://schemas.android.com/apk/res/android">
{permissions}
<application android:fullBackupContent="@xml/backup_rules"
android:dataExtractionRules="@xml/data_extraction_rules" />
</manifest>"""
_BACKUP = "<full-backup-content>" + _EXCLUDE + "</full-backup-content>"
_DATA = (
    "<data-extraction-rules><cloud-backup>" + _EXCLUDE + "</cloud-backup>"
    "<device-transfer>" + _EXCLUDE + "</device-transfer></data-extraction-rules>"
)


class AndroidPrivacyAuditTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix="eng27-audit-")
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        self.manifest = root / "AndroidManifest.xml"
        self.backup = root / "backup_rules.xml"
        self.data = root / "data_extraction_rules.xml"
        self.manifest.write_text(_MANIFEST.format(permissions=""), encoding="utf-8")
        self.backup.write_text(_BACKUP, encoding="utf-8")
        self.data.write_text(_DATA, encoding="utf-8")

    def audit(self, variant="release", logs=None, argv=None):
        if argv is None:
            argv = [
                "--manifest", str(self.manifest),
                "--backup-rules", str(self.backup),
                "--data-rules", str(self.data),
                "--variant", variant,
            ]
            if logs is not None:
                argv.append("--logcat-stdin")
        output, errors = io.StringIO(), io.StringIO()
        with redirect_stdout(output), redirect_stderr(errors):
            code = main(argv, stdin=io.StringIO(logs or ""))
        self.assertEqual(errors.getvalue(), "")
        report = json.loads(output.getvalue())
        self.assertTrue(all(type(value) in (bool, int) for value in report.values()))
        self.assertTrue(report["readOnly"])
        return code, report, output.getvalue()

    def test_complete_release_policy_passes_without_reading_stdin(self):
        code, report, _ = self.audit()
        self.assertEqual(code, 0)
        self.assertTrue(report["passed"])
        self.assertTrue(report["inputsValid"])
        self.assertTrue(report["releaseVariant"])
        self.assertFalse(report["logcatChecked"])

    def test_forbidden_permission_elements_fail_in_both_variants(self):
        for permission in (
            "MANAGE_EXTERNAL_STORAGE", "MANAGE_MEDIA", "WRITE_EXTERNAL_STORAGE"
        ):
            for variant in ("release", "debug"):
                with self.subTest(permission=permission, variant=variant):
                    element = (
                        '<uses-permission-sdk-23 android:name="android.permission.'
                        + permission + '" />'
                    )
                    self.manifest.write_text(
                        _MANIFEST.format(permissions=element), encoding="utf-8"
                    )
                    code, report, _ = self.audit(variant)
                    self.assertEqual(code, 1)
                    self.assertEqual(report["forbiddenPermissionCount"], 1)
                    self.assertFalse(report["manifestPolicyPassed"])

    def test_release_rejects_internet_while_debug_allows_development_network(self):
        self.manifest.write_text(
            _MANIFEST.format(
                permissions="<uses-permission android:name='android.permission.INTERNET'/>"
            ),
            encoding="utf-8",
        )
        for variant, expected in (("release", 1), ("debug", 0)):
            with self.subTest(variant=variant):
                code, report, _ = self.audit(variant)
                self.assertEqual(code, expected)
                self.assertEqual(report["internetPermissionCount"], 1)
                self.assertEqual(report["manifestPolicyPassed"], variant == "debug")

    def test_whole_directory_required_for_legacy_cloud_and_device_transfer(self):
        sidecars_only = "".join(
            '<exclude domain="file" path="gallery_cleaner_database/gallery_cleaner.sqlite'
            + suffix + '" />'
            for suffix in ("", "-wal", "-shm", "-journal")
        )
        cases = (
            (_BACKUP.replace(_EXCLUDE, sidecars_only), _DATA, "legacyDirectoryExcluded"),
            (_BACKUP, _DATA.replace(_EXCLUDE, sidecars_only, 1), "cloudDirectoryExcluded"),
            (_BACKUP, _DATA.replace("<device-transfer>" + _EXCLUDE
                                   + "</device-transfer>", ""),
             "deviceTransferDirectoryExcluded"),
        )
        for backup, data, failed_field in cases:
            with self.subTest(failed_field=failed_field):
                self.backup.write_text(backup, encoding="utf-8")
                self.data.write_text(data, encoding="utf-8")
                code, report, _ = self.audit()
                self.assertEqual(code, 1)
                self.assertFalse(report[failed_field])

    def test_application_must_link_both_supplied_backup_resources(self):
        for attribute, field in (
            ("fullBackupContent", "backupRulesLinked"),
            ("dataExtractionRules", "dataRulesLinked"),
        ):
            with self.subTest(attribute=attribute):
                manifest = _MANIFEST.format(permissions="")
                manifest = manifest.replace("android:" + attribute, "android:wrongAttribute")
                self.manifest.write_text(manifest, encoding="utf-8")
                code, report, _ = self.audit()
                self.assertEqual(code, 1)
                self.assertFalse(report[field])

    def test_xml_comments_are_not_permission_declarations(self):
        self.manifest.write_text(
            _MANIFEST.format(permissions="""<!--
            <uses-permission android:name="android.permission.INTERNET" />
            <uses-permission android:name="android.permission.MANAGE_MEDIA" />
            -->"""),
            encoding="utf-8",
        )
        code, report, _ = self.audit()
        self.assertEqual(code, 0)
        self.assertEqual(report["internetPermissionCount"], 0)
        self.assertEqual(report["forbiddenPermissionCount"], 0)

    def test_log_counts_detect_markers_without_leaking_raw_input(self):
        logs = "\n".join((
            "synthetic harmless line",
            "content://media/external/images/media/900001",
            "/storage/emulated/0/DCIM/secret.png /Pictures/fixture.png",
            "gallery_cleaner.sqlite gallery_cleaner.sqlite-wal gallery_cleaner.sqlite-shm",
            "ENG27_SYNTHETIC_MEDIA_ID_CANARY ENG27_SYNTHETIC_DATABASE_ROW_CANARY "
            "ENG27_SYNTHETIC_NATIVE_STACK_CANARY /synthetic/eng27-path-canary.png",
            "900002 900003 1900001 9000019",
        ))
        code, report, output = self.audit(logs=logs)
        self.assertEqual(code, 1)
        self.assertTrue(report["logcatChecked"])
        for name, count in (
            ("logLineCount", 6), ("sensitiveLineCount", 5), ("mediaUriCount", 1),
            ("mediaPathCount", 2), ("databaseMarkerCount", 3),
            ("syntheticCanaryCount", 4), ("fixtureIdCount", 3),
        ):
            self.assertEqual(report[name], count, name)
        for marker in (
            "content://", "900001", "900002", "900003", "/storage/", "/Pictures/",
            "gallery_cleaner.sqlite", "ENG27_SYNTHETIC", "eng27-path-canary",
        ):
            self.assertNotIn(marker, output)
        clean_code, clean_report, _ = self.audit(logs="synthetic harmless line\n")
        self.assertEqual(clean_code, 0)
        self.assertEqual(clean_report["sensitiveLineCount"], 0)

    def test_malformed_missing_xml_and_invalid_arguments_fail_closed_privately(self):
        for content in ("<manifest>private-input", "<wrong-root />"):
            with self.subTest(content=content):
                self.manifest.write_text(content, encoding="utf-8")
                code, report, output = self.audit()
                self.assertEqual(code, 1)
                self.assertFalse(report["inputsValid"])
                self.assertNotIn("private-input", output)
                self.assertNotIn(str(self.manifest), output)
        self.manifest.unlink()
        code, report, output = self.audit()
        self.assertEqual(code, 1)
        self.assertFalse(report["inputsValid"])
        self.assertNotIn(str(self.manifest), output)
        code, report, output = self.audit(argv=["--manifest", "private-path"])
        self.assertEqual(code, 1)
        self.assertFalse(report["inputsValid"])
        self.assertNotIn("private-path", output)


if __name__ == "__main__":
    unittest.main()
