#!/usr/bin/env python3
"""Audit GLB character/creature assets for real skeletal and animation readiness."""
from __future__ import annotations
import json
import pathlib
import struct
import sys

ROOT = pathlib.Path("black_fog/assets")
ROLES = {
    "Adam": "hero_casual_man.glb",
    "Emily": "characters/emily_cole.glb",
    "Dr. Victor Hall": "characters/victor_hall.glb",
    "Mara Voss": "characters/mara_voss.glb",
    "Elias Rook": "characters/elias_rook.glb",
    "Face Monster": "creatures/face_monster.glb",
    "Stalker Monster": "creatures/stalker_monster.glb",
}

def inspect_glb(path: pathlib.Path) -> dict:
    data = path.read_bytes()
    document = None
    if data[:4] == b"glTF":
        if len(data) < 20:
            raise ValueError("truncated GLB header")
        version, declared_length = struct.unpack_from("<II", data, 4)
        if version != 2 or declared_length != len(data):
            raise ValueError("unsupported GLB version or invalid declared length")
        offset = 12
        while offset + 8 <= len(data):
            chunk_length, chunk_type = struct.unpack_from("<II", data, offset)
            offset += 8
            chunk = data[offset:offset + chunk_length]
            offset += chunk_length
            if chunk_type == 0x4E4F534A:
                document = json.loads(chunk.decode("utf-8").rstrip())
                break
    elif data.lstrip().startswith(b"{"):
        # The converter may emit JSON glTF in a temporary file with a .glb suffix.
        document = json.loads(data.decode("utf-8"))
    else:
        raise ValueError(f"unrecognized glTF container header: {data[:8]!r}")
    if document is None:
        raise ValueError("missing glTF JSON document")
    return {
        "meshes": len(document.get("meshes", [])),
        "skins": len(document.get("skins", [])),
        "animations": len(document.get("animations", [])),
        "materials": len(document.get("materials", [])),
        "nodes": len(document.get("nodes", [])),
        "animation_names": [a.get("name", "unnamed") for a in document.get("animations", [])],
    }

def main() -> int:
    missing = []
    failed = []
    print("CHARACTER / CREATURE GLB AUDIT")
    for role, relative in ROLES.items():
        path = ROOT / relative
        if not path.is_file():
            missing.append(role)
            print(f"MISSING  {role}: {relative}")
            continue
        try:
            stats = inspect_glb(path)
            rigged = stats["skins"] > 0
            animated = stats["animations"] > 0
            state = "RIGGED+ANIMATED" if rigged and animated else "STATIC_OR_UNRIGGED"
            print(f"{state}  {role}: meshes={stats['meshes']} skins={stats['skins']} animations={stats['animations']} materials={stats['materials']}")
            if role in {"Emily", "Dr. Victor Hall", "Mara Voss", "Elias Rook", "Face Monster", "Stalker Monster"} and not (rigged and animated):
                failed.append(role)
        except Exception as exc:
            failed.append(role)
            print(f"INVALID  {role}: {exc}")
    if missing:
        print("ASSET GAPS: " + ", ".join(missing))
    if failed:
        print("RIG/ANIMATION GAPS: " + ", ".join(failed))
    print("Audit is diagnostic: missing dedicated assets are reported, never silently replaced with toy-like placeholders.")
    return 0

if __name__ == "__main__":
    sys.exit(main())
