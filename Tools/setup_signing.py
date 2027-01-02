#!/usr/bin/env python3
"""Create an ignored signing configuration without changing the Xcode project."""
import argparse
import json
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
TEAM = re.compile(r"[A-Z0-9]{10}")
BUNDLE = re.compile(r"[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+")


def signing_values(team, app_id, widget_id=None):
    if not TEAM.fullmatch(team):
        raise ValueError("Expected the 10-character Apple developer Team ID.")
    if not BUNDLE.fullmatch(app_id):
        raise ValueError("Expected a valid reverse-DNS app bundle identifier.")
    widget_id = widget_id or app_id + ".widget"
    if not BUNDLE.fullmatch(widget_id) or not widget_id.startswith(app_id + "."):
        raise ValueError("The widget bundle identifier must start with the app ID followed by a dot.")
    return team, app_id, widget_id[len(app_id):]


def read_settings(project, target, configuration):
    command = ["xcodebuild", "-project", str(project), "-target", target,
               "-configuration", configuration, "-sdk", "iphoneos",
               "-showBuildSettings", "-json"]
    result = subprocess.run(command, capture_output=True, text=True, timeout=120, check=True)
    settings = json.loads(result.stdout)
    matches = [item["buildSettings"] for item in settings if item.get("target") == target]
    if len(matches) != 1:
        raise ValueError(f"Could not uniquely resolve {target} / {configuration}.")
    return matches[0]


def import_project(project):
    if not project.is_dir() or not (project / "project.pbxproj").is_file():
        raise ValueError("Provide the path to the working NightWorld.xcodeproj directory.")
    targets = ("NightWorld", "NightWorldWidgets")
    configurations = ("Debug", "Release")
    settings = {(target, mode): read_settings(project, target, mode)
                for target in targets for mode in configurations}
    teams = {item.get("DEVELOPMENT_TEAM", "").strip() for item in settings.values()}
    teams.discard("")
    if len(teams) != 1:
        raise ValueError("Could not find one consistent signing team. Use manual setup instead.")
    ids = {}
    for target in targets:
        found = {settings[(target, mode)].get("PRODUCT_BUNDLE_IDENTIFIER", "").strip()
                 for mode in configurations}
        if len(found) != 1 or "" in found:
            raise ValueError(f"Inconsistent or missing {target} bundle IDs; use manual setup.")
        ids[target] = found.pop()
    return signing_values(teams.pop(), ids[targets[0]], ids[targets[1]])


def write_config(destination, values):
    team, app_id, suffix = values
    destination.parent.mkdir(parents=True, exist_ok=True)
    # Exclusive creation: never overwrite a developer's existing configuration.
    with destination.open("x", encoding="utf-8") as file:
        file.write("// Local developer settings. Git-ignored.\n"
                   f"DEVELOPMENT_TEAM = {team}\n"
                   f"NIGHTWORLD_BUNDLE_ID = {app_id}\n"
                   f"NIGHTWORLD_WIDGET_SUFFIX = {suffix}\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--from-project", type=Path, help="Path to your working older .xcodeproj")
    group.add_argument("--team", help="Your 10-character Apple Team ID")
    parser.add_argument("--bundle-id", help="Existing or new app bundle ID (manual setup)")
    parser.add_argument("--widget-id", help="Existing widget bundle ID if it is not app ID + .widget")
    args = parser.parse_args()
    destination = ROOT / "Config/Signing.xcconfig"
    try:
        if destination.exists():
            raise FileExistsError("Config/Signing.xcconfig already exists; edit it yourself if needed.")
        if args.from_project:
            if args.bundle_id or args.widget_id:
                parser.error("Do not combine --from-project with manual bundle IDs.")
            values = import_project(args.from_project.expanduser().resolve())
        else:
            if not args.bundle_id:
                parser.error("--team requires --bundle-id.")
            values = signing_values(args.team, args.bundle_id, args.widget_id)
        write_config(destination, values)
        print("Created Config/Signing.xcconfig. Keep it local and use it for future upgrades.")
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        print(f"Signing setup failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
