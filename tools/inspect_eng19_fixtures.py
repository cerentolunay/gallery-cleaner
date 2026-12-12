"""Read only the pinned ENG-19 fixture refs; output counts, never media identifiers."""
import argparse
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--serial", required=True)
    parser.add_argument("--adb")
    args = parser.parse_args()
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    adb = args.adb or (str(Path(sdk) / "platform-tools" / ("adb.exe" if os.name == "nt" else "adb")) if sdk else shutil.which("adb"))
    if not adb:
        raise ValueError("adbUnavailable")

    def run(*command):
        return subprocess.run([adb, "-s", args.serial, *command], capture_output=True, timeout=30)

    result = run("exec-out", "run-as", "test.gallerycleaner.gallery_cleaner", "cat", "no_backup/eng19-fixtures.json")
    if result.returncode or b"No such file" in result.stdout + result.stderr:
        raise ValueError("catalogUnavailable")
    catalog = json.loads(result.stdout)
    if not isinstance(catalog, dict):
        raise ValueError("invalidPinnedCatalog")
    refs = catalog["refs"]
    if not isinstance(refs, list) or len(refs) != 100 or any(
        not isinstance(ref, dict) or
        ref.get("platform") != "android" or ref.get("volume") != "external_primary"
        or not isinstance(ref.get("nativeId"), str) or not re.fullmatch(r"[1-9][0-9]{0,18}", ref["nativeId"])
        or int(ref["nativeId"]) > 9223372036854775807 for ref in refs
    ):
        raise ValueError("invalidPinnedCatalog")
    ids = [ref["nativeId"] for ref in refs]
    if len(set(ids)) != 100:
        raise ValueError("duplicatePinnedRefs")
    # Numeric allowlist only; values never leave the private subprocess arguments.
    selection = "_id IN (" + ",".join(ids) + ")"
    report = {"readOnly": True, "identity": "adbShell", "pinnedCount": 100, "collections": {}}
    for collection in ["images/media", "file"]:
        result = run("shell", "content", "query", "--uri", "content://media/external_primary/" + collection,
                     "--projection", "is_trashed", "--where", shlex.quote(selection),
                     "--extra", shlex.quote(r"android\:query-arg-match-trashed:i:1"))
        raw = (result.stdout + result.stderr).decode(errors="replace")
        values = re.findall(r"is_trashed=(0|1)\b", raw)
        succeeded = (result.returncode == 0 and (bool(values) or "No result found" in raw)
                     and "[ERROR]" not in raw and "Error while accessing provider" not in raw)
        report["collections"][collection] = {
            "querySucceeded": succeeded, "returnedRows": len(values),
            "trashed": values.count("1"), "notTrashed": values.count("0"),
        }
    print(json.dumps(report))
    return 0 if all(value["querySucceeded"] for value in report["collections"].values()) else 1


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError):
        # Provider errors can contain URIs. Never print the exception or raw output.
        print(json.dumps({"readOnly": True, "diagnosticUnavailable": True}))
        raise SystemExit(1)
