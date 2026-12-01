#!/usr/bin/env python3
"""Validate Ara 3D character presets against the schema emitted by the pinned CLI."""
import json
import pathlib
import sys

schema_path = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "ara3d-character-schema.json")
preset_dir = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else "black_fog/characters")
schema = json.loads(schema_path.read_text(encoding="utf-8"))
root_props = schema.get("properties", {})
params_schema = root_props.get("params", {})
param_props = params_schema.get("properties", {})
if not param_props:
    raise SystemExit("Ara schema has no params.properties; refusing to skip preset validation")

errors = []
for path in sorted(preset_dir.glob("*.json")):
    if path.stem not in {"adam_cole", "emily_cole"}:
        continue
    data = json.loads(path.read_text(encoding="utf-8"))
    params = data.get("params", {})
    unknown = sorted(set(params) - set(param_props))
    if unknown:
        errors.append(f"{path}: unsupported params: {', '.join(unknown)}")
    for key, value in params.items():
        spec = param_props.get(key)
        if not spec:
            continue
        enum = spec.get("enum")
        if enum is not None and value not in enum:
            errors.append(f"{path}: {key}={value!r} is not in enum {enum}")
        items = spec.get("items", {})
        item_enum = items.get("enum")
        if item_enum is not None and isinstance(value, list):
            invalid = [item for item in value if item not in item_enum]
            if invalid:
                errors.append(f"{path}: {key} contains unsupported values {invalid}")
        if key == "garmentStyles" and isinstance(value, dict):
            allowed_names = set(spec.get("propertyNames", {}).get("enum", []))
            style_props = spec.get("additionalProperties", {}).get("properties", {})
            for garment_id, style in value.items():
                if garment_id not in allowed_names:
                    errors.append(f"{path}: garmentStyles has unsupported garment ID {garment_id!r}")
                    continue
                if not isinstance(style, dict):
                    errors.append(f"{path}: garmentStyles.{garment_id} must be an object")
                    continue
                for style_key, style_value in style.items():
                    style_spec = style_props.get(style_key)
                    if style_spec is None:
                        errors.append(f"{path}: garmentStyles.{garment_id}.{style_key} is unsupported")
                        continue
                    style_enum = style_spec.get("enum")
                    if style_enum is not None and style_value not in style_enum:
                        errors.append(
                            f"{path}: garmentStyles.{garment_id}.{style_key}={style_value!r} "
                            f"is not in enum {style_enum}"
                        )
    if path.stem in {"adam_cole", "emily_cole"}:
        required = {"name", "gender", "age", "hair", "hairColor", "top", "bottom", "shoes", "accessories", "garmentStyles", "rig", "faceBones"}
        missing = sorted(required - set(params))
        if missing:
            errors.append(f"{path}: missing required reference fields: {', '.join(missing)}")
        if params.get("detail") != "high":
            errors.append(f"{path}: Adam/Emily must use high detail")
        styles = params.get("garmentStyles", {})
        for garment_field in ("top", "bottom"):
            garment_id = params.get(garment_field)
            if garment_id and garment_id != "none" and garment_id not in styles:
                errors.append(f"{path}: missing garmentStyles entry for {garment_field}={garment_id!r}")
        if path.stem == "adam_cole":
            if params.get("gender") != 1:
                errors.append(f"{path}: Adam Cole must use the male body setting gender=1")
            if params.get("facialHair") != "stubble":
                errors.append(f"{path}: Adam Cole must retain visible stubble")
            if params.get("top") != "techwear_jacket":
                errors.append(f"{path}: Adam Cole must use the fitted techwear jacket")
        if path.stem == "emily_cole":
            if params.get("gender") != 0:
                errors.append(f"{path}: Emily Cole must use the female body setting gender=0")
            if params.get("top") != "techwear_jacket":
                errors.append(f"{path}: Emily Cole must use the techwear jacket")
            if params.get("hair") != "ponytail01":
                errors.append(f"{path}: Emily Cole must retain the tied-back ponytail")
    print(f"PRESET SCHEMA CHECK: {path.name} keys={len(params)}")
if errors:
    print("\n".join("ERROR: " + e for e in errors), file=sys.stderr)
    raise SystemExit(1)
print("PRESET SCHEMA CHECK PASSED: Adam Cole and Emily Cole")
