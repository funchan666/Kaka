"""Resolve the App Store profile for the distribution identity installed by Codemagic."""

import base64
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import sys
import tempfile
from datetime import datetime, timezone
from uuid import UUID


TEAM = "UY247RZPN2"
BUNDLE = "io.vavastudios.cyhpher"
PROFILE_TYPE = "IOS_APP_STORE"


def apple(group, action, *args):
    result = subprocess.run(
        ["app-store-connect", group, action, *args, "--json"], stdout=subprocess.PIPE
    )
    if result.returncode:
        sys.exit(f"Apple {group} {action} failed. Check Vava integration access to Certificates, Identifiers & Profiles.")
    try:
        response = json.loads(result.stdout)
    except ValueError:
        sys.exit(f"Unexpected response from Apple {group} {action}.")
    return response.get("data", response) if isinstance(response, dict) else response


def signing_identity():
    listing = subprocess.check_output(["security", "find-identity", "-v", "-p", "codesigning"], text=True)
    matches = re.findall(r'([0-9A-Fa-f]{40})\s+"Apple Distribution: [^"]+ \(' + TEAM + r'\)"', listing)
    if len(matches) != 1:
        sys.exit(f"Expected one valid Vava Apple Distribution identity for team {TEAM}.")
    return matches[0].lower()


def fingerprint(certificate):
    # Match the certificate identifier reported by macOS security find-identity.
    return hashlib.sha1(certificate, usedforsecurity=False).hexdigest()


def verified_profile(resource, identity):
    attrs = resource["attributes"]
    if attrs["profileType"] != PROFILE_TYPE or attrs["profileState"] != "ACTIVE":
        return None
    if not attrs.get("profileContent"):
        attrs = apple("profiles", "get", resource["id"])["attributes"]
    content = base64.b64decode(attrs["profileContent"])
    with tempfile.NamedTemporaryFile() as source:
        source.write(content)
        source.flush()
        profile = plistlib.loads(subprocess.check_output(["security", "cms", "-D", "-i", source.name]))
    ent = profile["Entitlements"]
    valid = (
        profile["TeamIdentifier"] == [TEAM]
        and ent.get("application-identifier") == f"{TEAM}.{BUNDLE}"
        and ent.get("aps-environment") == "production"
        and "Default" in ent.get("com.apple.developer.applesignin", [])
        and not ent.get("get-task-allow")
        and not profile.get("ProvisionedDevices")
        and not profile.get("ProvisionsAllDevices")
        and profile["ExpirationDate"].replace(tzinfo=timezone.utc) > datetime.now(timezone.utc)
        and any(fingerprint(cert) == identity for cert in profile["DeveloperCertificates"])
    )
    if not valid:
        print(f"Skipping incompatible profile {profile['UUID']} (APNs: {ent.get('aps-environment', 'missing')}).",
              file=sys.stderr)
        return None
    return str(UUID(profile["UUID"])).upper(), content


def resolve(bundle_id, identity):
    profiles = apple("bundle-ids", "profiles", "--bundle-ids", bundle_id, "--type", PROFILE_TYPE, "--state", "ACTIVE")
    for resource in sorted(profiles, key=lambda p: p["attributes"]["expirationDate"], reverse=True):
        match = verified_profile(resource, identity)
        if match:
            return match

    capabilities = apple("bundle-ids", "capabilities", bundle_id)
    missing = {"PUSH_NOTIFICATIONS", "APPLE_ID_AUTH"} - {c["attributes"]["capabilityType"] for c in capabilities}
    if missing:
        sys.exit(f"Apple does not report {', '.join(sorted(missing))} for {BUNDLE} in the Vava integration.")
    certificates = apple("certificates", "list", "--profile-type", PROFILE_TYPE)
    ids = [c["id"] for c in certificates
           if fingerprint(base64.b64decode(c["attributes"]["certificateContent"])) == identity]
    if len(ids) != 1:
        sys.exit("The installed Vava distribution certificate does not match an Apple certificate.")
    print("Creating a Vava App Store profile with the existing distribution certificate.", file=sys.stderr)
    created = apple("profiles", "create", bundle_id, "--certificate-ids", ids[0], "--type", PROFILE_TYPE,
                    "--name", f"Vava App Store {os.environ['CM_BUILD_ID']}")
    match = verified_profile(created, identity)
    if not match:
        sys.exit("New Apple profile did not pass Vava signing checks. Archive stopped.")
    return match


def main():
    if os.environ["BUNDLE_ID"] != BUNDLE or os.environ["APP_STORE_APPLE_ID"] != "6854063258":
        sys.exit("Unexpected Vava app configuration.")
    bundles = apple("bundle-ids", "list", "--bundle-id-identifier", BUNDLE, "--strict-match-identifier")
    if len(bundles) != 1 or bundles[0]["attributes"]["identifier"] != BUNDLE:
        sys.exit(f"Expected one exact match for {BUNDLE} in the Vava integration.")
    uuid, content = resolve(bundles[0]["id"], signing_identity())
    directory = Path.home() / "Library/Developer/Xcode/UserData/Provisioning Profiles"
    directory.mkdir(parents=True, exist_ok=True)
    (directory / f"{uuid}.mobileprovision").write_bytes(content)
    print(f"Verified {BUNDLE} profile {uuid}, production APNs and Sign in with Apple.", file=sys.stderr)
    print(uuid)


if __name__ == "__main__":
    main()
