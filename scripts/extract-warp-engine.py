#!/usr/bin/env python3
"""Allowlist-extract a BlueGate-WARP engine archive.

Usage: extract-warp-engine.py <archive.tar.gz|archive.zip> <dest-dir> <engine-release>

Only the engine, pt/psiphon-tunnel-core[.exe], capability.json, and regular
files under LICENSES/ may be extracted. Anything else -- extra entries,
symlinks/hardlinks, absolute or ".." paths, duplicates, a missing helper or
license, or a capability.json that does not match the core contract
(core/internal/warp/aether_config.go) -- fails. Used by
.github/actions/warp-engine; kept as a script so it can be tested locally
with a synthetic archive.
"""
import json, os, sys, tarfile, zipfile

src, dst = sys.argv[1], sys.argv[2]
release = sys.argv[3]
windows = src.endswith(".zip")
engine = "aether.exe" if windows else "aether"
helper = "pt/psiphon-tunnel-core.exe" if windows else "pt/psiphon-tunnel-core"
exact = {engine, helper, "capability.json"}
max_file = 512 * 1024 * 1024
max_total = 1024 * 1024 * 1024

def clean(name):
    name = name.replace("\\", "/")
    while name.startswith("./"):
        name = name[2:]
    return name.rstrip("/")

def allowed(name):
    if not name or name.startswith("/") or ".." in name.split("/") or ":" in name.split("/")[0]:
        return False
    if name in exact or name in ("pt", "LICENSES"):
        return True
    return name.startswith("LICENSES/") and len(name) > len("LICENSES/")

entries = []  # (name, size, read_bytes)
if windows:
    with zipfile.ZipFile(src) as z:
        for info in z.infolist():
            name = clean(info.filename)
            if info.is_dir():
                entries.append((name, 0, None))
                continue
            # Reject symlinks and other non-regular unix entries.
            mode = (info.external_attr >> 16) & 0o170000
            if mode not in (0, 0o100000):
                sys.exit(f"{src}: {info.filename} is not a regular file")
            entries.append((name, info.file_size, z.read(info.filename)))
else:
    with tarfile.open(src) as t:
        for m in t.getmembers():
            name = clean(m.name)
            if m.isdir():
                entries.append((name, 0, None))
                continue
            if not m.isfile():
                sys.exit(f"{src}: {m.name} is not a regular file (links/devices are refused)")
            f = t.extractfile(m)
            entries.append((name, m.size, f.read() if f else b""))

# Validate everything before writing anything: a rejected archive leaves
# the destination untouched.
seen, total, licenses, files = set(), 0, 0, {}
for name, size, data in entries:
    if not allowed(name):
        sys.exit(f"{src}: entry {name!r} is not in the allowlist (engine, pt/ helper, capability.json, LICENSES/**)")
    if data is None:
        continue
    if name in seen:
        sys.exit(f"{src}: duplicate entry {name!r}")
    seen.add(name)
    if size > max_file or len(data) != size:
        sys.exit(f"{src}: entry {name!r} has an implausible size {size}")
    total += size
    if total > max_total:
        sys.exit(f"{src}: archive extracts to more than {max_total} bytes")
    if name.startswith("LICENSES/"):
        licenses += 1
    files[name] = data
for required in sorted(exact):
    if required not in seen:
        sys.exit(f"{src}: missing required entry {required!r}")
if licenses == 0:
    sys.exit(f"{src}: no LICENSES/** files")

# capability.json must match the core contract (aether_config.go).
cap = json.loads(files["capability.json"].decode("utf-8"))
def fail(msg):
    sys.exit(f"{src}: capability.json {msg}")
if set(cap) != {"schemaVersion", "engineRelease", "helper", "psiphon", "runtime", "configFields", "protocols"}:
    fail(f"has fields {sorted(cap)}")
if cap["schemaVersion"] != 1:
    fail("schemaVersion is not 1")
if cap["engineRelease"] != release:
    fail(f"engineRelease {cap['engineRelease']!r} is not {release!r}")
if cap["helper"] != {"name": "psiphon-tunnel-core", "required": True, "relativePath": helper}:
    fail(f"helper {cap['helper']!r} is not the required pt/ helper")
if cap["psiphon"] != {"bakedIdentity": False, "bakedServerList": False, "runtimeConfigRequired": True, "publicBootstrap": True, "dedicatedConfigSupported": True}:
    fail("psiphon must declare no baked identity/server list, runtime config, public bootstrap and dedicated support")
if cap["runtime"] != {"staticCpp": True, "requiresLibcxxShared": False}:
    fail("runtime must declare static C++ without libc++_shared")
fields = ["schemaVersion", "protocol", "transport", "placement", "region", "mode",
          "scan", "obfuscation", "ipVersion", "exitLoc", "advanced"]
if sorted(cap["configFields"]) != sorted(fields) or len(cap["configFields"]) != len(fields):
    fail(f"configFields {cap['configFields']!r} do not match schema v1")
protocols = {p.get("name") for p in cap["protocols"]}
if protocols != {"masque", "wg", "gool", "mim", "gool-classic"} or len(cap["protocols"]) != 5:
    fail(f"protocols {sorted(str(p) for p in protocols)} are not the schema v1 set")

for name, data in files.items():
    out = os.path.join(dst, *name.split("/"))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "wb") as f:
        f.write(data)
