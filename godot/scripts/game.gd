extends Node3D

# The Fog Ω — visual upgrade, mobile-first third-person scene
const WALK_SPEED := 3.4
const LOOK_SENSITIVITY := 0.0035
const WORLD_SIZE := 180.0
const RUN_SPEED := 5.4
const CLUE_COUNT := 3

var clue_nodes: Array[Node3D] = []
var clue_titles: Array[String] = ["وشاحها الأحمر", "رسالة ممزقة", "صورتكما القديمة"]
var clues_found := 0
var collected_evidence: Array[String] = []
var evidence_panel: PanelContainer
var evidence_text: Label
var combat_button: Button
var defend_button: Button
var dodge_button: Button
var evidence_button: Button
var is_defending := false
var dodge_cooldown := 0.0
var dodge_invulnerability := 0.0
var dodge_direction := Vector3.ZERO
var monster_stun_timer := 0.0
var monster_hits := 0
var combat_feedback_clock := 0.0
var nearby_clue: Node3D
var monster: CharacterBody3D
var monster_active := false
var game_finished := false
var is_running := false
var objective_label: Label
var prompt_label: Label
var interaction_button: Button
var run_button: Button
var ending_panel: ColorRect
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var walk_clock := 0.0
var event_is_interaction_requested := false
var message_clock := 0.0
var default_status := "THE FOG  •  ابحث عن أثرها"
var horror_environment: Environment
var moon_light: DirectionalLight3D
var horror_clock := 0.0
var camera_bob_clock := 0.0
var clue_revelations: Array[String] = [
    "الوشاح ما زال دافئاً... وعلى طرفه رائحة دخان. تتذكر مريم وهي تقول: إذا سمعت صوتي في الضباب، فلا تتبعني.",
    "الرسالة مكتوبة بخط يدك، ومؤرخة بتاريخ الغد: «لم تختفِ مريم. أنت الذي أغلقت الباب وتركتها في الداخل». أسفلها عنوان المستشفى القديم.",
    "في الصورة تقف مريم أمام المنزل، لكن انعكاس النافذة يُظهر أنك تقف وحدك. وعلى ظهر الصورة جملة: «هذه ليست المرة الأولى التي تعود فيها»."
]

var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var flashlight: SpotLight3D
var pitch := -0.10
var touch_move := Vector2.ZERO
var touch_origin := Vector2.ZERO
var look_finger := -1
var move_finger := -1
var flashlight_on := true
var status_label: Label
var time_of_day := 0.0
var title_overlay: ColorRect
var pause_overlay: ColorRect
var ending_overlay: ColorRect
var monster_recover_timer := 0.0
var ambient_player: AudioStreamPlayer
var player_visual: Node3D
var player_animation: AnimationPlayer
var monster_visual: Node3D
var monster_animation: AnimationPlayer
var stamina := 100.0
var flashlight_charge := 100.0
var collected_batteries := 0
var stats_label: Label
var pickup_nodes: Array[Node3D] = []
var pickup_types: Array[String] = []
var nearby_pickup: Node3D
var monster_state := "dormant"
var monster_state_timer := 0.0
var monster_last_known_position := Vector3.ZERO
var patrol_index := 0
var imported_tree_count := 0
var imported_house_count := 0
var imported_model_mesh_count := 0
var patrol_points: Array[Vector3] = [Vector3(-25, 0.15, -32), Vector3(-35, 0.15, -12), Vector3(28, 0.15, -25), Vector3(34, 0.15, 20), Vector3(55, 0.15, -42), Vector3(-58, 0.15, 48), Vector3(62, 0.15, 54)]

func _ready() -> void:
    _build_world()
    _build_player()
    _build_ui()
    _build_story()
    _build_enemy()
    _build_overlay_ui()
    _start_ambient_audio()
    get_tree().paused = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.012, 0.025, 0.055)
    sky_mat.sky_horizon_color = Color(0.12, 0.16, 0.20)
    sky_mat.ground_bottom_color = Color(0.025, 0.035, 0.04)
    sky_mat.ground_horizon_color = Color(0.09, 0.11, 0.12)
    sky_mat.sun_angle_max = 8.0
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.82
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.2
    env.fog_enabled = true
    env.fog_light_color = Color(0.29, 0.34, 0.40)
    env.fog_density = 0.0075
    horror_environment = env
    env.fog_sky_affect = 0.86
    env.adjustment_enabled = true
    env.adjustment_contrast = 1.12
    env.adjustment_saturation = 0.82
    world_env.environment = env
    add_child(world_env)

    moon_light = DirectionalLight3D.new()
    var moon := moon_light
    moon.rotation_degrees = Vector3(-42, -32, 0)
    moon.light_color = Color(0.62, 0.72, 0.92)
    moon.light_energy = 1.05
    moon.shadow_enabled = true
    moon.directional_shadow_max_distance = 38.0
    moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    add_child(moon)

    _make_ground()
    _make_road(Vector3(0, 0.015, 0), Vector3(6.0, 0.08, WORLD_SIZE), Color(0.105, 0.115, 0.12))
    _make_road(Vector3(0, 0.02, -17), Vector3(58, 0.09, 5.0), Color(0.12, 0.125, 0.125))
    _make_road(Vector3(-16, 0.02, 8), Vector3(4.0, 0.09, 36), Color(0.12, 0.125, 0.125))
    _make_road(Vector3(42, 0.02, -17), Vector3(4.0, 0.09, 78), Color(0.10, 0.11, 0.115))
    _make_road(Vector3(-43, 0.02, 27), Vector3(72, 0.09, 4.0), Color(0.10, 0.11, 0.115))

    _make_house(Vector3(-11, 0, -11), Vector3(8, 5.0, 8), Color(0.30, 0.27, 0.23), 0)
    _make_house(Vector3(12, 0, -20), Vector3(9, 5.6, 8), Color(0.25, 0.27, 0.28), 1)
    _make_house(Vector3(-14, 0, 14), Vector3(9, 5.0, 10), Color(0.32, 0.28, 0.23), 2)
    _make_house(Vector3(13, 0, 15), Vector3(8, 4.8, 9), Color(0.25, 0.27, 0.25), 3)
    _make_house(Vector3(-30, 0, -31), Vector3(10, 5.3, 9), Color(0.27, 0.25, 0.22), 4)
    _make_house(Vector3(31, 0, 30), Vector3(9, 5.0, 10), Color(0.28, 0.25, 0.22), 5)
    # Outer districts: a chapel, ranger cabin and isolated farmstead expand the walkable map.
    _make_house(Vector3(55, 0, -42), Vector3(10, 5.5, 9), Color(0.24, 0.25, 0.27), 2)
    _make_house(Vector3(-58, 0, 48), Vector3(11, 5.2, 10), Color(0.29, 0.24, 0.20), 1)
    _make_house(Vector3(62, 0, 54), Vector3(9, 5.0, 9), Color(0.26, 0.27, 0.25), 0)

    # Denser woodland perimeter while preserving the village play space.
    for i in range(118):
        var x := float((i * 67) % 176) - 88.0
        var z := float((i * 91) % 176) - 88.0
        var outside_center: bool = absf(x) > 22.0 or absf(z) > 28.0
        var away_from_roads: bool = absf(x) > 5.5 and absf(x + 16.0) > 3.5
        if outside_center and away_from_roads:
            _make_tree(Vector3(x, 0, z), 0.82 + float(i % 6) * 0.11)

    _make_lamppost(Vector3(-5.0, 0, -8))
    _make_lamppost(Vector3(5.0, 0, -25))
    _make_lamppost(Vector3(-5.0, 0, 13))
    _make_lamppost(Vector3(-18.0, 0, -17))
    _make_lamppost(Vector3(42.0, 0, -22))
    _make_lamppost(Vector3(-44.0, 0, 26))
    _populate_village_details()
    print("ASSET AUDIT: houses=", imported_house_count, " trees=", imported_tree_count, " mesh_instances=", imported_model_mesh_count)
    if imported_house_count < 6:
        push_error("ASSET AUDIT FAILED: not all six imported houses have valid geometry.")
    if imported_tree_count < 20:
        push_error("ASSET AUDIT FAILED: fewer than twenty imported trees have valid geometry.")
    if imported_model_mesh_count < 30:
        push_error("ASSET AUDIT FAILED: imported geometry count is unexpectedly low.")

func _make_ground() -> void:
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(WORLD_SIZE, WORLD_SIZE)
    ground.mesh = plane
    ground.position.y = -0.08
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
    vec2 p = UV * 150.0;
    float n = noise(p * 0.35) * 0.55 + noise(p * 1.7) * 0.25 + noise(p * 7.0) * 0.20;
    vec3 soil = mix(vec3(0.075, 0.083, 0.073), vec3(0.19, 0.18, 0.145), n);
    float flecks = step(0.91, noise(p * 18.0));
    ALBEDO = soil + vec3(flecks * 0.035);
    ROUGHNESS = 0.96;
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    ground.material_override = mat
    add_child(ground)
    var body := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(WORLD_SIZE, 0.3, WORLD_SIZE)
    collision.shape = shape
    body.position.y = -0.23
    body.add_child(collision)
    add_child(body)

func _mat(color: Color, roughness := 0.9, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _make_box(label: String, pos: Vector3, size: Vector3, material: Material, collision := false) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.position = pos
    instance.material_override = material
    add_child(instance)
    if collision:
        var body := StaticBody3D.new()
        body.position = pos
        var cs := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = size
        cs.shape = box
        body.add_child(cs)
        add_child(body)
    return instance

func _make_road(pos: Vector3, size: Vector3, color: Color) -> void:
    _make_box("Worn village road", pos, size, _weathered_material(color, 5.0), false)

func _weathered_material(base: Color, scale: float) -> ShaderMaterial:
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base_color : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform float detail_scale = 4.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
    float n = noise(UV * detail_scale) * 0.55 + noise(UV * detail_scale * 7.0) * 0.3 + noise(UV * detail_scale * 23.0) * 0.15;
    float stains = smoothstep(0.48, 0.82, noise(UV * detail_scale * 2.0 + vec2(8.1, 2.7)));
    vec3 color = base_color.rgb * (0.72 + n * 0.5);
    color *= 1.0 - stains * 0.16;
    ALBEDO = color;
    ROUGHNESS = 0.92;
}
"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    mat.set_shader_parameter("base_color", base)
    mat.set_shader_parameter("detail_scale", scale)
    return mat

func _populate_village_details() -> void:
    # Broken stone edging, fences, utility poles and scattered debris give the
    # village a lived-in scale instead of a collection of empty primitive blocks.
    var stone := _weathered_material(Color(0.22, 0.22, 0.20), 8.0)
    var wood := _weathered_material(Color(0.16, 0.105, 0.065), 11.0)
    var metal := _mat(Color(0.075, 0.085, 0.09), 0.52, 0.65)

    for i in range(18):
        var x := -24.0 + float(i) * 2.8
        if i % 3 != 1:
            _make_box("Broken roadside stone", Vector3(x, 0.22, -4.8), Vector3(2.2, 0.42, 0.5), stone)
            _make_box("Broken roadside stone", Vector3(x, 0.18, 4.8), Vector3(1.7, 0.34, 0.42), stone)

    # Timber fence beside the last house.
    for i in range(13):
        var x := 17.0 + float(i) * 0.85
        _make_box("Fence post", Vector3(x, 0.72, 20.0), Vector3(0.14, 1.45, 0.14), wood)
    _make_box("Fence rail", Vector3(22.1, 0.55, 20.0), Vector3(10.8, 0.12, 0.12), wood)
    _make_box("Fence rail", Vector3(22.1, 1.05, 20.0), Vector3(10.8, 0.12, 0.12), wood)

    # Utility poles and sagging-looking cable segments.
    for p in [Vector3(-22, 0, -2), Vector3(22, 0, -2), Vector3(22, 0, 26)]:
        var pole := MeshInstance3D.new()
        var pm := CylinderMesh.new()
        pm.top_radius = 0.10
        pm.bottom_radius = 0.16
        pm.height = 7.0
        pole.mesh = pm
        pole.position = p + Vector3(0, 3.5, 0)
        pole.material_override = wood
        add_child(pole)
        _make_box("Utility crossbar", p + Vector3(0, 6.7, 0), Vector3(1.25, 0.12, 0.12), metal)

    # Rusted drums and discarded crates near the alley.
    for i in range(4):
        var drum := MeshInstance3D.new()
        var dm := CylinderMesh.new()
        dm.top_radius = 0.34
        dm.bottom_radius = 0.34
        dm.height = 0.85
        drum.mesh = dm
        drum.position = Vector3(-7.0 + float(i) * 1.1, 0.43, -5.8)
        drum.rotation_degrees.y = float(i) * 17.0
        drum.material_override = _weathered_material(Color(0.22, 0.12, 0.075), 14.0)
        add_child(drum)
    _make_box("Abandoned wooden crate", Vector3(7.5, 0.38, -7.0), Vector3(0.85, 0.76, 0.85), wood)
    _make_box("Abandoned wooden crate", Vector3(8.35, 0.28, -7.3), Vector3(0.62, 0.56, 0.62), wood)

func _remove_empty_mesh_instances(node: Node) -> int:
    # Some imported GLB scenes contain placeholder MeshInstance3D nodes with no mesh.
    # Remove them before attaching the scene to the live tree; the headless renderer
    # otherwise reports mesh_get_surface_count(null) during scene teardown.
    var removed := 0
    for child in node.get_children():
        removed += _remove_empty_mesh_instances(child)
        if child is MeshInstance3D and (child as MeshInstance3D).mesh == null:
            node.remove_child(child)
            child.free()
            removed += 1
    return removed

func _count_model_meshes(node: Node) -> int:
    var count := 0
    if node is MeshInstance3D:
        var mesh_instance := node as MeshInstance3D
        if mesh_instance.mesh != null and mesh_instance.mesh.get_surface_count() > 0:
            count += 1
    for child in node.get_children():
        count += _count_model_meshes(child)
    return count

func _instantiate_model(path: String, parent: Node, pos: Vector3, model_scale: Vector3, node_name: String) -> Node3D:
    if not ResourceLoader.exists(path):
        push_error("MODEL FILE MISSING: " + path)
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        push_error("MODEL SCENE IMPORT FAILED: " + path)
        return null
    var instance := packed.instantiate() as Node3D
    if instance == null:
        push_error("MODEL ROOT IS NOT NODE3D: " + path)
        return null
    var empty_mesh_nodes := _remove_empty_mesh_instances(instance)
    if empty_mesh_nodes > 0:
        print("MODEL SANITIZE: removed ", empty_mesh_nodes, " empty mesh placeholder(s) from ", path)
    var mesh_count := _count_model_meshes(instance)
    if mesh_count <= 0:
        push_error("MODEL HAS NO VALID MESH GEOMETRY: " + path)
        instance.free()
        return null
    imported_model_mesh_count += mesh_count
    print("MODEL GEOMETRY VERIFIED: ", path, " | MeshInstance3D count: ", mesh_count)
    instance.name = node_name
    instance.position = pos
    instance.scale = model_scale
    parent.add_child(instance)
    return instance

# Normalize imported GLB meshes to consistent real-world dimensions.
func _fit_model_to_height(model: Node3D, target_height: float) -> void:
    var combined := AABB()
    var has_geometry := false
    var stack: Array[Node] = [model]
    while not stack.is_empty():
        var current: Node = stack.pop_back()
        if current is MeshInstance3D:
            var mesh_instance := current as MeshInstance3D
            if mesh_instance.mesh != null:
                var box := mesh_instance.get_aabb()
                for x in [box.position.x, box.end.x]:
                    for y in [box.position.y, box.end.y]:
                        for z in [box.position.z, box.end.z]:
                            var p := model.global_transform.affine_inverse() * (mesh_instance.global_transform * Vector3(x, y, z))
                            if not has_geometry:
                                combined = AABB(p, Vector3.ZERO)
                                has_geometry = true
                            else:
                                combined = combined.expand(p)
        for child in current.get_children():
            stack.append(child)
    if not has_geometry or combined.size.y <= 0.001:
        push_warning("Cannot normalize imported model: " + model.name)
        return
    var factor := target_height / combined.size.y
    model.scale = Vector3.ONE * factor
    model.position += Vector3(-combined.get_center().x, -combined.position.y, -combined.get_center().z) * factor
    print("MODEL FIT VERIFIED: ", model.name, " height=", snappedf(combined.size.y * factor, 0.01))

func _enhance_hero_materials(root: Node) -> void:
    # Preserve the artist's albedo/normal textures while making cloth and skin
    # respond more naturally to the village's low-key lighting.
    for child in root.get_children():
        if child is MeshInstance3D:
            var mesh_instance := child as MeshInstance3D
            if mesh_instance.mesh != null:
                for surface in range(mesh_instance.mesh.get_surface_count()):
                    var source := mesh_instance.get_active_material(surface)
                    if source is StandardMaterial3D:
                        var material := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
                        material.roughness = clampf(material.roughness, 0.62, 0.92)
                        material.metallic = minf(material.metallic, 0.08)
                        mesh_instance.set_surface_override_material(surface, material)
        _enhance_hero_materials(child)

func _add_hero_field_gear(root: Node3D) -> void:
    # Subtle survival gear helps the protagonist read as a person exploring
    # abandoned buildings, without replacing the imported body or its rig.
    var pack := MeshInstance3D.new()
    pack.name = "Worn field backpack"
    var pack_mesh := BoxMesh.new()
    pack_mesh.size = Vector3(0.34, 0.46, 0.17)
    pack.mesh = pack_mesh
    pack.position = Vector3(0.0, 1.13, 0.19)
    var pack_material := _mat(Color(0.075, 0.065, 0.047), 0.96)
    pack.material_override = pack_material
    root.add_child(pack)

    for side in [-1.0, 1.0]:
        var strap := MeshInstance3D.new()
        strap.name = "Backpack shoulder strap"
        var strap_mesh := BoxMesh.new()
        strap_mesh.size = Vector3(0.075, 0.48, 0.055)
        strap.mesh = strap_mesh
        strap.position = Vector3(side * 0.19, 1.35, 0.035)
        strap.rotation.z = side * -0.16
        strap.material_override = pack_material
        root.add_child(strap)

    var pouch := MeshInstance3D.new()
    pouch.name = "Utility evidence pouch"
    var pouch_mesh := BoxMesh.new()
    pouch_mesh.size = Vector3(0.20, 0.15, 0.10)
    pouch.mesh = pouch_mesh
    pouch.position = Vector3(0.23, 0.79, -0.015)
    pouch.material_override = _mat(Color(0.12, 0.095, 0.06), 0.9)
    root.add_child(pouch)

func _find_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null

func _play_animation_if_available(animator: AnimationPlayer, animation_name: String) -> void:
    if animator == null:
        return
    var wanted := animation_name.to_lower()
    if wanted == "walk" and is_running:
        wanted = "run"
    for clip_name in animator.get_animation_list():
        var normalized := clip_name.to_lower()
        if normalized == wanted or (wanted == "idle" and normalized.contains("idle")) or (wanted == "walk" and normalized.contains("walk")) or (wanted == "run" and normalized.contains("run")):
            if animator.current_animation != clip_name:
                animator.play(clip_name, 0.18)
            animator.speed_scale = 0.58 if wanted == "walk" and normalized.contains("run") else 1.0
            return
    if animation_name == "walk":
        for clip_name in animator.get_animation_list():
            if clip_name.to_lower().contains("walk"):
                animator.play(clip_name, 0.18)
                return

func _apply_material_override_recursive(node: Node, material: Material) -> void:
    if node is GeometryInstance3D:
        (node as GeometryInstance3D).material_override = material
    for child in node.get_children():
        _apply_material_override_recursive(child, material)

func _add_house_collision(pos: Vector3, dimensions: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = "Imported house collision"
    body.position = pos
    add_child(body)
    var half_x := dimensions.x * 0.5
    var half_z := dimensions.z * 0.5
    var thickness := 0.35
    var door_width := 1.55
    _add_collision_box(body, Vector3(0, dimensions.y * 0.5, -half_z), Vector3(dimensions.x, dimensions.y, thickness))
    _add_collision_box(body, Vector3(-half_x, dimensions.y * 0.5, 0), Vector3(thickness, dimensions.y, dimensions.z))
    _add_collision_box(body, Vector3(half_x, dimensions.y * 0.5, 0), Vector3(thickness, dimensions.y, dimensions.z))
    var side_width := (dimensions.x - door_width) * 0.5
    _add_collision_box(body, Vector3(-(door_width + side_width) * 0.5, dimensions.y * 0.5, half_z), Vector3(side_width, dimensions.y, thickness))
    _add_collision_box(body, Vector3((door_width + side_width) * 0.5, dimensions.y * 0.5, half_z), Vector3(side_width, dimensions.y, thickness))

func _add_collision_box(parent: Node3D, local_pos: Vector3, box_size: Vector3) -> void:
    var shape_node := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = box_size
    shape_node.shape = shape
    shape_node.position = local_pos
    parent.add_child(shape_node)

func _make_house(pos: Vector3, size: Vector3, wall_color: Color, variant: int) -> void:
    # Mix old European rural architecture: Nordic timber, red country cottage,
    # and weathered stone cottages. All are real textured GLB assets.
    var house_path := "res://assets/village_house_lod1.glb"
    var house_scale := 0.62
    var collision_size := Vector3(6.7, 7.2, 7.2)
    if variant % 3 == 1:
        house_path = "res://assets/red_cottage_lod1.glb"
        house_scale = 0.82
        collision_size = Vector3(7.9, 6.1, 7.2)
    elif variant % 3 == 2:
        house_path = "res://assets/timber_frame_house_lod2.glb"
        house_scale = 0.62
        collision_size = Vector3(7.0, 5.5, 6.2)
    var imported_house := _instantiate_model(house_path, self, pos, Vector3.ONE * house_scale, "Imported old European cottage")
    if imported_house != null:
        imported_house_count += 1
        _fit_model_to_height(imported_house, collision_size.y)
        print("HOUSE MODEL LOADED: ", house_path)
        _add_house_collision(pos, collision_size)
        return
    push_warning("House asset unavailable; using procedural fallback: " + house_path)
    var wall := _weathered_material(wall_color, 2.8)
    var roof_mat := _weathered_material(Color(0.095, 0.105, 0.11), 9.0)
    var trim := _weathered_material(Color(0.13, 0.12, 0.105), 12.0)
    var front_z := pos.z + size.z * 0.5
    var back_z := pos.z - size.z * 0.5
    var side_x := pos.x - size.x * 0.5
    var right_x := pos.x + size.x * 0.5
    var wall_t := 0.28
    var door_w := 1.45
    # Four separate collision walls leave a real doorway and a walkable interior.
    _make_box("Rear plaster wall", Vector3(pos.x, size.y * 0.5, back_z), Vector3(size.x, size.y, wall_t), wall, true)
    _make_box("Left plaster wall", Vector3(side_x, size.y * 0.5, pos.z), Vector3(wall_t, size.y, size.z), wall, true)
    _make_box("Right plaster wall", Vector3(right_x, size.y * 0.5, pos.z), Vector3(wall_t, size.y, size.z), wall, true)
    var front_width := (size.x - door_w) * 0.5
    _make_box("Front wall left", Vector3(pos.x - (door_w + front_width) * 0.5, size.y * 0.5, front_z), Vector3(front_width, size.y, wall_t), wall, true)
    _make_box("Front wall right", Vector3(pos.x + (door_w + front_width) * 0.5, size.y * 0.5, front_z), Vector3(front_width, size.y, wall_t), wall, true)
    _make_box("Front wall above door", Vector3(pos.x, size.y - 1.42, front_z), Vector3(door_w, 2.84, wall_t), wall, true)

    # Roof planes, ridge cap and exposed timber fascia.
    var roof_left := _make_box("Sloped roof left", pos + Vector3(-size.x * 0.25, size.y + 0.72, 0), Vector3(size.x * 0.78, 0.24, size.z + 0.9), roof_mat)
    roof_left.rotation.z = -0.36
    var roof_right := _make_box("Sloped roof right", pos + Vector3(size.x * 0.25, size.y + 0.72, 0), Vector3(size.x * 0.78, 0.24, size.z + 0.9), roof_mat)
    roof_right.rotation.z = 0.36
    _make_box("Roof ridge", pos + Vector3(0, size.y + 1.43, 0), Vector3(0.22, 0.22, size.z + 1.05), trim)
    _make_box("Front door", pos + Vector3(0, 1.08, front_z + 0.18), Vector3(1.25, 2.16, 0.12), trim)
    _make_box("Door inset", pos + Vector3(0, 1.12, front_z + 0.25), Vector3(0.92, 1.72, 0.035), _weathered_material(Color(0.075, 0.052, 0.04), 16.0))
    _make_box("Door handle", pos + Vector3(0.42, 1.12, front_z + 0.30), Vector3(0.055, 0.10, 0.04), _mat(Color(0.55, 0.42, 0.20), 0.35, 0.65))
    for side in [-1.0, 1.0]:
        var wx: float = pos.x + side * size.x * 0.29
        _make_box("Window recess", Vector3(wx, 2.75, front_z + 0.17), Vector3(1.35, 1.25, 0.12), trim)
        var glass := StandardMaterial3D.new()
        glass.albedo_color = Color(0.055, 0.075, 0.085)
        glass.roughness = 0.3
        glass.metallic = 0.12
        glass.emission_enabled = true
        glass.emission = Color(0.22, 0.15, 0.075) if variant % 2 == 0 else Color(0.025, 0.045, 0.06)
        glass.emission_energy_multiplier = 0.35 if variant % 2 == 0 else 0.04
        _make_box("Old window glass", Vector3(wx, 2.75, front_z + 0.245), Vector3(1.05, 0.95, 0.035), glass)
        _make_box("Window vertical frame", Vector3(wx, 2.75, front_z + 0.28), Vector3(0.07, 1.0, 0.05), trim)
        _make_box("Window horizontal frame", Vector3(wx, 2.75, front_z + 0.29), Vector3(1.05, 0.07, 0.05), trim)
    _make_box("Stone foundation", pos + Vector3(0, 0.12, 0), Vector3(size.x + 0.25, 0.25, size.z + 0.25), _mat(Color(0.16, 0.16, 0.15)))
    _make_box("Doorstep", pos + Vector3(0, 0.12, size.z * 0.5 + 0.55), Vector3(1.8, 0.24, 0.8), _mat(Color(0.25, 0.24, 0.21)))
func _make_tree(pos: Vector3, scale_factor: float) -> void:
    var use_dead_tree := int(abs(pos.x * 3.0 + pos.z * 5.0)) % 4 == 0
    var tree_path := "res://assets/spooky_tree_lod2.glb" if use_dead_tree else "res://assets/norway_spruce_lod2.glb"
    var tree_scale := 0.72 if use_dead_tree else 0.36
    var imported_tree := _instantiate_model(tree_path, self, pos, Vector3.ONE * tree_scale * scale_factor, "Imported village tree")
    if imported_tree != null:
        imported_tree_count += 1
        _fit_model_to_height(imported_tree, (8.5 if use_dead_tree else 9.5) * scale_factor)
        print("TREE MODEL LOADED: ", tree_path)
        imported_tree.rotation.y = deg_to_rad(float(int(abs(pos.x * 11.0 + pos.z * 7.0)) % 360))
        return
    var bark := _weathered_material(Color(0.105, 0.068, 0.045), 13.0)
    var leaf_colors := [Color(0.035, 0.065, 0.047), Color(0.045, 0.078, 0.052), Color(0.055, 0.083, 0.055), Color(0.028, 0.052, 0.041)]
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.10 * scale_factor
    trunk_mesh.bottom_radius = 0.30 * scale_factor
    trunk_mesh.height = 4.8 * scale_factor
    trunk.mesh = trunk_mesh
    trunk.position = pos + Vector3(0, 2.4 * scale_factor, 0)
    trunk.material_override = bark
    add_child(trunk)
    for branch_index in range(5):
        var angle := float(branch_index) * TAU / 5.0 + 0.35
        var branch := MeshInstance3D.new()
        var branch_mesh := CylinderMesh.new()
        branch_mesh.top_radius = 0.035 * scale_factor
        branch_mesh.bottom_radius = 0.095 * scale_factor
        branch_mesh.height = 2.0 * scale_factor
        branch.mesh = branch_mesh
        var outward := Vector3(cos(angle), 0.8, sin(angle)).normalized()
        branch.position = pos + Vector3(0, 2.7 * scale_factor, 0) + outward * 0.72 * scale_factor
        branch.look_at(branch.position + outward, Vector3.UP)
        branch.material_override = bark
        add_child(branch)
    for j in range(13):
        var crown := MeshInstance3D.new()
        var foliage := SphereMesh.new()
        foliage.radius = 0.78 * scale_factor
        foliage.height = 1.65 * scale_factor
        foliage.radial_segments = 12
        foliage.rings = 8
        crown.mesh = foliage
        var angle := float(j) * 2.399
        var ring := 0.45 + float(j % 4) * 0.34
        crown.position = pos + Vector3(cos(angle) * ring * scale_factor, (3.15 + float(j % 5) * 0.34) * scale_factor, sin(angle) * ring * scale_factor)
        crown.scale = Vector3(1.0 + float(j % 3) * 0.13, 0.72 + float(j % 2) * 0.18, 0.92 + float(j % 4) * 0.06)
        crown.material_override = _mat(leaf_colors[j % leaf_colors.size()])
        add_child(crown)
func _make_lamppost(pos: Vector3) -> void:
    var pole := MeshInstance3D.new()
    var pole_mesh := CylinderMesh.new()
    pole_mesh.top_radius = 0.045
    pole_mesh.bottom_radius = 0.085
    pole_mesh.height = 5.1
    pole.mesh = pole_mesh
    pole.position = pos + Vector3(0, 2.55, 0)
    pole.material_override = _mat(Color(0.075, 0.085, 0.09), 0.55, 0.55)
    add_child(pole)
    _make_box("Lamp arm", pos + Vector3(0.35, 4.9, 0), Vector3(0.8, 0.07, 0.07), _mat(Color(0.07, 0.08, 0.085), 0.5, 0.5))
    var bulb := OmniLight3D.new()
    bulb.position = pos + Vector3(0.55, 4.75, 0)
    bulb.light_color = Color(1.0, 0.72, 0.40)
    bulb.light_energy = 1.0
    bulb.omni_range = 10.0
    bulb.shadow_enabled = true
    add_child(bulb)
    var bulb_mesh := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.16
    sphere.height = 0.28
    bulb_mesh.mesh = sphere
    bulb_mesh.position = bulb.position
    var glow := StandardMaterial3D.new()
    glow.albedo_color = Color(1.0, 0.75, 0.42)
    glow.emission_enabled = true
    glow.emission = Color(1.0, 0.55, 0.22)
    glow.emission_energy_multiplier = 2.0
    bulb_mesh.material_override = glow
    add_child(bulb_mesh)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, -0.10, 24)
    add_child(player)
    var capsule := CollisionShape3D.new()
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.34
    capsule_shape.height = 1.72
    capsule.shape = capsule_shape
    capsule.position.y = 0.88
    player.add_child(capsule)
    player.floor_snap_length = 0.28
    player.floor_stop_on_slope = true
    player.floor_constant_speed = true
    player_visual = _instantiate_model("res://assets/hero_casual_man.glb", player, Vector3.ZERO, Vector3.ONE, "Hero - textured rigged human")
    if player_visual == null:
        push_error("HERO MODEL FAILED TO LOAD: hero_casual_man.glb. Check the asset download and import step.")
    else:
        print("HERO MODEL LOADED: ", player_visual.get_class(), " / ", player_visual.name, " / textured rigged human")
    if player_visual != null:
        _fit_model_to_height(player_visual, 1.80)
        player_visual.rotation.y = PI
        player_animation = _find_animation_player(player_visual)
        _enhance_hero_materials(player_visual)
        _add_hero_field_gear(player_visual)
        _play_animation_if_available(player_animation, "idle")
    else:
        # Detailed low-poly fallback with human proportions and readable face.
        # This is used only if the rigged GLB cannot be imported at runtime.
        var coat_mat := _mat(Color(0.045, 0.065, 0.082), 0.94)
        var trouser_mat := _mat(Color(0.025, 0.032, 0.041), 0.98)
        var skin_mat := _mat(Color(0.42, 0.30, 0.23), 0.88)
        var leather_mat := _mat(Color(0.075, 0.043, 0.028), 0.82)
        var coat := _player_part(player, Vector3(0, 1.12, 0), Vector3(0.48, 0.92, 0.31), Color(0.045, 0.065, 0.082), "Long weathered coat")
        coat.material_override = coat_mat
        _player_part(player, Vector3(0, 0.69, 0), Vector3(0.40, 0.18, 0.29), Color(0.035, 0.045, 0.055), "Coat hem")
        var neck := _player_part(player, Vector3(0, 1.66, 0), Vector3(0.16, 0.20, 0.16), Color(0.42, 0.30, 0.23), "Neck", true)
        neck.material_override = skin_mat
        var head := _player_part(player, Vector3(0, 1.84, 0), Vector3(0.27, 0.34, 0.25), Color(0.42, 0.30, 0.23), "Human head", true)
        head.material_override = skin_mat
        _player_part(player, Vector3(0, 2.00, 0.035), Vector3(0.29, 0.16, 0.27), Color(0.025, 0.022, 0.020), "Short dark hair", true)
        _player_part(player, Vector3(0, 1.88, 0.132), Vector3(0.055, 0.07, 0.055), Color(0.36, 0.24, 0.18), "Nose", true)
        var eye_mat := _mat(Color(0.018, 0.022, 0.026), 0.35)
        _player_part(player, Vector3(-0.085, 1.91, 0.118), Vector3(0.035, 0.025, 0.018), Color(0.018, 0.022, 0.026), "Left eye", true).material_override = eye_mat
        _player_part(player, Vector3(0.085, 1.91, 0.118), Vector3(0.035, 0.025, 0.018), Color(0.018, 0.022, 0.026), "Right eye", true).material_override = eye_mat
        _player_part(player, Vector3(0, 1.78, 0.125), Vector3(0.11, 0.018, 0.018), Color(0.12, 0.055, 0.045), "Mouth")
        left_arm = _player_part(player, Vector3(-0.31, 1.15, 0), Vector3(0.15, 0.69, 0.16), Color(0.045, 0.065, 0.082), "Left coat sleeve")
        right_arm = _player_part(player, Vector3(0.31, 1.15, 0), Vector3(0.15, 0.69, 0.16), Color(0.045, 0.065, 0.082), "Right coat sleeve")
        _player_part(player, Vector3(-0.31, 0.77, 0.01), Vector3(0.12, 0.13, 0.12), Color(0.42, 0.30, 0.23), "Left hand", true).material_override = skin_mat
        _player_part(player, Vector3(0.31, 0.77, 0.01), Vector3(0.12, 0.13, 0.12), Color(0.42, 0.30, 0.23), "Right hand", true).material_override = skin_mat
        _player_part(player, Vector3(0, 1.08, -0.17), Vector3(0.28, 0.46, 0.13), Color(0.09, 0.065, 0.045), "Travel backpack").material_override = leather_mat
        _player_part(player, Vector3(0, 1.36, -0.17), Vector3(0.31, 0.07, 0.14), Color(0.13, 0.085, 0.05), "Backpack flap").material_override = leather_mat
        _player_part(player, Vector3(0, 0.72, 0), Vector3(0.43, 0.09, 0.30), Color(0.12, 0.085, 0.045), "Leather belt").material_override = leather_mat
        left_leg = _player_part(player, Vector3(-0.13, 0.39, 0), Vector3(0.17, 0.62, 0.18), Color(0.025, 0.032, 0.041), "Left trouser leg")
        right_leg = _player_part(player, Vector3(0.13, 0.39, 0), Vector3(0.17, 0.62, 0.18), Color(0.025, 0.032, 0.041), "Right trouser leg")
        left_leg.material_override = trouser_mat
        right_leg.material_override = trouser_mat
        _player_part(player, Vector3(-0.13, 0.10, -0.035), Vector3(0.20, 0.17, 0.31), Color(0.025, 0.022, 0.018), "Left leather boot")
        _player_part(player, Vector3(0.13, 0.10, -0.035), Vector3(0.20, 0.17, 0.31), Color(0.025, 0.022, 0.018), "Right leather boot")
    camera_pivot = Node3D.new()
    camera_pivot.position.y = 1.55
    player.add_child(camera_pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0, 0.62, 5.0)
    camera.current = true
    camera.fov = 64
    camera_pivot.add_child(camera)
    camera.look_at(Vector3(0, 0.65, 0), Vector3.UP)
    flashlight = SpotLight3D.new()
    flashlight.position = Vector3(0, 0.05, -0.35)
    flashlight.light_color = Color(0.78, 0.86, 1.0)
    flashlight.light_energy = 3.8
    flashlight.spot_range = 27.0
    flashlight.spot_angle = 31.0
    flashlight.shadow_enabled = true
    camera.add_child(flashlight)

func _player_part(parent: Node3D, pos: Vector3, size: Vector3, color: Color, part_name: String, sphere := false) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = part_name
    if sphere:
        var mesh := SphereMesh.new()
        mesh.radius = 0.5
        mesh.height = 1.0
        mesh.radial_segments = 16
        mesh.rings = 8
        mesh_instance.mesh = mesh
        mesh_instance.scale = size
    else:
        var mesh := CapsuleMesh.new()
        mesh.radius = minf(size.x, size.z) * 0.5
        mesh.height = maxf(size.y, mesh.radius * 2.0)
        mesh.radial_segments = 12
        mesh.rings = 4
        mesh_instance.mesh = mesh
    mesh_instance.position = pos
    mesh_instance.material_override = _mat(color)
    parent.add_child(mesh_instance)
    return mesh_instance
func _make_action_button(parent: Node, caption: String, offset: Vector2, callback: Callable) -> Button:
    var button := Button.new()
    button.text = caption
    button.anchor_left = 1.0
    button.anchor_right = 1.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.size = Vector2(94, 54)
    button.custom_minimum_size = Vector2(94, 54)
    button.add_theme_font_size_override("font_size", 17)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _panel_style(fill: Color, border_color: Color, border_width: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border_color
    style.set_border_width_all(border_width)
    style.set_corner_radius_all(5)
    style.content_margin_left = 2
    style.content_margin_right = 2
    style.content_margin_top = 2
    style.content_margin_bottom = 2
    return style

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    # Cinematic protagonist portrait avatar in the in-game HUD.
    var avatar_frame := PanelContainer.new()
    avatar_frame.position = Vector2(24, 18)
    avatar_frame.size = Vector2(92, 92)
    avatar_frame.custom_minimum_size = Vector2(92, 92)
    avatar_frame.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.03, 0.035, 0.94), Color(0.62, 0.49, 0.32, 0.95), 2))
    layer.add_child(avatar_frame)
    # Render the actual in-game 3D hero in the HUD portrait. This guarantees
    # the avatar and playable character are the same model, not two different faces.
    var hero_viewport := SubViewport.new()
    hero_viewport.name = "LiveHeroAvatarViewport"
    hero_viewport.size = Vector2i(128, 128)
    hero_viewport.transparent_bg = true
    hero_viewport.own_world_3d = true
    hero_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    avatar_frame.add_child(hero_viewport)

    var avatar_world_env := WorldEnvironment.new()
    var avatar_env := Environment.new()
    avatar_env.background_mode = Environment.BG_COLOR
    avatar_env.background_color = Color(0.025, 0.03, 0.035, 0.0)
    avatar_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    avatar_env.ambient_light_color = Color(0.72, 0.76, 0.84)
    avatar_env.ambient_light_energy = 0.85
    avatar_world_env.environment = avatar_env
    hero_viewport.add_child(avatar_world_env)

    var avatar_stage := Node3D.new()
    avatar_stage.name = "AvatarStage"
    hero_viewport.add_child(avatar_stage)

    if player_visual != null:
        # Instantiate the same imported GLB source independently. Duplicating
        # an already-live animated scene can invalidate its internal child cache
        # in Godot; a fresh PackedScene instance preserves the identical hero
        # mesh, textures, rig and animations without cloning live nodes.
        var hero_packed := load("res://assets/hero_casual_man.glb") as PackedScene
        if hero_packed != null:
            var avatar_hero := hero_packed.instantiate() as Node3D
            if avatar_hero != null:
                avatar_hero.name = "SameHeroSourceAsPlayableCharacter"
                _remove_empty_mesh_instances(avatar_hero)
                _fit_model_to_height(avatar_hero, 1.80)
                avatar_hero.rotation.y = PI
                _enhance_hero_materials(avatar_hero)
                _add_hero_field_gear(avatar_hero)
                avatar_stage.add_child(avatar_hero)
                var avatar_animator := _find_animation_player(avatar_hero)
                _play_animation_if_available(avatar_animator, "idle")
            else:
                push_warning("Hero avatar scene root is not Node3D; using portrait fallback.")
        else:
            push_warning("Hero avatar GLB could not be loaded; using portrait fallback.")

    var avatar_key_light := DirectionalLight3D.new()
    avatar_key_light.rotation_degrees = Vector3(-24, -18, 0)
    avatar_key_light.light_color = Color(0.88, 0.91, 1.0)
    avatar_key_light.light_energy = 1.15
    avatar_stage.add_child(avatar_key_light)

    var avatar_camera := Camera3D.new()
    avatar_camera.position = Vector3(0, 1.38, 3.25)
    avatar_camera.fov = 34.0
    avatar_stage.add_child(avatar_camera)
    avatar_camera.look_at(Vector3(0, 1.18, 0), Vector3.UP)

    var avatar_texture := TextureRect.new()
    avatar_texture.name = "HeroAvatarPortrait"
    avatar_texture.texture = hero_viewport.get_texture()
    if avatar_texture.texture == null:
        avatar_texture.texture = load("res://assets/hero_avatar.jpg") as Texture2D
    avatar_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    avatar_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    avatar_texture.custom_minimum_size = Vector2(88, 88)
    avatar_frame.add_child(avatar_texture)

    var avatar_level := Label.new()
    avatar_level.text = "Lv. 1"
    avatar_level.position = Vector2(29, 112)
    avatar_level.add_theme_font_size_override("font_size", 15)
    avatar_level.add_theme_color_override("font_color", Color(0.92, 0.87, 0.76))
    layer.add_child(avatar_level)

    status_label = Label.new()
    status_label.text = "THE FOG  •  ابحث عن أثرها"
    status_label.position = Vector2(130, 20)
    status_label.add_theme_font_size_override("font_size", 22)
    status_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.93))
    layer.add_child(status_label)

    var hint := Label.new()
    hint.text = "اليسار: حركة  •  اليمين: تحريك الكاميرا"
    hint.anchor_left = 0.5
    hint.anchor_top = 1.0
    hint.anchor_right = 0.5
    hint.anchor_bottom = 1.0
    hint.position = Vector2(-190, -38)
    hint.add_theme_font_size_override("font_size", 16)
    hint.add_theme_color_override("font_color", Color(0.84, 0.86, 0.87))
    layer.add_child(hint)

    var light_button := Button.new()
    light_button.text = "مصباح"
    light_button.position = Vector2(-125, 22)
    light_button.anchor_left = 1.0
    light_button.anchor_right = 1.0
    light_button.add_theme_font_size_override("font_size", 18)
    light_button.pressed.connect(_toggle_flashlight)
    layer.add_child(light_button)

    var pause_button := Button.new()
    pause_button.text = "Ⅱ"
    pause_button.position = Vector2(-190, 22)
    pause_button.anchor_left = 1.0
    pause_button.anchor_right = 1.0
    pause_button.custom_minimum_size = Vector2(54, 48)
    pause_button.add_theme_font_size_override("font_size", 22)
    pause_button.pressed.connect(_toggle_pause)
    layer.add_child(pause_button)

    objective_label = Label.new()
    objective_label.text = "الأدلة: 0 من 3"
    objective_label.position = Vector2(130, 54)
    objective_label.add_theme_font_size_override("font_size", 18)
    objective_label.add_theme_color_override("font_color", Color(0.92, 0.84, 0.68))
    layer.add_child(objective_label)
    stats_label = Label.new()
    stats_label.text = "القدرة: 100%  •  شحن المصباح: 100%"
    stats_label.position = Vector2(130, 82)
    stats_label.add_theme_font_size_override("font_size", 15)
    stats_label.add_theme_color_override("font_color", Color(0.68, 0.78, 0.82))
    layer.add_child(stats_label)

    prompt_label = Label.new()
    prompt_label.text = "استكشف القرية وابحث عن أي أثر"
    prompt_label.anchor_left = 0.5
    prompt_label.anchor_right = 0.5
    prompt_label.anchor_top = 1.0
    prompt_label.anchor_bottom = 1.0
    prompt_label.position = Vector2(-210, -78)
    prompt_label.size = Vector2(420, 32)
    prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt_label.add_theme_font_size_override("font_size", 17)
    prompt_label.add_theme_color_override("font_color", Color(0.96, 0.91, 0.80))
    layer.add_child(prompt_label)

    interaction_button = Button.new()
    interaction_button.text = "فحص"
    interaction_button.anchor_left = 1.0
    interaction_button.anchor_right = 1.0
    interaction_button.anchor_top = 1.0
    interaction_button.anchor_bottom = 1.0
    interaction_button.position = Vector2(-170, -116)
    interaction_button.size = Vector2(142, 66)
    interaction_button.custom_minimum_size = Vector2(142, 66)
    interaction_button.add_theme_font_size_override("font_size", 19)
    interaction_button.visible = false
    interaction_button.pressed.connect(_interact)
    layer.add_child(interaction_button)

    run_button = Button.new()
    run_button.text = "ركض"
    run_button.anchor_left = 1.0
    run_button.anchor_right = 1.0
    run_button.anchor_top = 1.0
    run_button.anchor_bottom = 1.0
    run_button.position = Vector2(-132, -190)
    run_button.size = Vector2(104, 58)
    run_button.add_theme_font_size_override("font_size", 18)
    run_button.button_down.connect(func(): is_running = true)
    run_button.button_up.connect(func(): is_running = false)
    layer.add_child(run_button)

    combat_button = _make_action_button(layer, "ضربة", Vector2(-270, -118), _attack_enemy)
    defend_button = _make_action_button(layer, "دفاع", Vector2(-270, -182), func(): pass)
    defend_button.button_down.connect(func(): is_defending = true)
    defend_button.button_up.connect(func(): is_defending = false)
    dodge_button = _make_action_button(layer, "مراوغة", Vector2(-374, -118), _dodge)
    evidence_button = _make_action_button(layer, "الأدلة", Vector2(-374, -182), _toggle_evidence)

    evidence_panel = PanelContainer.new()
    evidence_panel.anchor_left = 0.5
    evidence_panel.anchor_top = 0.5
    evidence_panel.anchor_right = 0.5
    evidence_panel.anchor_bottom = 0.5
    evidence_panel.offset_left = -190
    evidence_panel.offset_top = -150
    evidence_panel.offset_right = 190
    evidence_panel.offset_bottom = 150
    evidence_panel.visible = false
    evidence_panel.z_index = 30
    layer.add_child(evidence_panel)
    var evidence_column := VBoxContainer.new()
    evidence_panel.add_child(evidence_column)
    var evidence_heading := Label.new()
    evidence_heading.text = "دفتر الأدلة"
    evidence_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    evidence_heading.add_theme_font_size_override("font_size", 23)
    evidence_column.add_child(evidence_heading)
    evidence_text = Label.new()
    evidence_text.text = "لم تجمع أي دليل بعد."
    evidence_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    evidence_text.custom_minimum_size = Vector2(340, 180)
    evidence_column.add_child(evidence_text)
    var close_evidence := Button.new()
    close_evidence.text = "إغلاق"
    close_evidence.pressed.connect(_toggle_evidence)
    evidence_column.add_child(close_evidence)

func _build_story() -> void:
    # Place the first clue close to the spawn route; keep the other clues
    # distributed through the village but reachable from the main paths.
    _create_clue(Vector3(0.0, 0.0, 10.0), 0)
    _create_clue(Vector3(15.0, 0.0, -7.0), 1)
    _create_clue(Vector3(-22.0, 0.0, 18.0), 2)
    _create_pickup(Vector3(-7.0, 0.0, -13.5), "battery")
    _create_pickup(Vector3(18.0, 0.0, -3.0), "stimulant")
    _create_pickup(Vector3(-26.0, 0.0, 17.0), "battery")

    var exit_marker := OmniLight3D.new()
    exit_marker.name = "Final destination glow"
    exit_marker.position = Vector3(13.0, 2.2, 15.0)
    exit_marker.light_color = Color(0.78, 0.56, 0.34)
    exit_marker.light_energy = 0.8
    exit_marker.omni_range = 5.0
    add_child(exit_marker)

func _create_clue(pos: Vector3, index: int) -> void:
    var root := Node3D.new()
    root.name = "Story clue %d" % index
    root.position = pos + Vector3(0, 0.12, 0)
    add_child(root)

    var glow := OmniLight3D.new()
    glow.position.y = 0.85
    glow.light_color = Color(1.0, 0.48, 0.16)
    glow.light_energy = 1.15
    glow.omni_range = 5.0
    root.add_child(glow)

    # A visible vertical beacon makes each story clue findable in the dark.
    var beacon := MeshInstance3D.new()
    beacon.name = "Clue beacon"
    var beacon_mesh := CylinderMesh.new()
    beacon_mesh.top_radius = 0.035
    beacon_mesh.bottom_radius = 0.22
    beacon_mesh.height = 1.65
    beacon.mesh = beacon_mesh
    beacon.position.y = 1.05
    var beacon_material := StandardMaterial3D.new()
    beacon_material.albedo_color = Color(1.0, 0.34, 0.08, 0.32)
    beacon_material.emission_enabled = true
    beacon_material.emission = Color(1.0, 0.22, 0.035)
    beacon_material.emission_energy_multiplier = 1.8
    beacon_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    beacon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    beacon.material_override = beacon_material
    root.add_child(beacon)

    var item := MeshInstance3D.new()
    if index == 0:
        var scarf := BoxMesh.new()
        scarf.size = Vector3(0.72, 0.06, 0.24)
        item.mesh = scarf
        item.rotation_degrees = Vector3(0, 0, 12)
        item.material_override = _mat(Color(0.48, 0.035, 0.045))
    elif index == 1:
        var note := BoxMesh.new()
        note.size = Vector3(0.42, 0.035, 0.32)
        item.mesh = note
        item.material_override = _mat(Color(0.72, 0.65, 0.48))
    else:
        var photo := BoxMesh.new()
        photo.size = Vector3(0.38, 0.04, 0.48)
        item.mesh = photo
        item.material_override = _mat(Color(0.50, 0.46, 0.36))
    item.position.y = 0.30
    item.scale = Vector3(1.35, 1.35, 1.35)
    root.add_child(item)

    var marker := Label3D.new()
    marker.text = ["وشاح", "رسالة", "صورة"][index]
    marker.position = Vector3(0, 2.0, 0)
    marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    marker.font_size =  32
    root.add_child(marker)
    clue_nodes.append(root)

func _create_pickup(pos: Vector3, kind: String) -> void:
    var root := Node3D.new()
    root.name = "Supply_" + kind
    root.position = pos + Vector3(0, 0.18, 0)
    add_child(root)
    var item := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.16
    mesh.bottom_radius = 0.16
    mesh.height = 0.34
    item.mesh = mesh
    item.position.y = 0.35
    item.material_override = _mat(Color(0.78, 0.62, 0.22) if kind == "battery" else Color(0.18, 0.52, 0.34), 0.38, 0.25)
    root.add_child(item)
    var glow := OmniLight3D.new()
    glow.position.y = 0.45
    glow.light_color = Color(0.95, 0.72, 0.28) if kind == "battery" else Color(0.25, 0.85, 0.48)
    glow.light_energy = 0.32
    glow.omni_range = 1.8
    root.add_child(glow)
    pickup_nodes.append(root)
    pickup_types.append(kind)

func _build_enemy() -> void:
    monster = CharacterBody3D.new()
    monster.name = "The thing in the fog"
    monster.position = Vector3(-25, 0.15, -32)
    add_child(monster)

    # Reuse the verified human GLB downloaded by the Android workflow.
    monster_visual = _instantiate_model("res://assets/casual_walker_lod0.glb", monster, Vector3.ZERO, Vector3.ONE, "Fog stalker - human silhouette")
    if monster_visual != null:
        _fit_model_to_height(monster_visual, 2.05)
        monster_visual.rotation.y = PI
        var shadow_material := StandardMaterial3D.new()
        shadow_material.albedo_color = Color(0.012, 0.016, 0.022)
        shadow_material.roughness = 1.0
        _apply_material_override_recursive(monster_visual, shadow_material)
        monster_animation = _find_animation_player(monster_visual)
        _play_animation_if_available(monster_animation, "idle")
    else:
        var body := MeshInstance3D.new()
        var torso := CapsuleMesh.new()
        torso.radius = 0.43
        torso.height = 2.25
        body.mesh = torso
        body.position.y = 1.15
        body.material_override = _mat(Color(0.018, 0.022, 0.026))
        monster.add_child(body)

        var head := MeshInstance3D.new()
        var skull := SphereMesh.new()
        skull.radius = 0.34
        skull.height = 0.68
        head.mesh = skull
        head.position = Vector3(0, 2.42, 0)
        head.material_override = _mat(Color(0.012, 0.014, 0.018))
        monster.add_child(head)

    monster.visible = false

func _interact() -> void:
    if game_finished:
        return
    # Re-check range at the moment of interaction to prevent stale targets.
    if nearby_clue != null and player.global_position.distance_to(nearby_clue.global_position) > 5.2:
        nearby_clue = null
    if nearby_pickup != null and player.global_position.distance_to(nearby_pickup.global_position) > 4.0:
        nearby_pickup = null
    if nearby_pickup != null:
        var pickup_index := pickup_nodes.find(nearby_pickup)
        if pickup_index >= 0:
            var kind := pickup_types[pickup_index]
            if kind == "battery":
                flashlight_charge = minf(100.0, flashlight_charge + 45.0)
                collected_batteries += 1
                _show_message("عثرت على بطارية. شحن المصباح ارتفع.")
            else:
                stamina = minf(100.0, stamina + 55.0)
                _show_message("استخدمت منشطاً طبياً. استعادت قدرتك على الركض.")
            pickup_nodes[pickup_index].queue_free()
            pickup_nodes.remove_at(pickup_index)
            pickup_types.remove_at(pickup_index)
            nearby_pickup = null
            interaction_button.visible = false
            return
    if nearby_clue != null:
        var idx := clue_nodes.find(nearby_clue)
        if idx >= 0:
            clue_nodes[idx].queue_free()
            clue_nodes.remove_at(idx)
            clues_found += 1
            collected_evidence.append(clue_titles[idx] + " — " + clue_revelations[idx])
            _refresh_evidence_log()
            objective_label.text = "الأدلة: %d من %d" % [clues_found, CLUE_COUNT]
            _show_message(clue_revelations[idx])
            nearby_clue = null
            interaction_button.visible = false
            if clues_found == 1:
                monster_active = true
                monster.visible = true
                monster_state = "investigate"
                monster_state_timer = 7.0
                monster_last_known_position = player.global_position
                _show_message(clue_revelations[idx] + "\n\nمن بعيد، تسمع ثلاث طرقات على باب لا تراه.")
            elif clues_found == 2:
                monster_state = "search"
                monster_state_timer = 9.0
                _show_message(clue_revelations[idx] + "\n\nانطفأت مصابيح القرية واحداً تلو الآخر.")
            else:
                monster_state = "chase"
                monster_last_known_position = player.global_position
                _show_message(clue_revelations[idx] + "\n\nالآن تتذكر الطريق إلى المستشفى... وتتذكر أنك لم تكن وحدك في السيارة.")
            if clues_found == CLUE_COUNT:
                prompt_label.text = "وصلت إلى المنزل ذي الضوء عند نهاية الطريق"
    elif clues_found == CLUE_COUNT and player.global_position.distance_to(Vector3(13, 0, 15)) < 5.0:
        _finish_game()

func _refresh_evidence_log() -> void:
    if evidence_text == null:
        return
    if collected_evidence.is_empty():
        evidence_text.text = "لم تجمع أي دليل بعد."
    else:
        evidence_text.text = "\n\n".join(collected_evidence)

func _toggle_evidence() -> void:
    if evidence_panel != null:
        evidence_panel.visible = not evidence_panel.visible

func _attack_enemy() -> void:
    if game_finished or monster == null or not monster_active:
        _show_message("لا يوجد شيء في متناولك لتضربه.")
        return
    if player.global_position.distance_to(monster.global_position) > 3.1:
        _show_message("اقترب أكثر؛ الضربة لن تصل إلى هذا البعد.")
        return
    if stamina < 16.0:
        _show_message("أنت مرهق. لا تملك طاقة كافية للضرب.")
        return
    stamina -= 16.0
    monster_hits += 1
    monster_last_known_position = player.global_position
    if monster_hits >= 3:
        monster_state = "stunned"
        monster_stun_timer = 7.0
        monster_hits = 0
        _show_message("أصابته الضربات وأجبرته على التراجع مؤقتاً. اهرب الآن!")
    else:
        monster_state = "investigate"
        monster_state_timer = 1.2
        _show_message("أبعدته للحظة. الضربة التالية قد تمنحك فرصة للهروب.")

func _dodge() -> void:
    if dodge_cooldown > 0.0 or stamina < 12.0:
        _show_message("لا تستطيع المراوغة الآن.")
        return
    stamina -= 12.0
    dodge_cooldown = 1.8
    dodge_invulnerability = 0.48
    dodge_direction = -player.global_transform.basis.z
    player.velocity.x = dodge_direction.x * 7.2
    player.velocity.z = dodge_direction.z * 7.2
    _show_message("اندفعت جانباً لتفادي الهجوم.")

func _finish_game() -> void:
    game_finished = true
    is_running = false
    monster_active = false
    prompt_label.text = "وجدتها... لكن القرية لم تكن خالية."
    status_label.text = "THE FOG  •  انتهى الفصل الأول"
    interaction_button.visible = false
    run_button.visible = false
    if ending_overlay != null:
        ending_overlay.visible = true

func _show_message(message: String) -> void:
    prompt_label.text = message
    message_clock = 4.5

func _update_story(delta: float) -> void:
    if message_clock > 0.0:
        message_clock -= delta
    else:
        if clues_found < CLUE_COUNT:
            prompt_label.text = "ابحث عن الأدلة المتبقية في القرية"
        else:
            prompt_label.text = "عد إلى المنزل وافتح الباب الذي تعرفه... رغم أنك لم تزره من قبل"
    nearby_clue = null
    nearby_pickup = null
    var pickup_distance := 4.0
    var clue_distance := 5.2
    var nearest_pickup_distance := pickup_distance
    var nearest_clue_distance := clue_distance
    for pickup in pickup_nodes:
        var d_pickup := player.global_position.distance_to(pickup.global_position)
        if d_pickup < nearest_pickup_distance:
            nearest_pickup_distance = d_pickup
            nearby_pickup = pickup
    for clue in clue_nodes:
        var d_clue := player.global_position.distance_to(clue.global_position)
        if d_clue < nearest_clue_distance:
            nearest_clue_distance = d_clue
            nearby_clue = clue

    # Prefer a clue over a supply item when both are in reach.
    if nearby_clue != null and nearby_pickup != null and nearest_clue_distance <= nearest_pickup_distance + 0.35:
        nearby_pickup = null

    var at_exit := clues_found == CLUE_COUNT and player.global_position.distance_to(Vector3(13, 0, 15)) < 5.0
    interaction_button.visible = nearby_clue != null or nearby_pickup != null or at_exit
    if interaction_button.visible:
        if nearby_clue != null:
            interaction_button.text = "افحص الدليل"
        elif nearby_pickup != null:
            interaction_button.text = "التقط"
        else:
            interaction_button.text = "ادخل المنزل"

func _update_enemy(delta: float) -> void:
    if not monster_active or game_finished:
        return
    if monster_state == "stunned":
        monster_stun_timer -= delta
        monster.velocity = Vector3.ZERO
        if monster_stun_timer <= 0.0:
            monster_state = "search"
            monster_state_timer = 5.0
        return
    var to_player := player.global_position - monster.global_position
    to_player.y = 0.0
    var distance := to_player.length()
    var hearing_range := 22.0 if is_running else 7.0
    if distance < hearing_range or distance < 11.5:
        monster_last_known_position = player.global_position
        if distance < 8.5 or is_running:
            monster_state = "chase"
        elif monster_state != "chase":
            monster_state = "investigate"
            monster_state_timer = 4.0
    var target := monster.global_position
    var speed := 1.45
    match monster_state:
        "dormant":
            monster_state = "patrol"
        "patrol":
            target = patrol_points[patrol_index]
            speed = 1.15
            if monster.global_position.distance_to(target) < 2.0:
                patrol_index = (patrol_index + 1) % patrol_points.size()
        "investigate":
            target = monster_last_known_position
            speed = 2.0
            monster_state_timer -= delta
            if monster_state_timer <= 0.0 or monster.global_position.distance_to(target) < 2.0:
                monster_state = "search"
                monster_state_timer = 5.0
        "chase":
            target = player.global_position
            speed = 2.55 if clues_found < 2 else 3.0
            if distance > 23.0:
                monster_state = "search"
                monster_state_timer = 6.0
                monster_last_known_position = player.global_position
        "search":
            target = monster_last_known_position
            speed = 1.65
            monster_state_timer -= delta
            if monster_state_timer <= 0.0:
                monster_state = "patrol"
    var direction := target - monster.global_position
    direction.y = 0.0
    if direction.length() > 0.35:
        direction = direction.normalized()
        monster.look_at(Vector3(target.x, monster.global_position.y + 1.0, target.z), Vector3.UP)
        monster.velocity.x = direction.x * speed
        monster.velocity.z = direction.z * speed
        _play_animation_if_available(monster_animation, "walk")
    else:
        monster.velocity.x = move_toward(monster.velocity.x, 0.0, 4.0 * delta)
        monster.velocity.z = move_toward(monster.velocity.z, 0.0, 4.0 * delta)
        _play_animation_if_available(monster_animation, "idle")
    monster.velocity.y = 0.0
    monster.move_and_slide()
    if distance < 1.45 and dodge_invulnerability <= 0.0:
        if is_defending and stamina >= 8.0:
            stamina -= 8.0
            monster_state = "search"
            monster_state_timer = 3.0
            monster.global_position += (monster.global_position - player.global_position).normalized() * 2.8
            _show_message("صدَدْت الهجوم بنجاح، لكنك فقدت بعض القدرة.")
        else:
            monster_state = "search"
            monster_state_timer = 5.0
            monster.global_position = patrol_points[0]
            stamina = maxf(0.0, stamina - 18.0)
            _show_message("أمسك بك! تراجعت إلى الظلال وفقدت جزءاً من قدرتك.")

func _update_survival(delta: float) -> void:
    dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
    dodge_invulnerability = maxf(0.0, dodge_invulnerability - delta)
    var moving := touch_move.length() > 0.1 or Input.get_action_strength("move_forward") > 0.1 or Input.get_action_strength("move_back") > 0.1 or Input.get_action_strength("move_left") > 0.1 or Input.get_action_strength("move_right") > 0.1
    if is_running and moving:
        stamina = maxf(0.0, stamina - 19.0 * delta)
        if stamina <= 0.0:
            is_running = false
    else:
        stamina = minf(100.0, stamina + 11.0 * delta)
    if flashlight_on and flashlight_charge > 0.0:
        flashlight_charge = maxf(0.0, flashlight_charge - 0.42 * delta)
        flashlight.visible = flashlight_charge > 0.0
        flashlight.light_energy = 3.8 * (0.35 + 0.65 * flashlight_charge / 100.0)
    elif flashlight_charge <= 0.0:
        flashlight.visible = false
        flashlight_on = false
    if stats_label != null:
        stats_label.text = "القدرة: %d%%  •  المصباح: %d%%  •  بطاريات: %d" % [int(stamina), int(flashlight_charge), collected_batteries]

func _toggle_flashlight() -> void:
    if flashlight_charge <= 0.0:
        _show_message("بطارية المصباح فارغة. ابحث عن بطارية جديدة.")
        return
    flashlight_on = not flashlight_on
    flashlight.visible = flashlight_on

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _rotate_view(event.relative)
    elif event is InputEventKey and event.pressed and event.keycode == KEY_E:
        _interact()
    elif event is InputEventKey and event.pressed and event.keycode == KEY_SHIFT:
        is_running = true
    elif event is InputEventKey and not event.pressed and event.keycode == KEY_SHIFT:
        is_running = false
    elif event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_P):
        _toggle_pause()
    elif event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.48 and move_finger == -1:
                move_finger = event.index
                touch_origin = event.position
                touch_move = Vector2.ZERO
            elif look_finger == -1:
                look_finger = event.index
        else:
            if event.index == move_finger:
                move_finger = -1
                touch_move = Vector2.ZERO
            if event.index == look_finger:
                look_finger = -1
    elif event is InputEventScreenDrag:
        if event.index == move_finger:
            touch_move = ((event.position - touch_origin) / 85.0).limit_length(1.0)
        elif event.index == look_finger:
            _rotate_view(event.relative)

func _rotate_view(delta: Vector2) -> void:
    player.rotate_y(-delta.x * LOOK_SENSITIVITY)
    pitch = clamp(pitch - delta.y * LOOK_SENSITIVITY, -0.62, 0.22)
    camera_pivot.rotation.x = pitch

func _process(delta: float) -> void:
    horror_clock += delta
    if horror_environment != null:
        var pressure := 0.0
        if monster_active and is_instance_valid(monster):
            pressure = clampf(1.0 - player.global_position.distance_to(monster.global_position) / 34.0, 0.0, 1.0)
        var pulse := 0.5 + 0.5 * sin(horror_clock * (0.42 + pressure * 1.4))
        horror_environment.fog_density = 0.008 + pressure * 0.009 + pulse * 0.0018
    if moon_light != null and monster_active:
        var flicker := 0.92 + 0.08 * sin(horror_clock * 8.7) * sin(horror_clock * 2.3)
        moon_light.light_energy = 1.05 * flicker
    if player_visual != null and player != null:
        var moving_speed := Vector2(player.velocity.x, player.velocity.z).length()
        var target_lean := clampf(-player.velocity.x * 0.025, -0.10, 0.10)
        player_visual.rotation.z = lerpf(player_visual.rotation.z, target_lean, delta * 4.0)
        if moving_speed > 0.35:
            camera_bob_clock += delta * (10.0 if is_running else 7.0)
            camera_pivot.position.y = lerpf(camera_pivot.position.y, 1.52 + sin(camera_bob_clock) * (0.025 if is_running else 0.014), delta * 8.0)
        else:
            camera_pivot.position.y = lerpf(camera_pivot.position.y, 1.52, delta * 5.0)

func _physics_process(delta: float) -> void:
    if game_finished:
        return
    _update_story(delta)
    _update_survival(delta)
    _update_enemy(delta)
    var input_vector := Vector2.ZERO
    input_vector.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    input_vector.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    if touch_move.length() > 0.08:
        input_vector = touch_move
    input_vector = input_vector.limit_length(1.0)
    var direction := (player.transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
    if dodge_invulnerability > 0.0:
        direction = dodge_direction
    if direction.length() > 0.01:
        var active_speed := 7.2 if dodge_invulnerability > 0.0 else (RUN_SPEED if is_running else WALK_SPEED)
        var acceleration := 8.0 if is_running else 5.2
        player.velocity.x = move_toward(player.velocity.x, direction.x * active_speed, acceleration * delta)
        player.velocity.z = move_toward(player.velocity.z, direction.z * active_speed, acceleration * delta)
        walk_clock += delta * (11.0 if is_running else 7.0)
        _play_animation_if_available(player_animation, "walk")
        if player_animation == null and left_leg != null:
            left_leg.rotation.x = sin(walk_clock) * 0.48
            right_leg.rotation.x = -sin(walk_clock) * 0.48
            left_arm.rotation.x = -sin(walk_clock) * 0.34
            right_arm.rotation.x = sin(walk_clock) * 0.34
    else:
        _play_animation_if_available(player_animation, "idle")
        player.velocity.x = move_toward(player.velocity.x, 0, WALK_SPEED * 5 * delta)
        player.velocity.z = move_toward(player.velocity.z, 0, WALK_SPEED * 5 * delta)
    player.velocity.y -= 18.0 * delta
    player.move_and_slide()
    if event_is_interaction_requested:
        _interact()

func _build_overlay_ui() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 20
    layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(layer)

    title_overlay = _make_full_overlay(layer)
    _add_overlay_panel(title_overlay, "THE FOG Ω", "عالم ضبابي مترابط يضم القرية والغابة والمزارع والبيوت المنسية. اجمع الأدلة، راقب المخلوق، واستخدم الصد والمراوغة عندما يقترب.", "ابدأ الاستكشاف", _start_game, "تحكم باليسار، وانظر بالسحب من اليمين. الأزرار الجديدة: ضربة، دفاع، مراوغة، ودفتر الأدلة.")

    pause_overlay = _make_full_overlay(layer)
    pause_overlay.visible = false
    _add_overlay_panel(pause_overlay, "إيقاف مؤقت", "أنت متوقف مؤقتاً. يمكنك متابعة الاستكشاف أو إعادة الفصل من البداية.", "متابعة", _resume_game, "اضغط زر المتابعة للعودة إلى القرية.")

    ending_overlay = _make_full_overlay(layer)
    ending_overlay.visible = false
    _add_overlay_panel(ending_overlay, "نهاية الفصل الأول", "تفتح الباب فتجد غرفة المستشفى القديمة كما كانت ليلة الحادث. مريم تجلس في الداخل، لكن صوتها يأتي من خلفك: «هذه المرة، اختر أن تتذكر». هل ستواجه الحقيقة أم تعود إلى الضباب؟", "إعادة اللعب", _restart_game, "THE FOG Ω  •  الفصل الأول")

func _make_full_overlay(parent: Node) -> ColorRect:
    var overlay := ColorRect.new()
    overlay.color = Color(0.008, 0.012, 0.018, 0.94)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    parent.add_child(overlay)
    return overlay

func _add_overlay_panel(overlay: ColorRect, heading: String, description: String, button_text: String, callback: Callable, footer_text: String) -> void:
    var panel := PanelContainer.new()
    panel.anchor_left = 0.5
    panel.anchor_top = 0.5
    panel.anchor_right = 0.5
    panel.anchor_bottom = 0.5
    panel.offset_left = -260
    panel.offset_top = -190
    panel.offset_right = 260
    panel.offset_bottom = 190
    overlay.add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 18)
    panel.add_child(column)
    var title := Label.new()
    title.text = heading
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 32)
    title.add_theme_color_override("font_color", Color(0.82, 0.86, 0.91))
    column.add_child(title)
    var body := Label.new()
    body.text = description
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    body.add_theme_font_size_override("font_size", 19)
    body.add_theme_color_override("font_color", Color(0.80, 0.82, 0.84))
    column.add_child(body)
    var action := Button.new()
    action.text = button_text
    action.custom_minimum_size = Vector2(220, 58)
    action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    action.add_theme_font_size_override("font_size", 22)
    action.pressed.connect(callback)
    column.add_child(action)
    var footer := Label.new()
    footer.text = footer_text
    footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    footer.add_theme_font_size_override("font_size", 15)
    footer.add_theme_color_override("font_color", Color(0.55, 0.59, 0.64))
    column.add_child(footer)

func _start_game() -> void:
    title_overlay.visible = false
    get_tree().paused = false
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _toggle_pause() -> void:
    if game_finished or title_overlay.visible:
        return
    var should_pause := not get_tree().paused
    get_tree().paused = should_pause
    pause_overlay.visible = should_pause
    if should_pause:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _resume_game() -> void:
    pause_overlay.visible = false
    get_tree().paused = false
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _restart_game() -> void:
    get_tree().paused = false
    get_tree().reload_current_scene()

func _start_ambient_audio() -> void:
    var sample_rate := 22050
    var seconds := 6
    var sample_count := sample_rate * seconds
    var pcm := PackedByteArray()
    pcm.resize(sample_count * 2)
    for i in range(sample_count):
        var t := float(i) / float(sample_rate)
        var modulation := 0.55 + 0.45 * sin(t * TAU * 0.17)
        var low := sin(t * TAU * 47.0) * 0.34 + sin(t * TAU * 63.0) * 0.18
        var mid := sin(t * TAU * 113.0) * 0.07
        var grain := sin(t * TAU * (173.0 + 9.0 * sin(t * 0.8))) * 0.025
        var value := clampf((low + mid + grain) * modulation, -0.8, 0.8)
        pcm.encode_s16(i * 2, int(value * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = sample_rate
    stream.stereo = false
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_begin = 0
    stream.loop_end = sample_count
    stream.data = pcm
    ambient_player = AudioStreamPlayer.new()
    ambient_player.stream = stream
    ambient_player.volume_db = -25.0
    add_child(ambient_player)
    ambient_player.play()
