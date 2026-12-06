extends SceneTree

const BuildingRuntime = preload("res://scripts/horror_building_runtime.gd")

const RIGGED_ASSETS := {
    "Adam Cole": {"path":"res://assets/characters/adam_cole.glb", "clips":["idle","walk","run"]},
    "Emily Cole": {"path":"res://assets/characters/emily_cole.glb", "clips":["idle","walk","run"]},
    "Dr. Victor Hall": {"path":"res://assets/characters/victor_hall.glb", "clips":["idle","walk","run"]},
    "Mara Voss": {"path":"res://assets/characters/mara_voss.glb", "clips":["idle","walk","run"]},
    "Elias Rook": {"path":"res://assets/characters/elias_rook.glb", "clips":["idle","walk","run"]},
    "European Police Officer Male": {"path":"res://assets/characters/police_officer_male.glb", "clips":["idle","walk","run"]},
    "European Police Officer Female": {"path":"res://assets/characters/police_officer_female.glb", "clips":["idle","walk","run"]},
    "Zombie Walker": {"path":"res://assets/creatures/zombie_walker.glb", "clips":["idle","walk","run","attack","bite","hit","death","scream"]},
    "Zombie Runner": {"path":"res://assets/creatures/zombie_runner.glb", "clips":["idle","walk","run","attack","bite","hit","death","scream"]},
    "Zombie Brute": {"path":"res://assets/creatures/zombie_brute.glb", "clips":["idle","walk","run","attack","bite","hit","death","scream"]}
}
const STATIC_ASSETS := {
    "Hospital Bed":"res://assets/props/hospital_bed.glb",
    "IV Drip Stand":"res://assets/props/iv_drip_stand.glb",
    "Patient Monitor":"res://assets/props/patient_monitor.glb",
    "Wheelchair":"res://assets/props/wheelchair.glb",
    "Crash Cart":"res://assets/props/crash_cart.glb",
    "Ventilator":"res://assets/props/ventilator.glb",
    "Metro Car":"res://assets/props/metro_car.glb",
    "Desktop Computer Set":"res://assets/props/desktop_computer_set.glb",
    "Office Desk":"res://assets/props/office_desk.glb",
    "Office Chair":"res://assets/props/office_chair.glb",
    "Fire Exit Doors":"res://assets/props/fire_exit_doors.glb",
    "Steel Security Door":"res://assets/props/steel_security_door.glb",
    "Apartment Block":"res://assets/buildings/apartment_block.glb",
    "Medical Clinic":"res://assets/buildings/medical_clinic.glb",
    "Administrative Office":"res://assets/buildings/administrative_office.glb",
    "Police Station Annex":"res://assets/buildings/police_station_annex.glb",
    "Metro Station Concourse":"res://assets/buildings/metro_station_concourse.glb",
    "Motel Building":"res://assets/buildings/motel_building.glb",
    "HELIOS Research Laboratory":"res://assets/buildings/research_laboratory.glb",
    "Industrial Warehouse":"res://assets/buildings/industrial_warehouse.glb",
    "Hospital Wing":"res://assets/buildings/hospital_wing.glb",
    "Residential Tower Lobby":"res://assets/buildings/residential_tower_lobby.glb",
    "Modern Office Desk":"res://assets/interiors/office_desk_modern.glb",
    "Abandoned Office Chair":"res://assets/interiors/office_chair_abandoned.glb",
    "Damaged Hospital Bed":"res://assets/interiors/hospital_bed_damaged.glb",
    "Medical Cart":"res://assets/interiors/medical_cart.glb",
    "Modern Patient Monitor":"res://assets/interiors/patient_monitor_modern.glb",
    "Modern Ventilator":"res://assets/interiors/ventilator_modern.glb",
    "Apartment Wardrobe":"res://assets/interiors/wardrobe_apartment.glb",
    "Abandoned Sofa":"res://assets/interiors/sofa_abandoned.glb",
    "Filing Cabinet":"res://assets/interiors/filing_cabinet.glb",
    "Metal Shelving":"res://assets/interiors/metal_shelving.glb",
    "Broken Fluorescent Light":"res://assets/interiors/fluorescent_light_broken.glb",
    "Modern Security Door":"res://assets/interiors/security_door_modern.glb",
    "Stairwell Fire Door":"res://assets/interiors/stairwell_fire_door.glb",
    "Metro Bench":"res://assets/interiors/metro_bench.glb",
    "Laboratory Table":"res://assets/interiors/laboratory_table.glb",
    "Abandoned Wheelchair":"res://assets/interiors/wheelchair_abandoned.glb",
    "Server Rack":"res://assets/interiors/server_rack.glb",
    "Bathroom Sink":"res://assets/interiors/bathroom_sink.glb",
    "Modern Toilet":"res://assets/interiors/toilet_modern.glb",
    "Dining Table":"res://assets/interiors/dining_table.glb",
    "Rusted Surgical Table":"res://assets/interiors/rusted_surgical_table.glb",
    "Sealed Body Bag":"res://assets/interiors/sealed_body_bag.glb",
    "Hanging Chain Cluster":"res://assets/interiors/hanging_chain_cluster.glb",
    "Damaged Hospital Mannequin":"res://assets/interiors/damaged_hospital_mannequin.glb",
    "HELIOS Specimen Tank":"res://assets/interiors/helios_specimen_tank.glb",
    "Occult Shrine":"res://assets/interiors/occult_shrine.glb",
    "Organic Wall Growth":"res://assets/interiors/wall_flesh_growth.glb",
    "Restraint Chair":"res://assets/interiors/restraint_chair.glb",
    "Abandoned Gurney":"res://assets/interiors/abandoned_gurney.glb",
    "Broken CRT Television":"res://assets/interiors/broken_crt_television.glb",
    "Industrial Extraction Fan":"res://assets/interiors/industrial_extraction_fan.glb",
    "Police Evidence Board":"res://assets/interiors/evidence_board.glb",
    "Emily Pump-Action Shotgun":"res://assets/props/emily_pump_shotgun.glb",
    "Abandoned Silver Sedan":"res://assets/urban/vehicles/silver_sedan.glb",
    "Abandoned Gray Station Wagon":"res://assets/urban/vehicles/gray_station_wagon.glb",
    "Abandoned Black SUV":"res://assets/urban/vehicles/black_suv.glb",
    "Abandoned Vintage Roadster":"res://assets/urban/vehicles/green_vintage_roadster.glb",
    "Victorian Street Lamp":"res://assets/urban/street/victorian_street_lamp.glb",
    "Green Metal Dumpster":"res://assets/urban/street/green_metal_dumpster.glb",
    "Red Fire Hydrant":"res://assets/urban/street/red_fire_hydrant.glb",
    "Three Lamp Traffic Light":"res://assets/urban/street/three_lamp_traffic_light.glb",
    "Pillar Post Box":"res://assets/urban/street/cylindrical_pillar_post_box.glb",
    "Striped Road Barricade":"res://assets/urban/street/striped_road_barricade.glb"
}

func _initialize() -> void:
    call_deferred("_run_audit")

func _run_audit() -> void:
    var failures: Array[String] = []
    for label in RIGGED_ASSETS:
        var spec: Dictionary = RIGGED_ASSETS[label]
        var result := await _inspect_asset(label, spec["path"])
        if result.is_empty():
            failures.append(label + ": could not instantiate")
            continue
        if result["meshes"] < 1:
            failures.append(label + ": no mesh instances")
        if result["skeletons"] < 1:
            failures.append(label + ": no Skeleton3D")
        if result["animation_players"] < 1:
            failures.append(label + ": no AnimationPlayer")
        if label == "Emily Cole":
            var has_right_hand := false
            for skeleton_path in result["skeleton_bones"]:
                for bone_name in result["skeleton_bones"][skeleton_path]:
                    var normalized := str(bone_name).to_lower().replace("_", "").replace("-", "").replace(":", "").replace(".", "")
                    if normalized.contains("hand") and (normalized.contains("right") or normalized.ends_with("handr")):
                        has_right_hand = true
            if not has_right_hand:
                failures.append("Emily Cole: missing right-hand attachment bone")
        var clips: Array = spec["clips"]
        for required_clip in clips:
            if not result["clips"].has(required_clip):
                failures.append(label + ": missing animation " + required_clip)
        print("CHARACTER SCENE AUDIT: ", label, " meshes=", result["meshes"], " skeletons=", result["skeletons"], " animation_players=", result["animation_players"], " clips=", result["clips"], " bones=", result["skeleton_bones"])
    for label in STATIC_ASSETS:
        var result := await _inspect_asset(label, STATIC_ASSETS[label])
        if result.is_empty():
            failures.append(label + ": could not instantiate")
            continue
        if result["meshes"] < 1:
            failures.append(label + ": no mesh instances")
        if str(STATIC_ASSETS[label]).begins_with("res://assets/buildings/") and int(result.get("door_hinges", 0)) < 1:
            failures.append(label + ": no interactive door hinge nodes detected")
        print("INTERIOR PROP AUDIT: ", label, " meshes=", result["meshes"], " door_hinges=", result.get("door_hinges", 0))
    if failures.size() > 0:
        for failure in failures:
            push_error("ASSET SCENE TEST FAILED: " + failure)
        quit(1)
        return
    print("CHARACTER / CREATURE / INTERIOR SCENE SMOKE TEST PASSED")
    quit(0)

func _inspect_asset(label: String, path: String) -> Dictionary:
    if not ResourceLoader.exists(path):
        push_error("ASSET RESOURCE MISSING: " + label + " at " + path)
        return {}
    var packed := ResourceLoader.load(path) as PackedScene
    if packed == null:
        push_error("ASSET RESOURCE IS NOT A PACKED SCENE: " + label + " at " + path)
        return {}
    var instance := packed.instantiate()
    if instance == null:
        push_error("ASSET INSTANTIATION FAILED: " + label)
        return {}
    root.add_child(instance)
    var result := {"meshes":0, "skeletons":0, "animation_players":0, "clips":[], "skeleton_bones":{}}
    _walk(instance, result)
    if path.begins_with("res://assets/buildings/"):
        var building_report: Dictionary = BuildingRuntime.prepare_building(instance, false)
        result["door_hinges"] = building_report.get("door_hinges", 0)
        print("BUILDING RUNTIME AUDIT: ", label, " mesh_count=", building_report.get("mesh_count", 0), " door_hinges=", result["door_hinges"])
    instance.queue_free()
    await process_frame
    return result

func _walk(node: Node, result: Dictionary) -> void:
    if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
        result["meshes"] += 1
    if node is Skeleton3D:
        result["skeletons"] += 1
        var skeleton := node as Skeleton3D
        var bone_names: Array[String] = []
        for bone_index in range(skeleton.get_bone_count()):
            bone_names.append(skeleton.get_bone_name(bone_index))
        result["skeleton_bones"][str(skeleton.get_path())] = bone_names
    if node is AnimationPlayer:
        result["animation_players"] += 1
        for clip in (node as AnimationPlayer).get_animation_list():
            var normalized := str(clip).to_lower().replace("_","").replace(" ","").replace("-","")
            if not result["clips"].has(normalized):
                result["clips"].append(normalized)
    for child in node.get_children():
        _walk(child, result)
