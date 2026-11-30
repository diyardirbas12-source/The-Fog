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
    if path.stem in {"adam_cole", "emily_cole"}:
        required = {"name", "gender", "age", "hair", "hairColor", "top", "bottom", "shoes", "accessories", "rig", "faceBones"}
        missing = sorted(required - set(params))
        if missing:
            errors.append(f"{path}: missing required reference fields: {', '.join(missing)}")
        if params.get("detail") != "high":
            errors.append(f"{path}: Adam/Emily must use high detail")
    print(f"PRESET SCHEMA CHECK: {path.name} keys={len(params)}")
if errors:
    print("\n".join("ERROR: " + e for e in errors), file=sys.stderr)
    raise SystemExit(1)
print("PRESET SCHEMA CHECK PASSED: Adam Cole and Emily Cole")
