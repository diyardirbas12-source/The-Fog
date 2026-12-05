#!/usr/bin/env python3
"""Fail-closed photoreal release gate for BLACK FOG Ω.

The gate deliberately rejects procedural runtime meshes and procedurally generated
scene assets. It validates real, self-contained GLB files and a signed-off visual
review manifest tied to the exact evidence images.
"""
from __future__ import annotations

import hashlib
import json
import pathlib
import re
import struct
import sys

ROOT = pathlib.Path("black_fog")
ASSETS = ROOT / "assets"
RUNTIME_SCRIPTS = [ROOT / "Main.tscn"] + sorted(p for p in (ROOT / "scripts").rglob("*.gd") if "testing" not in p.parts)
FORBIDDEN_MESH = re.compile(
    r"\b(?:BoxMesh|SphereMesh|CylinderMesh|CapsuleMesh|PlaneMesh|PrismMesh|"
    r"QuadMesh|TorusMesh|ArrayMesh|ImmediateMesh|SurfaceTool|CSGBox3D|"
    r"CSGSphere3D|CSGCylinder3D|CSGTorus3D|CSGPolygon3D)\s*\.\s*new\s*\("
)
FORBIDDEN_TEXTURE = re.compile(
    r"\b(?:Image\.create|ImageTexture\.create_from_image|NoiseTexture2D\.new|"
    r"FastNoiseLite\.new)\s*\("
)
REQUIRED = {
    "human characters": [
        "characters/adam_cole.glb", "characters/emily_cole.glb",
        "characters/police_officer_male.glb", "characters/police_officer_female.glb",
        "characters/victor_hall.glb", "characters/mara_voss.glb", "characters/elias_rook.glb",
    ],
    "animated creatures": [
        "creatures/zombie_walker.glb", "creatures/zombie_runner.glb", "creatures/zombie_brute.glb",
    ],
    "vehicles": [
        "urban/vehicles/silver_sedan.glb", "urban/vehicles/gray_station_wagon.glb",
        "urban/vehicles/black_suv.glb", "urban/vehicles/green_vintage_roadster.glb",
    ],
    "street assets": [
        "urban/street/victorian_street_lamp.glb", "urban/street/green_metal_dumpster.glb",
        "urban/street/red_fire_hydrant.glb", "urban/street/three_lamp_traffic_light.glb",
        "urban/street/cylindrical_pillar_post_box.glb", "urban/street/striped_road_barricade.glb",
    ],
    "lead and interior props": [
        "props/emily_pump_shotgun.glb", "props/adam_olive_backpack.glb",
        "props/emily_olive_backpack.glb", "props/hospital_bed.glb",
        "props/iv_drip_stand.glb", "props/patient_monitor.glb", "props/wheelchair.glb",
        "props/crash_cart.glb", "props/ventilator.glb", "props/metro_car.glb",
        "props/retro_beige_desktop_computer.glb", "props/office_desk.glb",
        "props/office_chair.glb", "props/fire_exit_door.glb", "props/steel_security_door.glb",
    ],
    "buildings": [
        "buildings/abandoned-house.glb", "buildings/apartment-tower-block.glb",
        "buildings/art-deco-apartment-building.glb", "buildings/brick-apartment-building.glb",
        "buildings/brownstone-townhouse.glb", "buildings/city-block-corner-building.glb",
        "buildings/hospital-building.glb", "buildings/industrial-factory-building.glb",
        "buildings/police-station-building.glb", "buildings/victorian-townhouse.glb",
    ],
    "authored road modules": ["roads/four-lane-city-road-12-m.glb"],
    "vegetation": [
        "vegetation/norway_spruce.glb", "vegetation/spooky_tree.glb",
    ],
}
CHARACTER_PATHS = set(REQUIRED["human characters"] + REQUIRED["animated creatures"])
BUILDING_DIR = ASSETS / "buildings"
INTERIOR_DIR = ASSETS / "interiors"


def fail(message: str) -> None:
    raise SystemExit("PHOTOREAL RELEASE GATE FAILED: " + message)


def inspect_glb(path: pathlib.Path) -> dict:
    data = path.read_bytes()
    if len(data) < 20 or data[:4] != b"glTF":
        fail(f"{path}: source must be a binary GLB, not .gltf/OBJ/procedural geometry")
    version, declared = struct.unpack_from("<II", data, 4)
    if version != 2 or declared != len(data):
        fail(f"{path}: invalid GLB v2 header or declared byte length")
    offset = 12
    doc = None
    binary_chunks = 0
    while offset + 8 <= len(data):
        length, kind = struct.unpack_from("<II", data, offset)
        offset += 8
        end = offset + length
        if end > len(data):
            fail(f"{path}: GLB chunk exceeds file bounds")
        chunk = data[offset:end]
        offset = end
        if kind == 0x4E4F534A:
            doc = json.loads(chunk.decode("utf-8").rstrip(" \t\r\n\0"))
        elif kind == 0x004E4942:
            binary_chunks += 1
    if doc is None or binary_chunks < 1:
        fail(f"{path}: missing JSON or embedded BIN chunk")
    meshes = doc.get("meshes", [])
    materials = doc.get("materials", [])
    textures = doc.get("textures", [])
    images = doc.get("images", [])
    uv_count = sum(
        1 for mesh in meshes for prim in mesh.get("primitives", [])
        if "TEXCOORD_0" in prim.get("attributes", {})
    )
    pbr = [m for m in materials if "pbrMetallicRoughness" in m]
    normal_mapped = [
        m for m in pbr
        if m["pbrMetallicRoughness"].get("baseColorTexture") and m.get("normalTexture")
    ]
    ao = [m for m in pbr if "occlusionTexture" in m]
    external = [
        image.get("uri", "") for image in images
        if image.get("uri", "").startswith(("http://", "https://", "../", "./"))
    ]
    external_buffers = [
        buffer.get("uri", "") for buffer in doc.get("buffers", [])
        if buffer.get("uri", "").startswith(("http://", "https://", "../", "./"))
    ]
    if not meshes or not materials or not pbr or not uv_count:
        fail(f"{path}: missing mesh, UVs, PBR material or material bindings")
    if not images or not textures or external or external_buffers:
        fail(f"{path}: images and buffers must be embedded; external URI found or textures missing")
    if not normal_mapped:
        fail(f"{path}: at least one principal surface must bind both an embedded base-colour texture and a tangent-space normal map")
    for index, material in enumerate(pbr):
        mr = material.get("pbrMetallicRoughness", {})
        for key, default in (("metallicFactor", 1.0), ("roughnessFactor", 1.0)):
            value = mr.get(key, default)
            if not isinstance(value, (int, float)) or not 0.0 <= value <= 1.0:
                fail(f"{path}: invalid PBR {key} in material {material.get('name', 'material_' + str(index))}")
        factor = mr.get("baseColorFactor", [1.0, 1.0, 1.0, 1.0])
        if not isinstance(factor, list) or len(factor) != 4 or any(not isinstance(value, (int, float)) or not 0.0 <= value <= 1.0 for value in factor):
            fail(f"{path}: invalid baseColorFactor in material {material.get('name', 'material_' + str(index))}")
    if str(path.relative_to(ASSETS)).replace("\\", "/") in CHARACTER_PATHS:
        if not doc.get("skins") or not doc.get("animations"):
            fail(f"{path}: character/creature GLB requires skin and authored animations")
    return {"meshes": len(meshes), "materials": len(materials), "textures": len(textures),
            "images": len(images), "uv_primitives": uv_count, "normal_mapped_materials": len(normal_mapped), "ao_materials": len(ao),
            "skins": len(doc.get("skins", [])), "animations": len(doc.get("animations", []))}


def audit_assets() -> int:
    errors = []
    count = 0
    for category, paths in REQUIRED.items():
        for rel in paths:
            path = ASSETS / rel
            if not path.is_file() or path.stat().st_size < 1024:
                errors.append(f"missing required {category} GLB: {path}")
                continue
            try:
                stats = inspect_glb(path)
                count += 1
                print(f"GLB PASS {path} {stats}")
            except SystemExit as exc:
                errors.append(str(exc))
    buildings = sorted(BUILDING_DIR.glob("*.glb")) if BUILDING_DIR.is_dir() else []
    interiors = sorted(INTERIOR_DIR.glob("*.glb")) if INTERIOR_DIR.is_dir() else []
    if len(buildings) < 10:
        errors.append(f"expected at least 10 authored building GLBs; found {len(buildings)}")
    if len(interiors) < 32:
        errors.append(f"expected at least 32 authored interior-prop GLBs; found {len(interiors)}")
    for path in buildings + interiors:
        try:
            inspect_glb(path)
            count += 1
        except SystemExit as exc:
            errors.append(str(exc))
    if errors:
        for error in errors:
            print(" -", error)
        return 1
    print(f"ASSET GATE PASSED: {count} self-contained PBR GLBs validated.")
    return 0


def audit_no_procedural_meshes() -> int:
    errors = []
    for path in RUNTIME_SCRIPTS:
        if not path.is_file():
            errors.append(f"required runtime source missing: {path}")
            continue
        for line_no, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if FORBIDDEN_MESH.search(line):
                errors.append(f"{path}:{line_no}: procedural geometry constructor is forbidden: {line.strip()}")
            if FORBIDDEN_TEXTURE.search(line):
                errors.append(f"{path}:{line_no}: procedurally generated surface texture is forbidden: {line.strip()}")
    if errors:
        for error in errors:
            print(" -", error)
        print("Runtime scene must instantiate authored GLB assets; only the sky may use atmospheric shading. Physics collision shapes and rain particles remain allowed.")
        return 1
    print("NO-PROCEDURAL-MESH GATE PASSED: runtime world geometry is GLB-backed.")
    return 0


def audit_visual_approval() -> int:
    manifest_path = ROOT / "visual_qa" / "approval.json"
    if not manifest_path.is_file():
        fail(f"missing human visual review manifest: {manifest_path}")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    if manifest.get("status") != "APPROVED":
        fail("visual review status is not APPROVED")
    if not manifest.get("reviewer") or not manifest.get("reviewed_at"):
        fail("visual review must identify reviewer and review date")
    if manifest.get("renderer") not in ("forward_plus", "mobile"):
        fail("visual review renderer must be identified")
    expected = ("city_aerial", "city_oblique", "street_level", "interior", "characters")
    views = manifest.get("views", {})
    for view in expected:
        item = views.get(view, {})
        if item.get("approved") is not True:
            fail(f"visual review missing approval for {view}")
        evidence = item.get("evidence_file")
        digest = item.get("evidence_sha256")
        if not isinstance(evidence, str) or not evidence.startswith("black_fog/visual_qa/evidence/"):
            fail(f"{view}: evidence_file must point to a committed screenshot")
        path = pathlib.Path(evidence)
        if not path.is_file():
            fail(f"{view}: evidence screenshot is missing: {path}")
        actual = hashlib.sha256(path.read_bytes()).hexdigest()
        if digest != actual:
            fail(f"{view}: evidence SHA-256 mismatch")
        if path.suffix.lower() not in (".png", ".jpg", ".jpeg", ".webp"):
            fail(f"{view}: unsupported screenshot format")
    print("VISUAL REVIEW GATE PASSED: five committed scene views are explicitly approved and hash-verified.")
    return 0


def main() -> int:
    mode = sys.argv[1:] or ["--all"]
    if "--assets-only" in mode:
        return audit_assets()
    if "--geometry-only" in mode:
        return audit_no_procedural_meshes()
    if "--visual-only" in mode:
        return audit_visual_approval()
    results = [audit_assets(), audit_no_procedural_meshes(), audit_visual_approval()]
    return 0 if all(result == 0 for result in results) else 1


if __name__ == "__main__":
    sys.exit(main())
