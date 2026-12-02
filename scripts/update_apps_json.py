#!/usr/bin/env python3
"""Update SideStore / AltStore source feed (apps.json) after building an iOS .ipa."""

import argparse
import datetime
import json
import os
import sys

BUNDLE_ID = "vn.truongsa.commander"
REPO_OWNER = "Nguyen-Thong-Dev"
REPO_NAME = "TruongSaCommander-Godot"
MIN_OS_VERSION = "16.0"
MAX_VERSION_HISTORY = 20


def main() -> int:
    parser = argparse.ArgumentParser(description="Update apps.json for SideStore.")
    parser.add_argument("--apps-json", default="apps.json", help="Path to apps.json")
    parser.add_argument("--tag", required=True, help="Release tag, e.g. v0.1.0")
    parser.add_argument("--version", required=True, help="App semantic version, e.g. 0.1.0")
    parser.add_argument("--ipa", required=True, help="Path to built .ipa file")
    parser.add_argument(
        "--notes",
        default="",
        help="Optional release notes shown in SideStore",
    )
    args = parser.parse_args()

    if not os.path.isfile(args.ipa):
        print(f"ERROR: IPA file not found: {args.ipa}", file=sys.stderr)
        return 1

    ipa_size = os.path.getsize(args.ipa)
    if ipa_size <= 0:
        print(f"ERROR: IPA file is empty: {args.ipa}", file=sys.stderr)
        return 1

    ipa_filename = os.path.basename(args.ipa)
    download_url = (
        f"https://github.com/{REPO_OWNER}/{REPO_NAME}/releases/download/"
        f"{args.tag}/{ipa_filename}"
    )
    iso_date = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    description = args.notes.strip() or (
        f"Bản dựng tự động {args.tag} (Godot 4.7.2 Native Metal iOS — Jolt Physics)."
    )

    with open(args.apps_json, "r", encoding="utf-8") as f:
        data = json.load(f)

    apps = data.get("apps", [])
    target_app = None
    for app in apps:
        if app.get("bundleIdentifier") == BUNDLE_ID:
            target_app = app
            break

    if target_app is None:
        print(f"ERROR: bundleIdentifier '{BUNDLE_ID}' not found in {args.apps_json}", file=sys.stderr)
        return 1

    new_entry = {
        "version": args.version,
        "date": iso_date,
        "localizedDescription": description,
        "downloadURL": download_url,
        "size": ipa_size,
        "minOSVersion": MIN_OS_VERSION,
    }

    existing_versions = target_app.get("versions", [])
    filtered = [
        v for v in existing_versions
        if v.get("version") != args.version and int(v.get("size", 0)) > 0
    ]
    target_app["versions"] = [new_entry] + filtered[: MAX_VERSION_HISTORY - 1]

    # Keep top-level fields synced for compatibility with all SideStore/AltStore versions
    target_app["version"] = args.version
    target_app["versionDate"] = iso_date
    target_app["versionDescription"] = description
    target_app["downloadURL"] = download_url
    target_app["size"] = ipa_size

    with open(args.apps_json, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write("\n")

    print(
        f"Updated {args.apps_json}: version={args.version}, size={ipa_size} bytes "
        f"({ipa_size / (1024 * 1024):.2f} MB), url={download_url}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
