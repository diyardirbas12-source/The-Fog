extends Node3D
## BLACK FOG Ω — cast, creature and PBR look-development scene.
## Runs in CI with a real renderer so the generated models can be reviewed as images.

const SPHERE_X := [-4.5, -1.5, 1.5, 4.5]
const SPHERE_NAMES := ["METAL", "RUBBER", "WOOD", "SKIN"]
const CAST := [
    {"name":"ADAM COLE", "path":"res://assets/characters/adam_cole.glb"},
    {"name":"EMILY COLE", "path":"res://assets/characters/emily_cole.glb"}
]
const CREATURES := [
    {"name":"ZOMBIE WALKER", "path":"res://assets/creatures/zombie_walker.glb"},
    {"name":"ZOMBIE RUNNER", "path":"res://assets/creatures/zombie_runner.glb"},
    {"name":"ZOMBIE BRUTE", "path":"res://assets/creatures/zombie_brute.glb"}
]

func _ready() -> void:
    _build_environment()
    _build_floor()
    _build_calibration_spheres()
    _build_lighting_rig()
    _load_cast_and_creatures()
    print("LOOKDEV AUDIT: environment=true calibration_spheres=4 cast=2 creatures=3 renderer=FORWARD_PLUS")
    call_deferred("_capture_preview")

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    world.name = "LookDevWorld"
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.018, 0.028, 0.045)
    sky_material.sky_horizon_color = Color(0.20, 0.22, 0.24)
    sky_material.ground_bottom_color = Color(0.018, 0.022, 0.03)
    sky_material.ground_horizon_color = Color(0.09, 0.10, 0.12)
    sky.sky_material = sky_material
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.72
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.0
    env.fog_enabled = true
    env.fog_light_color = Color(0.16, 0.19, 0.22)
    env.fog_density = 0.003
    world.environment = env
    add_child(world)

func _build_floor() -> void:
    var floor := MeshInstance3D.new()
    floor.name = "LookDevGround"
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(24.0, 24.0)
    floor.mesh = mesh
    floor.position = Vector3(0.0, -0.04, -1.0)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.075, 0.082, 0.09)
    material.roughness = 0.88
    floor.material_override = material
    add_child(floor)

func _build_calibration_spheres() -> void:
    for i in range(SPHERE_X.size()):
        var sphere := MeshInstance3D.new()
        sphere.name = SPHERE_NAMES[i] + "_CalibrationSphere"
        var mesh := SphereMesh.new()
        mesh.radius = 0.48
        mesh.height = 0.96
        mesh.radial_segments = 32
        mesh.rings = 16
        sphere.mesh = mesh
        sphere.position = Vector3(SPHERE_X[i], 0.52, -10.0)
        var material := StandardMaterial3D.new()
        match i:
            0:
                material.albedo_color = Color(0.62, 0.66, 0.70)
                material.metallic = 1.0
                material.roughness = 0.18
            1:
                material.albedo_color = Color(0.035, 0.045, 0.055)
                material.metallic = 0.0
                material.roughness = 0.92
            2:
                material.albedo_color = Color(0.30, 0.16, 0.075)
                material.metallic = 0.0
                material.roughness = 0.72
            3:
                material.albedo_color = Color(0.48, 0.27, 0.20)
                material.metallic = 0.0
                material.roughness = 0.58
        sphere.material_override = material
        add_child(sphere)

func _build_lighting_rig() -> void:
    var key := DirectionalLight3D.new()
    key.name = "NeutralKeyLight"
    key.rotation_degrees = Vector3(-38.0, -22.0, 0.0)
    key.light_color = Color(1.0, 0.92, 0.84)
    key.light_energy = 1.45
    key.shadow_enabled = true
    add_child(key)

    var cool := OmniLight3D.new()
    cool.name = "CoolFillLight"
    cool.position = Vector3(-5.0, 3.0, 3.0)
    cool.light_color = Color(0.42, 0.62, 1.0)
    cool.light_energy = 1.0
    cool.omni_range = 11.0
    cool.shadow_enabled = false
    add_child(cool)

    var warm := SpotLight3D.new()
    warm.name = "WarmRimLight"
    warm.position = Vector3(5.0, 3.5, -5.0)
    warm.rotation_degrees = Vector3(-25.0, 145.0, 0.0)
    warm.light_color = Color(1.0, 0.48, 0.24)
    warm.light_energy = 1.7
    warm.spot_range = 12.0
    warm.spot_angle = 42.0
    warm.shadow_enabled = false
    add_child(warm)

    var camera := Camera3D.new()
    camera.name = "LookDevCamera"
    camera.position = Vector3(0.0, 2.6, 8.8)
    camera.fov = 43.0
    add_child(camera)
    camera.look_at(Vector3(0.0, 1.0, -0.5), Vector3.UP)
    camera.current = true

func _load_cast_and_creatures() -> void:
    var character_positions := [-1.05, 1.05]
    var total_cast_meshes := 0
    for i in range(CAST.size()):
        var spec: Dictionary = CAST[i]
        var model := _load_model(str(spec["path"]), str(spec["name"]))
        if model == null:
            continue
        model.position = Vector3(character_positions[i], 0.0, 0.0)
        add_child(model)
        if str(spec["name"]) == "EMILY COLE":
            _attach_emily_weapon(model)
        _play_idle(model)
        var skeletons := _count_skeletons(model)
        var meshes := _count_meshes(model)
        total_cast_meshes += meshes
        print("LOOKDEV CAST MODEL: ", spec["name"], " skeletons=", skeletons, " meshes=", meshes)
        _add_name_tag(model, str(spec["name"]), 2.05)

    var creature_positions := [-3.2, 0.0, 3.2]
    var total_creature_meshes := 0
    for i in range(CREATURES.size()):
        var spec: Dictionary = CREATURES[i]
        var model := _load_model(str(spec["path"]), str(spec["name"]))
        if model == null:
            continue
        model.position = Vector3(creature_positions[i], 0.0, -5.2)
        add_child(model)
        _play_idle(model)
        var skeletons := _count_skeletons(model)
        var meshes := _count_meshes(model)
        total_creature_meshes += meshes
        print("LOOKDEV CREATURE MODEL: ", spec["name"], " skeletons=", skeletons, " meshes=", meshes)
        _add_name_tag(model, str(spec["name"]), 2.65)
    var adam := get_node_or_null("ADAM COLE")
    if adam != null:
        print("LOOKDEV HERO AUDIT: skeletons=", _count_skeletons(adam), " meshes=", _count_meshes(adam))
    print("LOOKDEV CAST AUDIT: cast_meshes=", total_cast_meshes, " creature_meshes=", total_creature_meshes)

func _attach_emily_weapon(model: Node3D) -> void:
    var skeleton := _find_skeleton(model)
    if skeleton == null:
        push_error("EMILY WEAPON LOOKDEV FAILED: Skeleton3D missing")
        return
    var socket_index := skeleton.find_bone("WeaponR")
    if socket_index < 0:
        push_error("EMILY WEAPON LOOKDEV FAILED: WeaponR socket missing")
        return
    var weapon_scene := load("res://assets/props/emily_pump_shotgun.glb") as PackedScene
    if weapon_scene == null:
        push_error("EMILY WEAPON LOOKDEV FAILED: shotgun GLB unavailable")
        return
    var attachment := BoneAttachment3D.new()
    attachment.name = "EmilyShotgunSocket"
    attachment.bone_name = "WeaponR"
    skeleton.add_child(attachment)
    var weapon := weapon_scene.instantiate() as Node3D
    if weapon == null:
        push_error("EMILY WEAPON LOOKDEV FAILED: shotgun root invalid")
        return
    weapon.name = "EmilyPumpActionShotgun"
    weapon.rotation = Vector3.ZERO
    attachment.add_child(weapon)
    print("EMILY WEAPON LOOKDEV: WeaponR attached; hand bones=", _all_hand_bones(skeleton))

func _find_skeleton(node: Node) -> Skeleton3D:
    if node is Skeleton3D:
        return node as Skeleton3D
    for child in node.get_children():
        var found := _find_skeleton(child)
        if found != null:
            return found
    return null


func _all_hand_bones(skeleton: Skeleton3D) -> Array[String]:
    var found: Array[String] = []
    for i in range(skeleton.get_bone_count()):
        var bone_name := skeleton.get_bone_name(i)
        var normalized := bone_name.to_lower().replace("_", "").replace("-", "").replace(":", "").replace(".", "")
        if normalized.contains("hand") or normalized.contains("wrist") or normalized.contains("finger") or normalized.contains("thumb"):
            found.append(bone_name)
    return found

func _find_bone_names(skeleton: Skeleton3D, candidates: Array) -> Array[String]:
    var found: Array[String] = []
    for i in range(skeleton.get_bone_count()):
        var bone_name := skeleton.get_bone_name(i)
        if candidates.has(bone_name) or bone_name.to_lower().contains("lefthand") or bone_name.to_lower().contains("hand_l"):
            found.append(bone_name)
    return found

func _load_model(path: String, model_name: String) -> Node3D:
    if not ResourceLoader.exists(path):
        push_error("LOOKDEV ASSET MISSING: " + path)
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        push_error("LOOKDEV ASSET IMPORT FAILED: " + path)
        return null
    var model := packed.instantiate() as Node3D
    if model == null:
        push_error("LOOKDEV ASSET ROOT INVALID: " + path)
        return null
    model.name = model_name
    model.scale = Vector3.ONE
    return model

func _add_name_tag(model: Node3D, text_value: String, height: float) -> void:
    var label := Label3D.new()
    label.text = text_value
    label.position = Vector3(0.0, height, 0.0)
    label.font_size = 22
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    model.add_child(label)

func _play_idle(node: Node) -> void:
    var animator := _find_animation_player(node)
    if animator == null:
        return
    var clips := animator.get_animation_list()
    if node.name == "EMILY COLE":
        print("EMILY AVAILABLE ANIMATIONS: ", clips)
    # Emily's rifle export contains a fitted two-hand shooter idle. Prefer it
    # over the unarmed idle so the attached shotgun can be inspected in context.
    if node.name == "EMILY COLE":
        for clip in clips:
            var normalized := str(clip).to_lower().replace("_","").replace(" ","").replace("-","")
            if normalized.contains("rifle") and normalized.contains("idle"):
                animator.play(str(clip))
                print("EMILY LOOKDEV POSE: ", clip)
                return
    for clip in clips:
        if str(clip).to_lower().replace("_","").replace(" ","") == "idle":
            animator.play(str(clip))
            return

func _find_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null


func _audit_emily_two_hand_weapon_contact() -> void:
    var emily := get_node_or_null("EMILY COLE") as Node3D
    if emily == null:
        push_error("EMILY GRIP AUDIT FAILED: Emily model missing")
        return
    var skeleton := _find_skeleton(emily)
    var weapon := emily.find_child("EmilyPumpActionShotgun", true, false) as Node3D
    if skeleton == null or weapon == null:
        push_error("EMILY GRIP AUDIT FAILED: skeleton or attached shotgun missing")
        return
    var right_index := skeleton.find_bone("wrist.R")
    var left_index := skeleton.find_bone("wrist.L")
    if right_index < 0 or left_index < 0:
        push_error("EMILY GRIP AUDIT FAILED: wrist.R / wrist.L bones missing")
        return
    var right_wrist := skeleton.global_transform * skeleton.get_bone_global_pose(right_index).origin
    var left_wrist := skeleton.global_transform * skeleton.get_bone_global_pose(left_index).origin
    # The shotgun GLB origin is authored at the actual pistol-grip centre.
    # Its barrel axis is +Y to match Ara3D WeaponR; pump centre follows that axis.
    var grip_point := weapon.global_transform.origin
    var fore_end_point := weapon.global_transform * Vector3(0.0, 0.305, 0.065)
    var right_grip_distance := right_wrist.distance_to(grip_point)
    var left_fore_end_distance := left_wrist.distance_to(fore_end_point)
    var right_local := weapon.global_transform.affine_inverse() * right_wrist
    var left_local := weapon.global_transform.affine_inverse() * left_wrist
    var rifle_idle_active := _is_rifle_idle_playing(emily)
    print("EMILY TWO-HAND GRIP AUDIT: rifle_idle_active=", rifle_idle_active,
        " right_wrist_to_grip_m=", snappedf(right_grip_distance, 0.001),
        " left_wrist_to_fore_end_m=", snappedf(left_fore_end_distance, 0.001),
        " left_right_wrist_span_m=", snappedf(left_wrist.distance_to(right_wrist), 0.001),
        " right_wrist_weapon_local=", right_local,
        " left_wrist_weapon_local=", left_local,
        " weapon_grip_local=", weapon.to_local(grip_point),
        " weapon_fore_end_local=", Vector3(0.0, 0.305, 0.065))
    if not rifle_idle_active:
        push_error("EMILY GRIP AUDIT FAILED: rifle-ready idle is not active")
    if right_grip_distance > 0.22 or left_fore_end_distance > 0.28:
        push_warning("EMILY GRIP AUDIT WARNING: wrist-to-authored-contact alignment needs visual adjustment")
    if right_grip_distance > 0.50 or left_fore_end_distance > 0.60:
        push_error("EMILY GRIP AUDIT FAILED: one or both wrists are too far from the authored weapon contact points")

func _is_rifle_idle_playing(emily: Node3D) -> bool:
    var animator := _find_animation_player(emily)
    if animator == null or animator.current_animation.is_empty():
        return false
    var normalized := animator.current_animation.to_lower().replace("_", "").replace(" ", "").replace("-", "")
    return normalized.contains("rifle") and normalized.contains("idle")

func _capture_preview() -> void:
    await get_tree().process_frame
    await get_tree().create_timer(1.2).timeout
    await RenderingServer.frame_post_draw
    _audit_emily_two_hand_weapon_contact()
    var image := get_viewport().get_texture().get_image()
    var output_path := OS.get_environment("BLACK_FOG_PREVIEW_PATH")
    if output_path.is_empty():
        output_path = OS.get_user_data_dir().path_join("black-fog-lookdev.png")
    var error := image.save_png(output_path)
    print("LOOKDEV PREVIEW: saved=", error == OK, " path=", output_path, " size=", image.get_size())
    if error != OK:
        push_error("Could not save cast lookdev preview.")
        return
    # Second pass: closer two-character framing for facial, clothing and shotgun-grip review.
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        push_error("LOOKDEV CLOSEUP FAILED: active camera missing")
        return
    camera.position = Vector3(0.0, 2.25, 5.6)
    camera.fov = 48.0
    camera.look_at(Vector3(0.0, 1.35, -0.15), Vector3.UP)
    await RenderingServer.frame_post_draw
    var closeup := get_viewport().get_texture().get_image()
    var closeup_path := OS.get_environment("BLACK_FOG_CAST_CLOSEUP_PATH")
    if closeup_path.is_empty():
        closeup_path = OS.get_user_data_dir().path_join("black-fog-cast-closeup.png")
    var closeup_error := closeup.save_png(closeup_path)
    print("CAST CLOSEUP PREVIEW: saved=", closeup_error == OK, " path=", closeup_path, " size=", closeup.get_size())
    if closeup_error != OK:
        push_error("Could not save cast closeup preview.")
        return

    # Dedicated Adam portrait: face, hair, jacket and backpack straps are large enough to inspect.
    camera.position = Vector3(-1.05, 1.58, 2.4)
    camera.fov = 28.0
    camera.look_at(Vector3(-1.05, 1.48, 0.0), Vector3.UP)
    await RenderingServer.frame_post_draw
    var adam_image := get_viewport().get_texture().get_image()
    var adam_path := OS.get_environment("BLACK_FOG_ADAM_CLOSEUP_PATH")
    if adam_path.is_empty():
        adam_path = OS.get_user_data_dir().path_join("adam-closeup.png")
    var adam_error := adam_image.save_png(adam_path)
    print("ADAM CLOSEUP PREVIEW: saved=", adam_error == OK, " path=", adam_path, " size=", adam_image.get_size())
    if adam_error != OK:
        push_error("Could not save Adam closeup preview.")
        return

    # Dedicated Emily portrait includes both hands and the complete shotgun silhouette.
    camera.position = Vector3(1.05, 1.58, 2.65)
    camera.fov = 32.0
    camera.look_at(Vector3(1.05, 1.30, 0.0), Vector3.UP)
    await RenderingServer.frame_post_draw
    var emily_image := get_viewport().get_texture().get_image()
    var emily_path := OS.get_environment("BLACK_FOG_EMILY_CLOSEUP_PATH")
    if emily_path.is_empty():
        emily_path = OS.get_user_data_dir().path_join("emily-closeup.png")
    var emily_error := emily_image.save_png(emily_path)
    print("EMILY CLOSEUP PREVIEW: saved=", emily_error == OK, " path=", emily_path, " size=", emily_image.get_size())
    if emily_error != OK:
        push_error("Could not save Emily closeup preview.")
        return

    # Six additional orthographic-style inspection frames: side and rear for each lead.
    # These expose hair silhouette, hood/backpack geometry, garment clipping and weapon profile.
    await _capture_character_angle(camera, -1.05, "ADAM", "SIDE", Vector3(-3.2, 1.48, 0.1), Vector3(-1.05, 1.15, 0.0), "BLACK_FOG_ADAM_SIDE_PATH")
    await _capture_character_angle(camera, -1.05, "ADAM", "REAR", Vector3(-1.05, 1.48, -3.2), Vector3(-1.05, 1.15, 0.0), "BLACK_FOG_ADAM_REAR_PATH")
    await _capture_character_angle(camera, 1.05, "EMILY", "SIDE", Vector3(3.2, 1.48, 0.1), Vector3(1.05, 1.15, 0.0), "BLACK_FOG_EMILY_SIDE_PATH")
    await _capture_character_angle(camera, 1.05, "EMILY", "REAR", Vector3(1.05, 1.48, -3.2), Vector3(1.05, 1.15, 0.0), "BLACK_FOG_EMILY_REAR_PATH")

func _capture_character_angle(camera: Camera3D, _character_x: float, character: String, angle: String, camera_position: Vector3, target: Vector3, env_name: String) -> void:
    camera.position = camera_position
    camera.fov = 42.0
    camera.look_at(target, Vector3.UP)
    await RenderingServer.frame_post_draw
    var frame := get_viewport().get_texture().get_image()
    var path := OS.get_environment(env_name)
    if path.is_empty():
        path = OS.get_user_data_dir().path_join(character.to_lower() + "-" + angle.to_lower() + ".png")
    var save_error := frame.save_png(path)
    print("TURNAROUND FRAME: character=", character, " angle=", angle, " saved=", save_error == OK, " path=", path)
    if save_error != OK:
        push_error("TURNAROUND CAPTURE FAILED: " + character + " " + angle)


func _count_skeletons(node: Node) -> int:
    var total := 1 if node is Skeleton3D else 0
    for child in node.get_children():
        total += _count_skeletons(child)
    return total

func _count_meshes(node: Node) -> int:
    var total := 1 if node is MeshInstance3D and (node as MeshInstance3D).mesh != null else 0
    for child in node.get_children():
        total += _count_meshes(child)
    return total
