#!/usr/bin/env python3
"""Strict glTF/GLB content gate for BLACK FOG's cast, creatures and imported props."""
from __future__ import annotations

import json
import pathlib
import struct
import sys

ROOT = pathlib.Path("black_fog/assets")
CHARACTERS = {
    "Adam Cole": ("characters/adam_cole.glb", {"idle", "walk", "run"}),
    "Emily Cole": ("characters/emily_cole.glb", {"idle", "walk", "run"}),
    "Dr. Victor Hall": ("characters/victor_hall.glb", {"idle", "walk", "run"}),
    "Mara Voss": ("characters/mara_voss.glb", {"idle", "walk", "run"}),
    "Elias Rook": ("characters/elias_rook.glb", {"idle", "walk", "run"}),
}
CREATURES = {
    "Zombie Walker": ("creatures/zombie_walker.glb", {"idle", "walk", "run", "attack", "bite", "hit", "death", "scream"}),
    "Zombie Runner": ("creatures/zombie_runner.glb", {"idle", "walk", "run", "attack", "bite", "hit", "death", "scream"}),
    "Zombie Brute": ("creatures/zombie_brute.glb", {"idle", "walk", "run", "attack", "bite", "hit", "death", "scream"}),
}
PROPS = {
    "Emily Pump-Action Shotgun": "props/emily_pump_shotgun.glb",
    "Adam Olive Backpack": "props/adam_olive_backpack.glb",
    "Emily Olive Backpack": "props/emily_olive_backpack.glb",
    "Hospital Bed": "props/hospital_bed.glb",
    "IV Drip Stand": "props/iv_drip_stand.glb",
    "Patient Monitor": "props/patient_monitor.glb",
    "Wheelchair": "props/wheelchair.glb",
    "Crash Cart": "props/crash_cart.glb",
    "Ventilator": "props/ventilator.glb",
    "Metro Car": "props/metro_car.glb",
    "Desktop Computer Set": "props/desktop_computer_set.glb",
    "Office Desk": "props/office_desk.glb",
    "Office Chair": "props/office_chair.glb",
    "Fire Exit Doors": "props/fire_exit_doors.glb",
    "Steel Security Door": "props/steel_security_door.glb",
    "Poly Haven Modular Factory Facade": "modular_factory_facade.glb",
    "Poly Haven Modular Urban Apartments Facade": "modular_urban_apartments_facade.glb",
    "Poly Haven Tree Small 02": "tree_small_02.glb",
}


def inspect_glb(path: pathlib.Path) -> dict:
    data = path.read_bytes()
    document = None
    if data[:4] == b"glTF":
        if len(data) < 20:
            raise ValueError("truncated GLB header")
        version, declared_length = struct.unpack_from("<II", data, 4)
        if version != 2 or declared_length != len(data):
            raise ValueError("invalid GLB version or declared length")
        offset = 12
        while offset + 8 <= len(data):
            chunk_length, chunk_type = struct.unpack_from("<II", data, offset)
            offset += 8
            end = offset + chunk_length
            if end > len(data):
                raise ValueError("GLB chunk extends beyond file length")
            chunk = data[offset:end]
            offset = end
            if chunk_type == 0x4E4F534A:
                document = json.loads(chunk.decode("utf-8").rstrip(" \\t\\r\\n\\0"))
                break
    elif data.lstrip().startswith(b"{"):
        document = json.loads(data.decode("utf-8"))
    else:
        raise ValueError(f"unrecognized glTF container header: {data[:8]!r}")
    if document is None:
        raise ValueError("missing glTF JSON document")
    names = [str(a.get("name", "unnamed")).strip().lower() for a in document.get("animations", [])]
    normalized = {''.join(ch for ch in name if ch.isalnum()) for name in names}
    return {
        "meshes": len(document.get("meshes", [])),
        "skins": len(document.get("skins", [])),
        "animations": len(document.get("animations", [])),
        "materials": len(document.get("materials", [])),
        "nodes": len(document.get("nodes", [])),
        "animation_names": names,
        "normalized_animation_names": normalized,
        "copyright": document.get("asset", {}).get("copyright", ""),
        "images": len(document.get("images", [])),
        "textures": len(document.get("textures", [])),
        "uv_primitives": sum(1 for mesh in document.get("meshes", []) for primitive in mesh.get("primitives", []) if "TEXCOORD_0" in primitive.get("attributes", {})),
        "pbr_materials": sum(1 for material in document.get("materials", []) if "pbrMetallicRoughness" in material),
        "ao_materials": sum(1 for material in document.get("materials", []) if "occlusionTexture" in material),
    }


def audit_rigged(label: str, relative: str, required_clips: set[str]) -> list[str]:
    path = ROOT / relative
    errors: list[str] = []
    if not path.is_file() or path.stat().st_size == 0:
        print(f"MISSING  {label}: {relative}")
        return [f"{label}: missing file"]
    try:
        stats = inspect_glb(path)
    except Exception as exc:
        print(f"INVALID  {label}: {exc}")
        return [f"{label}: invalid GLB ({exc})"]
    if stats["meshes"] < 1 or stats["materials"] < 1:
        errors.append("missing mesh/material")
    if stats["skins"] < 1:
        errors.append("missing skin/skeleton")
    if stats["animations"] < 1:
        errors.append("missing animation clips")
    if stats["uv_primitives"] < 1:
        errors.append("missing UV coordinates")
    if stats["textures"] < 1 or stats["images"] < 1:
        errors.append("missing embedded PBR image textures")
    missing_clips = sorted(required_clips - stats["normalized_animation_names"])
    if missing_clips:
        errors.append("missing clips: " + ", ".join(missing_clips))
    status = "PASS" if not errors else "FAIL"
    print(f"{status}  {label}: meshes={stats['meshes']} skins={stats['skins']} animations={stats['animations']} materials={stats['materials']} clips={stats['animation_names']}")
    return [f"{label}: {error}" for error in errors]


def audit_prop(label: str, relative: str) -> list[str]:
    path = ROOT / relative
    if not path.is_file() or path.stat().st_size == 0:
        print(f"MISSING  {label}: {relative}")
        return [f"{label}: missing file"]
    try:
        stats = inspect_glb(path)
    except Exception as exc:
        print(f"INVALID  {label}: {exc}")
        return [f"{label}: invalid GLB ({exc})"]
    errors = []
    if stats["meshes"] < 1 or stats["materials"] < 1:
        errors.append("missing mesh/material")
    print(f"{'PASS' if not errors else 'FAIL'}  {label}: meshes={stats['meshes']} materials={stats['materials']} nodes={stats['nodes']}")
    return [f"{label}: {error}" for error in errors]


def audit_generated_modern_horror_pack() -> list[str]:
    errors: list[str] = []
    groups = [
        ("Building", ROOT / "buildings", 10),
        ("Interior prop", ROOT / "interiors", 20),
    ]
    for label, folder, minimum in groups:
        files = sorted(folder.glob("*.glb")) if folder.is_dir() else []
        if len(files) < minimum:
            errors.append(f"{label} pack: expected at least {minimum} GLBs, found {len(files)}")
        for path in files:
            try:
                stats = inspect_glb(path)
            except Exception as exc:
                errors.append(f"{path.name}: invalid GLB ({exc})")
                continue
            problems = []
            if stats["meshes"] < 1 or stats["materials"] < 1:
                problems.append("missing mesh/material")
            if stats["uv_primitives"] < 1:
                problems.append("missing TEXCOORD_0 UVs")
            if stats["textures"] < 2 or stats["images"] < 2:
                problems.append("missing embedded PBR textures")
            if stats["pbr_materials"] < 1:
                problems.append("missing metallic-roughness PBR material")
            if stats["ao_materials"] < stats["pbr_materials"]:
                problems.append("ambient occlusion texture not bound to every PBR material")
            if problems:
                errors.append(f"{path.name}: " + ", ".join(problems))
                print("FAIL  ", label, path.name, "; ".join(problems))
            else:
                print(f"PASS  {label}: {path.name} meshes={stats['meshes']} materials={stats['materials']} UV_primitives={stats['uv_primitives']} textures={stats['textures']} images={stats['images']}")
    return errors


def main() -> int:
    errors: list[str] = []
    print("BLACK FOG CAST / CREATURE / ENVIRONMENT GLB RELEASE GATE")
    for label, (relative, clips) in CHARACTERS.items():
        errors.extend(audit_rigged(label, relative, clips))
    for label, (relative, clips) in CREATURES.items():
        errors.extend(audit_rigged(label, relative, clips))
    for label, relative in PROPS.items():
        errors.extend(audit_prop(label, relative))
    errors.extend(audit_generated_modern_horror_pack())
    if errors:
        print("ASSET RELEASE GATE FAILED:")
        for error in errors:
            print(" - " + error)
        return 1
    print(f"ASSET STRUCTURE GATE PASSED: {len(CHARACTERS)} human character GLBs, {len(CREATURES)} animated creature GLBs and {len(PROPS)} prop/environment GLBs are present and structurally valid. This is a file-structure check only; it does not certify visual likeness, attachment alignment, animation quality or Android runtime performance.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
