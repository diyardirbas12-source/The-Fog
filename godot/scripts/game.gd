extends Node3D

# The Fog Ω — visual upgrade, mobile-first third-person scene
const WALK_SPEED := 3.4
const LOOK_SENSITIVITY := 0.0035
const WORLD_SIZE := 110.0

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

func _ready() -> void:
    _build_world()
    _build_player()
    _build_ui()
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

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
    env.ambient_light_energy = 0.95
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.2
    env.fog_enabled = true
    env.fog_light_color = Color(0.22, 0.27, 0.31)
    env.fog_density = 0.0045
    env.fog_sky_affect = 0.65
    world_env.environment = env
    add_child(world_env)

    var moon := DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-42, -32, 0)
    moon.light_color = Color(0.62, 0.72, 0.92)
    moon.light_energy = 1.05
    moon.shadow_enabled = true
    moon.directional_shadow_max_distance = 65.0
    add_child(moon)

    _make_ground()
    _make_road(Vector3(0, 0.015, 0), Vector3(7.0, 0.08, WORLD_SIZE), Color(0.105, 0.115, 0.12))
    _make_road(Vector3(0, 0.02, -17), Vector3(58, 0.09, 5.0), Color(0.12, 0.125, 0.125))
    _make_road(Vector3(-16, 0.02, 8), Vector3(4.0, 0.09, 36), Color(0.12, 0.125, 0.125))

    _make_house(Vector3(-11, 0, -11), Vector3(8, 5.0, 8), Color(0.30, 0.27, 0.23), 0)
    _make_house(Vector3(12, 0, -20), Vector3(9, 5.6, 8), Color(0.25, 0.27, 0.28), 1)
    _make_house(Vector3(-14, 0, 14), Vector3(9, 5.0, 10), Color(0.32, 0.28, 0.23), 2)
    _make_house(Vector3(13, 0, 15), Vector3(8, 4.8, 9), Color(0.25, 0.27, 0.25), 3)
    _make_house(Vector3(-30, 0, -31), Vector3(10, 5.3, 9), Color(0.27, 0.25, 0.22), 4)
    _make_house(Vector3(31, 0, 30), Vector3(9, 5.0, 10), Color(0.28, 0.25, 0.22), 5)

    for i in range(38):
        var x := float((i * 19) % 96) - 48.0
        var z := float((i * 31) % 96) - 48.0
        if abs(x) > 7.0 and abs(z) > 7.0 and not (abs(x) < 20.0 and abs(z) < 25.0):
            _make_tree(Vector3(x, 0, z), 0.75 + float(i % 5) * 0.12)

    _make_lamppost(Vector3(-5.0, 0, -8))
    _make_lamppost(Vector3(5.0, 0, -25))
    _make_lamppost(Vector3(-5.0, 0, 13))
    _make_lamppost(Vector3(-18.0, 0, -17))
    _populate_village_details()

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

func _make_house(pos: Vector3, size: Vector3, wall_color: Color, variant: int) -> void:
    var wall := _weathered_material(wall_color, 2.8)
    var roof_mat := _weathered_material(Color(0.095, 0.105, 0.11), 9.0)
    var trim := _mat(Color(0.13, 0.12, 0.105))
    var front_z := pos.z + size.z * 0.5
    _make_box("House wall", pos + Vector3(0, size.y * 0.5, 0), size, wall, true)
    # Two pitched roof planes create a recognisable village-house silhouette.
    var roof_left := _make_box("Sloped roof", pos + Vector3(-size.x * 0.25, size.y + 0.72, 0), Vector3(size.x * 0.76, 0.22, size.z + 1.0), roof_mat)
    roof_left.rotation.z = -0.34
    var roof_right := _make_box("Sloped roof", pos + Vector3(size.x * 0.25, size.y + 0.72, 0), Vector3(size.x * 0.76, 0.22, size.z + 1.0), roof_mat)
    roof_right.rotation.z = 0.34
    _make_box("Front door", pos + Vector3(0, 1.12, front_z + 0.07), Vector3(1.25, 2.25, 0.14), trim)
    var door_handle := _make_box("Door handle", pos + Vector3(0.42, 1.15, front_z + 0.16), Vector3(0.07, 0.07, 0.04), _mat(Color(0.55, 0.42, 0.20), 0.35, 0.65))
    for side in [-1.0, 1.0]:
        var wx := pos.x + side * size.x * 0.29
        _make_box("Window recess", Vector3(wx, 2.75, front_z + 0.08), Vector3(1.35, 1.25, 0.16), trim)
        var glass := StandardMaterial3D.new()
        glass.albedo_color = Color(0.20, 0.27, 0.30)
        glass.roughness = 0.25
        glass.metallic = 0.15
        glass.emission_enabled = true
        glass.emission = Color(0.25, 0.19, 0.10) if variant % 2 == 0 else Color(0.035, 0.06, 0.075)
        glass.emission_energy_multiplier = 0.65 if variant % 2 == 0 else 0.08
        _make_box("Old window glass", Vector3(wx, 2.75, front_z + 0.17), Vector3(1.05, 0.95, 0.06), glass)
        _make_box("Window vertical frame", Vector3(wx, 2.75, front_z + 0.22), Vector3(0.07, 1.0, 0.06), trim)
        _make_box("Window horizontal frame", Vector3(wx, 2.75, front_z + 0.23), Vector3(1.05, 0.07, 0.06), trim)
    # Foundation and a narrow front step.
    _make_box("Stone foundation", pos + Vector3(0, 0.12, 0), Vector3(size.x + 0.25, 0.25, size.z + 0.25), _mat(Color(0.16, 0.16, 0.15)))
    _make_box("Doorstep", pos + Vector3(0, 0.12, front_z - pos.z + 0.55), Vector3(1.8, 0.24, 0.8), _mat(Color(0.25, 0.24, 0.21)))

func _make_tree(pos: Vector3, scale_factor: float) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.14 * scale_factor
    trunk_mesh.bottom_radius = 0.28 * scale_factor
    trunk_mesh.height = 3.6 * scale_factor
    trunk.mesh = trunk_mesh
    trunk.position = pos + Vector3(0, 1.8 * scale_factor, 0)
    trunk.material_override = _mat(Color(0.105, 0.075, 0.055))
    add_child(trunk)
    for j in range(9):
        var crown := MeshInstance3D.new()
        var foliage := SphereMesh.new()
        foliage.radius = (0.72 + float(j % 3) * 0.16) * scale_factor
        foliage.height = 1.65 * scale_factor
        crown.mesh = foliage
        var angle := float(j) * 0.72
        crown.position = pos + Vector3(cos(angle) * 0.8 * scale_factor, (3.0 + float(j % 4) * 0.42) * scale_factor, sin(angle) * 0.65 * scale_factor)
        crown.material_override = _mat(Color(0.045 + float(j % 3) * 0.012, 0.075 + float(j % 2) * 0.018, 0.055))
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
    player.position = Vector3(0, 0.2, 24)
    add_child(player)

    var capsule := CollisionShape3D.new()
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.34
    capsule_shape.height = 1.72
    capsule.shape = capsule_shape
    capsule.position.y = 0.88
    player.add_child(capsule)

    # Simple human-shaped placeholder rather than a single capsule silhouette.
    _player_part(player, Vector3(0, 1.12, 0), Vector3(0.62, 0.82, 0.34), Color(0.10, 0.13, 0.16), "Coat")
    _player_part(player, Vector3(0, 1.78, 0), Vector3(0.34, 0.36, 0.34), Color(0.56, 0.43, 0.32), "Head", true)
    _player_part(player, Vector3(-0.39, 1.12, 0), Vector3(0.18, 0.75, 0.2), Color(0.09, 0.11, 0.13), "Left arm")
    _player_part(player, Vector3(0.39, 1.12, 0), Vector3(0.18, 0.75, 0.2), Color(0.09, 0.11, 0.13), "Right arm")
    _player_part(player, Vector3(-0.17, 0.42, 0), Vector3(0.22, 0.68, 0.25), Color(0.045, 0.05, 0.055), "Left leg")
    _player_part(player, Vector3(0.17, 0.42, 0), Vector3(0.22, 0.68, 0.25), Color(0.045, 0.05, 0.055), "Right leg")

    camera_pivot = Node3D.new()
    camera_pivot.position.y = 1.55
    player.add_child(camera_pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0, 0.55, 5.6)
    camera.current = true
    camera.fov = 68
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

func _player_part(parent: Node3D, pos: Vector3, size: Vector3, color: Color, part_name: String, sphere := false) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = part_name
    if sphere:
        var mesh := SphereMesh.new()
        mesh.radius = size.x * 0.5
        mesh.height = size.y
        mesh_instance.mesh = mesh
    else:
        var mesh := BoxMesh.new()
        mesh.size = size
        mesh_instance.mesh = mesh
    mesh_instance.position = pos
    mesh_instance.material_override = _mat(color)
    parent.add_child(mesh_instance)

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    status_label = Label.new()
    status_label.text = "THE FOG  •  ابحث عن أثرها"
    status_label.position = Vector2(26, 20)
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

func _toggle_flashlight() -> void:
    flashlight_on = not flashlight_on
    flashlight.visible = flashlight_on

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _rotate_view(event.relative)
    elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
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

func _physics_process(delta: float) -> void:
    var input_vector := Vector2.ZERO
    input_vector.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    input_vector.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    if touch_move.length() > 0.08:
        input_vector = touch_move
    input_vector = input_vector.limit_length(1.0)
    var direction := (player.transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
    if direction.length() > 0.01:
        player.velocity.x = direction.x * WALK_SPEED
        player.velocity.z = direction.z * WALK_SPEED
    else:
        player.velocity.x = move_toward(player.velocity.x, 0, WALK_SPEED * 5 * delta)
        player.velocity.z = move_toward(player.velocity.z, 0, WALK_SPEED * 5 * delta)
    player.velocity.y -= 18.0 * delta
    player.move_and_slide()
