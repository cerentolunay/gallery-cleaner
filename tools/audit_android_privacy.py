"""Read-only ENG-27 manifest, backup XML and optional fixture-log marker audit.

Usage: python tools/audit_android_privacy.py --manifest PATH --backup-rules PATH
       --data-rules PATH --variant release|debug [--logcat-stdin]

The caller must restrict stdin to its own synthetic test app's package UID before
using --logcat-stdin. This script never runs ADB, accesses the network, changes
permissions, or writes/deletes files. Output contains fixed boolean/count fields
only, including on invalid input; it never prints an exception or an input line.
Counts are marker occurrences, except sensitiveLineCount, which counts lines.
This static policy/log-marker check is NOT OS backup/restore or network evidence.
"""

import argparse
import json
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET


_ANDROID = "{http://schemas.android.com/apk/res/android}"
_DIRECTORY = "gallery_cleaner_database"
_FORBIDDEN = {
    "android.permission.MANAGE_EXTERNAL_STORAGE",
    "android.permission.MANAGE_MEDIA",
    "android.permission.WRITE_EXTERNAL_STORAGE",
}
_LOG_MARKERS = {
    "mediaUriCount": re.compile(r"\bcontent://(?:\d+@)?media\b", re.IGNORECASE),
    "mediaPathCount": re.compile(r"/(?:DCIM|Pictures)/", re.IGNORECASE),
    "databaseMarkerCount": re.compile(
        r"\bgallery_cleaner\.sqlite(?:-(?:wal|shm|journal))?\b", re.IGNORECASE
    ),
    "syntheticCanaryCount": re.compile(
        r"\bENG27_SYNTHETIC_[A-Z0-9_]*CANARY\b|/synthetic/eng27-path-canary\.png",
        re.IGNORECASE,
    ),
    "fixtureIdCount": re.compile(r"(?<!\d)90000[1-3](?!\d)"),
}


class _PrivateArgumentParser(argparse.ArgumentParser):
    def error(self, message):
        # argparse's default diagnostic may echo caller-provided paths/content.
        raise ValueError("invalidArguments")


def _empty_report():
    return {
        "readOnly": True,
        "inputsValid": False,
        "releaseVariant": False,
        "manifestPolicyPassed": False,
        "forbiddenPermissionCount": 0,
        "internetPermissionCount": 0,
        "backupRulesLinked": False,
        "dataRulesLinked": False,
        "legacyDirectoryExcluded": False,
        "cloudDirectoryExcluded": False,
        "deviceTransferDirectoryExcluded": False,
        "logcatChecked": False,
        "logLineCount": 0,
        "sensitiveLineCount": 0,
        **{name: 0 for name in _LOG_MARKERS},
        "passed": False,
    }


def _directory_excluded(section):
    return any(
        rule.get("domain") == "file"
        and rule.get("path") in (_DIRECTORY, _DIRECTORY + "/")
        for rule in section.findall("exclude")
    )


def _section_excluded(root, name):
    sections = root.findall(name)
    return len(sections) == 1 and _directory_excluded(sections[0])


def _audit(args, stdin, report):
    manifest = ET.parse(args.manifest).getroot()
    backup = ET.parse(args.backup_rules).getroot()
    data = ET.parse(args.data_rules).getroot()
    if (
        manifest.tag != "manifest"
        or backup.tag != "full-backup-content"
        or data.tag != "data-extraction-rules"
    ):
        raise ValueError("invalidXmlRoot")

    applications = manifest.findall("application")
    if len(applications) != 1:
        raise ValueError("invalidApplicationCount")
    permissions = []
    for child in manifest:
        if re.fullmatch(r"uses-permission(?:-sdk-\d+)?", child.tag):
            permission = child.get(_ANDROID + "name")
            if not permission:
                raise ValueError("invalidPermission")
            permissions.append(permission)

    report["inputsValid"] = True
    report["releaseVariant"] = args.variant == "release"
    report["forbiddenPermissionCount"] = sum(
        permission in _FORBIDDEN for permission in permissions
    )
    report["internetPermissionCount"] = permissions.count("android.permission.INTERNET")
    report["manifestPolicyPassed"] = report["forbiddenPermissionCount"] == 0 and (
        not report["releaseVariant"] or report["internetPermissionCount"] == 0
    )
    application = applications[0]
    report["backupRulesLinked"] = application.get(_ANDROID + "fullBackupContent") == (
        "@xml/" + Path(args.backup_rules).stem
    )
    report["dataRulesLinked"] = application.get(_ANDROID + "dataExtractionRules") == (
        "@xml/" + Path(args.data_rules).stem
    )
    report["legacyDirectoryExcluded"] = _directory_excluded(backup)
    report["cloudDirectoryExcluded"] = _section_excluded(data, "cloud-backup")
    report["deviceTransferDirectoryExcluded"] = _section_excluded(data, "device-transfer")

    if args.logcat_stdin:
        report["logcatChecked"] = True
        for line in stdin:
            report["logLineCount"] += 1
            sensitive = False
            for name, pattern in _LOG_MARKERS.items():
                count = sum(1 for _ in pattern.finditer(line))
                report[name] += count
                sensitive = sensitive or count > 0
            report["sensitiveLineCount"] += int(sensitive)

    report["passed"] = all(
        report[name]
        for name in (
            "manifestPolicyPassed",
            "backupRulesLinked",
            "dataRulesLinked",
            "legacyDirectoryExcluded",
            "cloudDirectoryExcluded",
            "deviceTransferDirectoryExcluded",
        )
    ) and report["sensitiveLineCount"] == 0


def main(argv=None, stdin=None):
    report = _empty_report()
    try:
        # No textual help/error path: even rejected arguments yield private JSON.
        parser = _PrivateArgumentParser(add_help=False)
        parser.add_argument("--manifest", required=True)
        parser.add_argument("--backup-rules", required=True)
        parser.add_argument("--data-rules", required=True)
        parser.add_argument("--variant", required=True, choices=("release", "debug"))
        parser.add_argument("--logcat-stdin", action="store_true")
        args = parser.parse_args(argv)
        _audit(args, sys.stdin if stdin is None else stdin, report)
    except (OSError, ValueError, ET.ParseError):
        # XML, decoding and I/O exceptions may contain paths or sensitive input.
        report["inputsValid"] = False
        report["passed"] = False
    print(json.dumps(report, sort_keys=True))
    return 0 if report["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
