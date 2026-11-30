#!/usr/bin/env python3
"""Bind embedded ambient-occlusion images to glTF 2.0 material occlusionTexture slots.

Blender's GLB exporter may omit image.name. Prefer explicit AO names, then use the
stable five-map creation order emitted by generate_modern_horror_assets.py:
Albedo, Roughness, Metallic, AO, Normal.
"""
import json
import pathlib
import re
import struct
import sys


def norm(value: str) -> str:
    return re.sub(r"[^a-z0-9]", "", value.lower())


def patch(path: pathlib.Path) -> int:
    data = path.read_bytes()
    if data[:4] != b"glTF":
        raise ValueError(f"{path}: not a GLB")
    version, total = struct.unpack_from("<II", data, 4)
    if version != 2 or total != len(data):
        raise ValueError(f"{path}: invalid GLB header")
    chunks = []
    offset = 12
    while offset + 8 <= len(data):
        length, kind = struct.unpack_from("<II", data, offset)
        offset += 8
        payload = data[offset:offset + length]
        offset += length
        chunks.append((kind, payload))
    json_index = next((i for i, (kind, _) in enumerate(chunks) if kind == 0x4E4F534A), None)
    if json_index is None:
        raise ValueError(f"{path}: JSON chunk missing")
    doc = json.loads(chunks[json_index][1].decode("utf-8").rstrip(" \\t\\r\\n\\0"))
    images = doc.get("images", [])
    textures = doc.get("textures", [])
    texture_for_image = {t.get("source"): i for i, t in enumerate(textures) if "source" in t}
    texture_names = {i: str(t.get("name", "")) for i, t in enumerate(textures)}
    image_names = [str(img.get("name", img.get("uri", ""))) for img in images]
    bound = 0
    named = 0
    inferred = 0
    for material in doc.get("materials", []):
        name = str(material.get("name", ""))
        material_key = norm(name)
        candidates = [
            i for i, image_name in enumerate(image_names)
            if "ao" in norm(image_name) and (material_key in norm(image_name) or norm(image_name).startswith("ao"))
        ]
        if not candidates:
            candidates = [
                image_index for image_index, texture_index in texture_for_image.items()
                if "ao" in norm(texture_names.get(texture_index, ""))
                and (material_key in norm(texture_names.get(texture_index, "")) or norm(texture_names.get(texture_index, "")).startswith("ao"))
            ]
        image_index = candidates[0] if candidates else None
        if image_index is not None:
            named += 1
        else:
            # The generator creates each material's maps in this exact order:
            # albedo (+0), roughness (+1), metallic (+2), AO (+3), normal (+4).
            pbr = material.get("pbrMetallicRoughness", {})
            base_info = pbr.get("baseColorTexture", {})
            base_texture = textures[base_info.get("index", -1)] if 0 <= base_info.get("index", -1) < len(textures) else None
            base_image = base_texture.get("source", -1) if base_texture else -1
            candidate = base_image + 3
            if 0 <= candidate < len(images) and candidate in texture_for_image:
                image_index = candidate
                inferred += 1
        if image_index is None:
            continue
        texture_index = texture_for_image.get(image_index)
        if texture_index is None:
            continue
        material["occlusionTexture"] = {"index": texture_index, "strength": 0.35}
        bound += 1
    if bound == 0:
        names = ", ".join(image_names[:24]) or "<no image names>"
        raise ValueError(f"{path}: no AO image could be bound; images={len(images)} textures={len(textures)} names={names}")
    encoded = json.dumps(doc, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    encoded += b" " * ((4 - len(encoded) % 4) % 4)
    chunks[json_index] = (0x4E4F534A, encoded)
    output = bytearray(b"glTF" + struct.pack("<II", 2, 0))
    for kind, payload in chunks:
        output.extend(struct.pack("<II", len(payload), kind))
        output.extend(payload)
    struct.pack_into("<I", output, 8, len(output))
    path.write_bytes(output)
    print(f"GLB AO TEXTURE BOUND: {path} materials={bound} named={named} inferred_order={inferred}")
    return bound


if __name__ == "__main__":
    total = 0
    for arg in sys.argv[1:]:
        total += patch(pathlib.Path(arg))
    print("GLB AO BINDING TOTAL:", total)
