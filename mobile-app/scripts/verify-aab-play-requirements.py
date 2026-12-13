"""Assert two Google Play requirements from the BUILT Android App Bundle (F204 gaps 1 and 2).

Python port (F333, Sprint 85) of verify-aab-play-requirements.ps1.

Reads base/manifest/AndroidManifest.xml from the .aab itself (the artifact, not gradle config) and fails
(exit 1) if:
  - targetSdkVersion is below --min-target-sdk (default 36), or is not declared, or
  - the permission com.google.android.gms.permission.AD_ID is present (the app declares "no advertising
    ID" in Play Console Data safety; a transitive ads dependency would make that answer false), or
  - android.permission.INTERNET is not found: then the permission list was not read and the AD_ID answer
    would rest on nothing (PR #490 7.7.1), or
  - the bundle requests a Google Play restricted permission (RESTRICTED_GROUPS, F367 Sprint 87), or
  - the bundle declares an accessibility service (a <service> whose android:permission is
    android.permission.BIND_ACCESSIBILITY_SERVICE; F367 Sprint 87). Each FAIL names the permission found.

Why a built-in protobuf reader: inside an AAB the manifest is Android resource XML encoded as PROTOBUF
(aapt2 XmlNode), so a text regex cannot read an integer attribute. The decoder reads only the messages it
needs, with the standard library alone: XmlNode(1 element) -> XmlElement(3 name, 4 attribute, 5 child) ->
XmlAttribute(2 name, 3 value, 6 compiled_item) -> Item(7 prim) -> Primitive(6 int_decimal, 7 int_hex).
The decoder is proven against the real bundle by --self-test and by the unit tests.

What this does NOT catch (F367): a restricted permission whose name is not in RESTRICTED_GROUPS (the list is
the record; a new Play restriction needs a new entry); a restriction that depends on a Play declaration rather
than a manifest entry (the script reads the manifest only); a permission added at runtime or by a dependency
manifest merged in a way the bundle does not record; the ACCESS_LOCAL_NETWORK and contacts groups are
policy-wording matches with names from developer.android.com (see the comments there).

Android-only by nature (Play requirements). The Windows MSIX equivalent is --release-self-test and
test/policy/msix_config_test.dart (ADR-0042 declared exception). The script itself runs on any OS that
has Python 3.

Usage:
    python verify-aab-play-requirements.py --aab-path PATH [--min-target-sdk 36]
    python verify-aab-play-requirements.py --self-test [--aab-path PATH]

--self-test runs the check against the real bundle (--aab-path, default: the newest
mobile-app/dist/**/app-prod-release.aab; FAILS if none exists) and against crafted manifests that must
fail each rule. Exit 0 only if every expectation holds.

Exit codes:
    0  the bundle meets the checked requirements (self-test: every expectation held)
    1  a requirement is not met (self-test: an expectation failed or no real bundle was found)
    2  the bundle could not be read, or --aab-path was not given
"""
from __future__ import annotations

import argparse
import re
import sys
import zipfile
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
AD_ID_PERMISSION = "com.google.android.gms.permission.AD_ID"
INTERNET_PERMISSION = "android.permission.INTERNET"
ACCESSIBILITY_PERMISSION = "android.permission.BIND_ACCESSIBILITY_SERVICE"

# Google Play restricted permissions (F367, Sprint 87). Each group names the Play Console page it came from.
# Names were copied from the fetched page; a group marked "unverified" has policy wording on the page but no
# constant names there, so its constants were checked on developer.android.com instead (the names exist there;
# the group-to-policy mapping is not confirmed).
PLAY_SENSITIVE_PAGE = "https://support.google.com/googleplay/android-developer/answer/9888170"
PLAY_SMS_CALL_LOG_PAGE = "https://support.google.com/googleplay/android-developer/answer/10208820"
RESTRICTED_GROUPS = [
    # Page 9888170: "location permissions (for example, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION,
    # ACCESS_BACKGROUND_LOCATION)".
    ("location", PLAY_SENSITIVE_PAGE, [
        "android.permission.ACCESS_FINE_LOCATION",
        "android.permission.ACCESS_COARSE_LOCATION",
        "android.permission.ACCESS_BACKGROUND_LOCATION",
    ]),
    # Page 9888170: "Local Network Permission: Restricted to core app functionality when device pickers are
    # insufficient." The page names no constant. UNVERIFIED mapping; the constant exists on
    # developer.android.com/reference/android/Manifest.permission.
    ("local network (unverified mapping)", PLAY_SENSITIVE_PAGE, [
        "android.permission.ACCESS_LOCAL_NETWORK",
    ]),
    # Page 9888170: "Broad access to users' contacts is now restricted." The page names no constant. UNVERIFIED
    # mapping; the constants exist on developer.android.com/reference/android/Manifest.permission.
    ("contacts (unverified mapping)", PLAY_SENSITIVE_PAGE, [
        "android.permission.READ_CONTACTS",
        "android.permission.WRITE_CONTACTS",
        "android.permission.MANAGE_CONTACTS",
    ]),
    # Page 10208820 "Use of SMS or Call Log permission groups", group SMS (exact names as listed there).
    ("SMS", PLAY_SMS_CALL_LOG_PAGE, [
        "android.permission.READ_SMS",
        "android.permission.RECEIVE_MMS",
        "android.permission.RECEIVE_SMS",
        "android.permission.RECEIVE_WAP_PUSH",
        "android.permission.SEND_SMS",
        "android.permission.WRITE_SMS",
    ]),
    # Page 10208820, group CALL_LOG (exact names as listed there). CALL_PHONE is NOT in it: the page says only
    # "The Dial Intent doesn't require the CALL_PHONE permission" (Sprint 87 7.7.1 M-3, verified 2026-12-12; register
    # q25 = 1, Harold).
    ("call log", PLAY_SMS_CALL_LOG_PAGE, [
        "android.permission.READ_CALL_LOG",
        "android.permission.WRITE_CALL_LOG",
        "android.permission.PROCESS_OUTGOING_CALLS",
    ]),
    # Page 9888170: "may only request the MANAGE_EXTERNAL_STORAGE permission ...", and READ_MEDIA_IMAGES and
    # READ_MEDIA_VIDEO: "may only request the READ_MEDIA_IMAGES and READ_MEDIA_VIDEO permissions ...".
    ("storage and media", PLAY_SENSITIVE_PAGE, [
        "android.permission.MANAGE_EXTERNAL_STORAGE",
        "android.permission.READ_MEDIA_IMAGES",
        "android.permission.READ_MEDIA_VIDEO",
    ]),
    # Page 9888170: "You may not use QUERY_ALL_PACKAGES if your app can operate with a more ..."; the page
    # names the permission as restricted.
    ("installed packages", PLAY_SENSITIVE_PAGE, [
        "android.permission.QUERY_ALL_PACKAGES",
    ]),
    # Page 9888170: "USE_EXACT_ALARM is a restricted permission and apps must only declare this permission ...".
    ("exact alarm", PLAY_SENSITIVE_PAGE, [
        "android.permission.USE_EXACT_ALARM",
    ]),
]
# Requested permissions that do NOT fail the gate but are named in a [WARN] line so a person looks at them.
# SCHEDULE_EXACT_ALARM: page 9888170 offers it as the alternative to USE_EXACT_ALARM, "access must be granted by the
# user" (Sprint 87 7.7.1 M-3; that part of the page was read as a fetch summary, not verbatim; register q25 = 1).
WARN_PERMISSIONS = [
    ("exact alarm (user-granted alternative)", PLAY_SENSITIVE_PAGE, "android.permission.SCHEDULE_EXACT_ALARM"),
]
MANIFEST_ENTRY = "base/manifest/AndroidManifest.xml"
MAX_MANIFEST_BYTES = 32 * 1024 * 1024  # a real manifest is a few KB; this bounds a hostile zip entry


class ProtoError(Exception):
    """The bytes are not the protobuf manifest this reader expects."""


# ---- protobuf wire reader -----------------------------------------------------------------------

def read_varint(data: bytes, pos: int) -> tuple[int, int]:
    """Returns (signed 64-bit value, new position), like PowerShell's [long]."""
    result = 0
    shift = 0
    while True:
        if pos >= len(data):
            raise ProtoError("Truncated protobuf varint.")
        byte = data[pos]
        pos += 1
        result |= (byte & 0x7F) << shift
        if byte & 0x80 == 0:
            break
        shift += 7
        if shift > 63:
            raise ProtoError("Protobuf varint too long.")
    result &= 0xFFFFFFFFFFFFFFFF
    if result >= 1 << 63:
        result -= 1 << 64
    return result, pos


def get_fields(data: bytes, start: int, length: int) -> list[dict]:
    """Fields of one message in [start, start+length): dicts with f (field number), w (wire type),
    v (varint value), s and n (offset and length of a length-delimited field)."""
    fields: list[dict] = []
    pos = start
    end = start + length
    while pos < end:
        tag, pos = read_varint(data, pos)
        number = (tag & 0xFFFFFFFFFFFFFFFF) >> 3
        wire = tag & 7
        field = {"f": number, "w": wire, "v": 0, "s": 0, "n": 0}
        if wire == 0:
            field["v"], pos = read_varint(data, pos)
        elif wire == 1:
            field["s"], field["n"] = pos, 8
            pos += 8
        elif wire == 2:
            size, pos = read_varint(data, pos)
            if size < 0 or size > end - pos:  # checked before use (the original checked after moving)
                raise ProtoError("Protobuf field runs past its message.")
            field["s"], field["n"] = pos, size
            pos += size
        elif wire == 5:
            field["s"], field["n"] = pos, 4
            pos += 4
        else:
            raise ProtoError("Unsupported protobuf wire type %d." % wire)
        if pos > end:
            raise ProtoError("Protobuf field runs past its message.")
        fields.append(field)
    return fields


def _utf8(data: bytes, field: dict) -> str:
    return data[field["s"]:field["s"] + field["n"]].decode("utf-8", errors="replace")


def parse_element(data: bytes, start: int, length: int) -> dict:
    """XmlElement -> {"name", "attrs": {name: {"value", "prim"}}, "children": [element...]}."""
    element = {"name": "", "attrs": {}, "children": []}
    for f in get_fields(data, start, length):
        if f["f"] == 3 and f["w"] == 2:
            element["name"] = _utf8(data, f)
        elif f["f"] == 4 and f["w"] == 2:
            a_name, a_value, a_prim = "", "", None
            for a in get_fields(data, f["s"], f["n"]):
                if a["f"] == 2 and a["w"] == 2:
                    a_name = _utf8(data, a)
                elif a["f"] == 3 and a["w"] == 2:
                    a_value = _utf8(data, a)
                elif a["f"] == 6 and a["w"] == 2:
                    # compiled_item (Item) -> prim (7) -> int_decimal (6) / int_hexadecimal (7)
                    for i in get_fields(data, a["s"], a["n"]):
                        if i["f"] == 7 and i["w"] == 2:
                            for p in get_fields(data, i["s"], i["n"]):
                                if p["f"] in (6, 7) and p["w"] == 0:
                                    a_prim = str(p["v"])
            if a_name:
                element["attrs"][a_name] = {"value": a_value, "prim": a_prim}
        elif f["f"] == 5 and f["w"] == 2:
            # child XmlNode -> element (1)
            for n in get_fields(data, f["s"], f["n"]):
                if n["f"] == 1 and n["w"] == 2:
                    element["children"].append(parse_element(data, n["s"], n["n"]))
    return element


def get_manifest_facts(manifest: bytes) -> dict:
    """Returns {"target_sdk": int or None, "permissions": [names], "service_permissions": [names]} from the
    proto manifest bytes. service_permissions holds the android:permission of each <service> that has one
    (an accessibility service binds with BIND_ACCESSIBILITY_SERVICE; a <service> is not a uses-permission)."""
    root = None
    for n in get_fields(manifest, 0, len(manifest)):
        if n["f"] == 1 and n["w"] == 2:
            root = parse_element(manifest, n["s"], n["n"])
    if root is None or root["name"] != "manifest":
        raise ProtoError("Manifest root element is not <manifest>; not a proto manifest?")
    target = None
    permissions: list[str] = []
    service_permissions: list[str] = []
    for child in root["children"]:
        # A <service> lives inside <application>, never at the manifest root (review fix, Sprint 87: the first
        # version read root children only, so a real bundle reported 0 services and the rule could not fire).
        if child["name"] == "application":
            for item in child["children"]:
                if item["name"] == "service" and "permission" in item["attrs"]:
                    service_permissions.append(item["attrs"]["permission"]["value"])
        if child["name"] == "uses-sdk" and "targetSdkVersion" in child["attrs"]:
            attr = child["attrs"]["targetSdkVersion"]
            raw = attr["prim"] if attr["prim"] else attr["value"]
            if not re.fullmatch(r"-?\d+", raw or ""):
                raise ProtoError("targetSdkVersion value '%s' is not an integer." % raw)
            target = int(raw)
        if child["name"] in ("uses-permission", "uses-permission-sdk-23") and "name" in child["attrs"]:
            permissions.append(child["attrs"]["name"]["value"])
    return {"target_sdk": target, "permissions": permissions, "service_permissions": service_permissions}


def read_aab_manifest(path: Path) -> bytes:
    """The proto manifest bytes from base/manifest/AndroidManifest.xml inside the .aab."""
    try:
        with zipfile.ZipFile(path) as bundle:
            try:
                info = bundle.getinfo(MANIFEST_ENTRY)
            except KeyError:
                raise ProtoError("%s not found in %s (is it an .aab?)." % (MANIFEST_ENTRY, path))
            if info.file_size > MAX_MANIFEST_BYTES:
                raise ProtoError("%s is %d bytes, over the %d byte limit." %
                                 (MANIFEST_ENTRY, info.file_size, MAX_MANIFEST_BYTES))
            with bundle.open(info) as handle:
                data = handle.read(MAX_MANIFEST_BYTES + 1)
            if len(data) > MAX_MANIFEST_BYTES:
                raise ProtoError("%s is over the %d byte limit." % (MANIFEST_ENTRY, MAX_MANIFEST_BYTES))
            return data
    except zipfile.BadZipFile as error:
        raise ProtoError("%s is not a zip file (%s)." % (path, error))


def check_facts(facts: dict, minimum: int) -> tuple[bool, list[str]]:
    """Applies the SDK, AD_ID, INTERNET, restricted-permission and accessibility-service rules. Returns (ok, messages)."""
    ok = True
    messages: list[str] = []
    target = facts["target_sdk"]
    permissions = facts["permissions"]
    service_permissions = facts["service_permissions"]
    if target is None:
        ok = False
        messages.append("[FAIL] targetSdkVersion is not declared in the bundle manifest.")
    elif target < minimum:
        ok = False
        messages.append("[FAIL] targetSdkVersion = %d, below the required minimum %d." % (target, minimum))
    else:
        messages.append("[OK] targetSdkVersion = %d (minimum %d)." % (target, minimum))
    # PR #490 7.7.1: "AD_ID absent" is only evidence if the permission list was actually read. The app
    # cannot work without INTERNET, so a list without it means the reader missed the permissions.
    if INTERNET_PERMISSION not in permissions:
        ok = False
        messages.append("[FAIL] %s not found (%d permissions read): the permission list was not read, "
                        "so AD_ID cannot be checked." % (INTERNET_PERMISSION, len(permissions)))
    elif any(p.lower() == AD_ID_PERMISSION.lower() for p in permissions):
        ok = False
        messages.append("[FAIL] %s is present (advertising ID requested)." % AD_ID_PERMISSION)
    else:
        messages.append("[OK] %s absent (%d permissions read)." % (AD_ID_PERMISSION, len(permissions)))
    # F367 (Sprint 87): restricted permissions. Each one found is named, with its group and Play page.
    restricted_found = 0
    for group, page, names in RESTRICTED_GROUPS:
        for name in names:
            if any(p.lower() == name.lower() for p in permissions):
                ok = False
                restricted_found += 1
                messages.append("[FAIL] %s is a Google Play restricted permission (group: %s; %s)."
                                % (name, group, page))
    if restricted_found == 0:
        messages.append("[OK] no Google Play restricted permission requested (%d groups checked)."
                        % len(RESTRICTED_GROUPS))
    # Sprint 87 q25 = 1: named for a person to look at; never changes ok.
    for group, page, name in WARN_PERMISSIONS:
        if any(p.lower() == name.lower() for p in permissions):
            messages.append("[WARN] %s is requested (%s; %s). Allowed, but confirm it is needed."
                            % (name, group, page))
    # F367 (Sprint 87): an accessibility service is a <service> bound with BIND_ACCESSIBILITY_SERVICE. An empty
    # service list is a valid answer (no services), so it passes this rule and the other rules still decide.
    if any(p.lower() == ACCESSIBILITY_PERMISSION.lower() for p in service_permissions):
        ok = False
        messages.append("[FAIL] %s is declared by a <service> (accessibility service; Play requires an "
                        "Accessibility declaration)." % ACCESSIBILITY_PERMISSION)
    else:
        messages.append("[OK] no accessibility service declared (%d services with a permission)."
                        % len(service_permissions))
    return ok, messages


def check_aab(path: Path, minimum: int) -> tuple[bool, list[str]]:
    """Reads the bundle and applies the rules. Raises FileNotFoundError or ProtoError when unreadable."""
    if not path.exists():
        raise FileNotFoundError("Bundle not found: %s" % path)
    facts = get_manifest_facts(read_aab_manifest(path.resolve()))
    ok, messages = check_facts(facts, minimum)
    # 7.7.1 M2 (Sprint 87): a REAL bundle always declares services with a permission (WorkManager's job
    # service, the notification listener). Zero means the <service> reader read nothing, and the
    # accessibility rule above would then pass because nothing matched. This guard ran only in
    # --self-test before; the release build runs this path. Crafted manifests go through check_facts.
    if not facts["service_permissions"]:
        ok = False
        messages.append("[FAIL] no <service> with a permission was read from the bundle; the service "
                        "reader is broken, so the accessibility-service rule proves nothing.")
    return ok, messages


# ---- crafted-manifest encoder (self-test and unit tests) ------------------------------------------

def enc_varint(value: int) -> bytes:
    out = bytearray()
    value &= 0xFFFFFFFFFFFFFFFF
    while value >= 0x80:
        out.append((value & 0x7F) | 0x80)
        value >>= 7
    out.append(value)
    return bytes(out)


def enc_len_field(number: int, body: bytes) -> bytes:
    return enc_varint((number << 3) | 2) + enc_varint(len(body)) + body


def enc_var_field(number: int, value: int) -> bytes:
    return enc_varint(number << 3) + enc_varint(value)


def enc_str(number: int, text: str) -> bytes:
    return enc_len_field(number, text.encode("utf-8"))


def enc_attr(name: str, value: str, int_value: int | None = None) -> bytes:
    body = enc_str(2, name)
    if int_value is not None:
        body += enc_len_field(6, enc_len_field(7, enc_var_field(6, int_value)))
    else:
        body += enc_str(3, value)
    return enc_len_field(4, body)


def enc_element(name: str, attrs: bytes = b"", children: bytes = b"") -> bytes:
    return enc_len_field(1, enc_str(3, name) + attrs + children)  # XmlNode { element = 1 }


def build_manifest(target: int | None, permissions: list[str], services: list[str] | None = None) -> bytes:
    """A crafted proto manifest: an optional uses-sdk target, one uses-permission per name, and one <service>
    per android:permission value in services, inside <application> as in a real manifest (an empty or absent
    list adds no <service>)."""
    kids = b""
    if target is not None:
        kids += enc_len_field(5, enc_element("uses-sdk", enc_attr("targetSdkVersion", str(target), target)))
    for name in permissions:
        kids += enc_len_field(5, enc_element("uses-permission", enc_attr("name", name)))
    app_kids = b""
    for permission in services or []:
        app_kids += enc_len_field(5, enc_element("service", enc_attr("name", ".CraftedService")
                                                 + enc_attr("permission", permission)))
    kids += enc_len_field(5, enc_element("application", b"", app_kids))
    return enc_element("manifest", b"", kids)


# ---- self-test and entry point ---------------------------------------------------------------------

def find_real_bundle() -> Path | None:
    dist = SCRIPT_DIR.parent / "dist"
    if not dist.is_dir():
        return None
    candidates = [p for p in dist.rglob("app-prod-release.aab") if p.is_file()]
    return max(candidates, key=lambda p: p.stat().st_mtime) if candidates else None


def run_self_test(aab_path: Path | None, minimum: int) -> int:
    failures = 0

    def expect(name: str, condition: bool) -> None:
        nonlocal failures
        if condition:
            print("[SELFTEST OK]   %s" % name)
        else:
            print("[SELFTEST FAIL] %s" % name)
            failures += 1

    real = aab_path or find_real_bundle()
    if real is None or not real.exists():
        print("[SELFTEST FAIL] No real bundle found under mobile-app/dist/android-*/app-prod-release.aab. "
              "Build one with build-with-secrets.py --output aab or pass --aab-path.")
        return 1
    print("[INFO] Real bundle: %s" % real)
    try:
        ok, messages = check_aab(real, minimum)
        for message in messages:
            print("         %s" % message)
        expect("real bundle passes (min %d)" % minimum, ok)
        expect("real bundle FAILS the SDK rule with --min-target-sdk 1000", not check_aab(real, 1000)[0])
        # The app declares services with a permission (the notification listener, WorkManager's job service),
        # so a real read of <application> finds at least one. 0 here means the reader looks in the wrong place
        # and the accessibility rule cannot fire (Sprint 87 review fix).
        real_services = get_manifest_facts(read_aab_manifest(real))["service_permissions"]
        expect("real bundle service permissions were read (%d found)" % len(real_services), len(real_services) > 0)
    except (FileNotFoundError, ProtoError, OSError) as error:
        print("[SELFTEST FAIL] real bundle could not be read: %s" % error)
        failures += 1
    internet = [INTERNET_PERMISSION]
    # (name, target, permissions, services, want): services are the android:permission values of <service>.
    cases = [
        ("crafted good (36, no AD_ID)", 36, internet, [], True),
        ("crafted old target (35) fails", 35, internet, [], False),
        ("crafted AD_ID present fails", 36, internet + [AD_ID_PERMISSION], [], False),
        ("crafted missing uses-sdk target fails", None, internet, [], False),
        ("crafted target 37 passes", 37, internet, [], True),
        ("crafted NO permissions read fails", 36, [], [], False),
        # F367 (Sprint 87): an empty service list must not pass vacuously; the other rules still decide.
        ("crafted empty service list passes", 36, internet, [], True),
        ("crafted empty service list still fails on AD_ID", 36, internet + [AD_ID_PERMISSION], [], False),
        ("crafted empty service list still fails without INTERNET", 36, [], [], False),
        ("crafted non-accessibility service permission passes", 36, internet,
         ["android.permission.BIND_JOB_SERVICE"], True),
        ("crafted accessibility service fails", 36, internet, [ACCESSIBILITY_PERMISSION], False),
    ]
    for name, target, permissions, services, want in cases:
        facts = get_manifest_facts(build_manifest(target, permissions, services))
        expect(name, check_facts(facts, minimum)[0] == want)
    # F367 (Sprint 87): every restricted permission must FAIL and its FAIL message must name it. The expected
    # names are written out here, not read from RESTRICTED_GROUPS: a name removed from the list would otherwise
    # drop its own case silently (mutation check, Sprint 87).
    expected_restricted = [
        ("location", "ACCESS_FINE_LOCATION"), ("location", "ACCESS_COARSE_LOCATION"),
        ("location", "ACCESS_BACKGROUND_LOCATION"), ("local network", "ACCESS_LOCAL_NETWORK"),
        ("contacts", "READ_CONTACTS"), ("contacts", "WRITE_CONTACTS"), ("contacts", "MANAGE_CONTACTS"),
        ("SMS", "READ_SMS"), ("SMS", "RECEIVE_MMS"), ("SMS", "RECEIVE_SMS"), ("SMS", "RECEIVE_WAP_PUSH"),
        ("SMS", "SEND_SMS"), ("SMS", "WRITE_SMS"), ("call log", "READ_CALL_LOG"), ("call log", "WRITE_CALL_LOG"),
        ("call log", "PROCESS_OUTGOING_CALLS"),
        ("storage and media", "MANAGE_EXTERNAL_STORAGE"), ("storage and media", "READ_MEDIA_IMAGES"),
        ("storage and media", "READ_MEDIA_VIDEO"), ("installed packages", "QUERY_ALL_PACKAGES"),
        ("exact alarm", "USE_EXACT_ALARM"),
    ]
    for group, short in expected_restricted:
        permission = "android.permission." + short
        facts = get_manifest_facts(build_manifest(36, internet + [permission], []))
        ok, messages = check_facts(facts, minimum)
        expect("crafted %s %s fails and is named" % (group, short),
               not ok and any(permission in m and m.startswith("[FAIL]") for m in messages))
    # Sprint 87 q25 = 1: not restricted by Play. CALL_PHONE passes silently; SCHEDULE_EXACT_ALARM passes with a WARN.
    for short, warned in (("CALL_PHONE", False), ("SCHEDULE_EXACT_ALARM", True)):
        permission = "android.permission." + short
        ok, messages = check_facts(get_manifest_facts(build_manifest(36, internet + [permission], [])), minimum)
        named = any(permission in m and m.startswith("[WARN]") for m in messages)
        expect("crafted %s passes%s" % (short, " with a WARN" if warned else ""), ok and named == warned)
    accessibility = get_manifest_facts(build_manifest(36, internet, [ACCESSIBILITY_PERMISSION]))
    ok, messages = check_facts(accessibility, minimum)
    expect("crafted accessibility service fails and is named",
           not ok and any(ACCESSIBILITY_PERMISSION in m and m.startswith("[FAIL]") for m in messages))
    if failures:
        print("[SELFTEST] %d expectation(s) failed." % failures)
        return 1
    print("[SELFTEST] All expectations held.")
    return 0


def main(argv: list[str] | None = None) -> int:
    for stream in (sys.stdout, sys.stderr):
        try:
            stream.reconfigure(encoding="utf-8", errors="replace")
        except (AttributeError, ValueError):
            pass
    parser = argparse.ArgumentParser(description="Verify Google Play requirements on a built .aab.")
    parser.add_argument("--aab-path", type=Path, help="path to the built .aab (required unless --self-test)")
    parser.add_argument("--min-target-sdk", type=int, default=36, help="minimum targetSdkVersion (36)")
    parser.add_argument("--self-test", action="store_true", help="run against the real bundle and crafted ones")
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test(args.aab_path, args.min_target_sdk)
    if args.aab_path is None:
        print("[ERROR] --aab-path is required (or use --self-test).")
        return 2
    try:
        ok, messages = check_aab(args.aab_path, args.min_target_sdk)
    except (FileNotFoundError, ProtoError, OSError) as error:
        print("[ERROR] Could not read the bundle manifest: %s" % error)
        return 2
    print("[INFO] Play requirements check on %s" % args.aab_path)
    for message in messages:
        print("       %s" % message)
    if not ok:
        print("[FAIL] Bundle does not meet Google Play requirements.")
        return 1
    print("[OK] Bundle meets the checked Google Play requirements.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
