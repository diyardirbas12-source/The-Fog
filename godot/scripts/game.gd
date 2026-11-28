extends Node3D

const WALK_SPEED := 3.2
const LOOK_SENSITIVITY := 0.004
const WORLD_SIZE := 90.0

var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var flashlight: SpotLight3D
var pitch := -0.10
var touch_move := Vector2.ZERO
var look_finger := -1
var move_finger := -1
var last_look := Vector2.ZERO
var flashlight_on := true
var status_label: Label

func _ready() -> void:
    _build_world()
    _build_player()
    _build_ui()
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.19, 0.22, 0.27)
    environment.ambient_light_energy = 0.35
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.30, 0.34, 0.38)
    environment.fog_density = 0.035
    environment.fog_sky_affect = 0.7
    env.environment = environment
    add_child(env)

    var moon := DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-48, -28, 0)
    moon.light_color = Color(0.48, 0.56, 0.72)
    moon.light_energy = 0.22
    add_child(moon)

    _box("Ground", Vector3(0, -0.35, 0), Vector3(WORLD_SIZE, 0.6, WORLD_SIZE), Color(0.12, 0.15, 0.14))
    _box("Main road", Vector3(0, -0.02, 0), Vector3(5.5, 0.08, WORLD_SIZE), Color(0.18, 0.19, 0.18))
    _box("Cross road", Vector3(0, 0.0, -14), Vector3(48, 0.09, 4.0), Color(0.17, 0.18, 0.17))

    _make_house(Vector3(-10, 0, -10), Vector3(7, 5, 7), Color(0.22, 0.20, 0.18))
    _make_house(Vector3(11, 0, -18), Vector3(8, 5.5, 7), Color(0.19, 0.20, 0.21))
    _make_house(Vector3(-13, 0, 13), Vector3(8, 5, 9), Color(0.24, 0.21, 0.18))
    _make_house(Vector3(12, 0, 14), Vector3(7, 4.5, 8), Color(0.18, 0.19, 0.18))
    _make_house(Vector3(-27, 0, -28), Vector3(9, 5, 8), Color(0.20, 0.19, 0.18))
    _make_house(Vector3(28, 0, 27), Vector3(8, 5, 9), Color(0.21, 0.19, 0.18))

    for i in range(24):
        var x := float((i * 17) %  seventy()) - 35.0
        var z := float((i * 29) %  seventy()) - 35.0
        if abs(x) > 5.0 and abs(z) > 5.0:
            _make_tree(Vector3(x, 0, z))

    _make_lamppost(Vector3(-4.2, 0, -7))
    _make_lamppost(Vector3(4.2, 0, -22))
    _make_lamppost(Vector3(-4.2, 0, 12))

func seventy() -> int:
    return 70

func _box(label: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    mesh_instance.material_override = material
    add_child(mesh_instance)
    var body := StaticBody3D.new()
    body.position = pos
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)
    return mesh_instance

func _make_house(pos: Vector3, size: Vector3, color: Color) -> void:
    _box("Abandoned house", pos + Vector3(0, size.y * 0.5, 0), size, color)
    _box("Roof", pos + Vector3(0, size.y + 0.65, 0), Vector3(size.x + 0.8, 1.3, size.z + 0.8), Color(0.10, 0.11, 0.12))
    _box("Door", pos + Vector3(0, 1.15, size.z * 0.5 + 0.055), Vector3(1.25, 2.3, 0.12), Color(0.07, 0.055, 0.045))
    for side in [-1.0, 1.0]:
        _box("Dark window", pos + Vector3(side * size.x * 0.28, 2.5, size.z * 0.5 + 0.07), Vector3(1.0, 1.0, 0.10), Color(0.035, 0.05, 0.06))

func _make_tree(pos: Vector3) -> void:
    var trunk := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.18
    cylinder.bottom_radius = 0.32
    cylinder.height = 3.2
    trunk.mesh = cylinder
    trunk.position = pos + Vector3(0, 1.6, 0)
    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.12, 0.10, 0.085)
    trunk.material_override = bark
    add_child(trunk)
    var crown := MeshInstance3D.new()
    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.7
    crown_mesh.height = 3.4
    crown.mesh = crown_mesh
    crown.position = pos + Vector3(0, 3.7, 0)
    var leaves := StandardMaterial3D.new()
    leaves.albedo_color = Color(0.055, 0.075, 0.065)
    crown.material_override = leaves
    add_child(crown)

func _make_lamppost(pos: Vector3) -> void:
    var pole := MeshInstance3D.new()
    var pole_mesh := CylinderMesh.new()
    pole_mesh.top_radius = 0.06
    pole_mesh.bottom_radius = 0.09
    pole_mesh.height = 5.2
    pole.mesh = pole_mesh
    pole.position = pos + Vector3(0, 2.6, 0)
    var metal := StandardMaterial3D.new()
    metal.albedo_color = Color(0.07, 0.08, 0.085)
    pole.material_override = metal
    add_child(pole)
    var bulb := OmniLight3D.new()
    bulb.position = pos + Vector3(0, 5.0, 0)
    bulb.light_color = Color(0.72, 0.70, 0.52)
    bulb.light_energy = 0.35
    bulb.omni_range = 7.0
    add_child(bulb)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1.2, 24)
    add_child(player)

    var capsule := CollisionShape3D.new()
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.38
    capsule_shape.height = 1.75
    capsule.shape = capsule_shape
    capsule.position.y = 0.88
    player.add_child(capsule)

    var body_mesh := MeshInstance3D.new()
    var body_shape := CapsuleMesh.new()
    body_shape.radius = 0.36
    body_shape.height = 1.7
    body_mesh.mesh = body_shape
    body_mesh.position.y = 0.88
    var coat := StandardMaterial3D.new()
    coat.albedo_color = Color(0.055, 0.065, 0.075)
    body_mesh.material_override = coat
    player.add_child(body_mesh)

    camera_pivot = Node3D.new()
    camera_pivot.position.y = 1.45
    player.add_child(camera_pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0, 0.35, 4.7)
    camera.current = true
    camera.fov = 72
    camera_pivot.add_child(camera)
    camera.look_at(Vector3(0, 0.4, 0), Vector3.UP)

    flashlight = SpotLight3D.new()
    flashlight.position = Vector3(0, 0, -0.25)
    flashlight.light_color = Color(0.82, 0.88, 1.0)
    flashlight.light_energy = 2.2
    flashlight.spot_range = 22.0
    flashlight.spot_angle = 34.0
    flashlight.shadow_enabled = true
    camera.add_child(flashlight)

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    status_label = Label.new()
    status_label.text = "THE FOG  •  ابحث عن أثرها"
    status_label.position = Vector2(22, 18)
    status_label.add_theme_font_size_override("font_size", 22)
    status_label.add_theme_color_override("font_color", Color(0.82, 0.86, 0.88))
    layer.add_child(status_label)

    var hint := Label.new()
    hint.text = "اسحب يساراً للحركة • اسحب يميناً للنظر"
    hint.anchor_left = 0.5
    hint.anchor_top = 1.0
    hint.anchor_right = 0.5
    hint.anchor_bottom = 1.0
    hint.position = Vector2(-190, -42)
    hint.add_theme_font_size_override("font_size", 16)
    hint.add_theme_color_override("font_color", Color(0.72, 0.76, 0.78))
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
                touch_move = Vector2.ZERO
            elif look_finger == -1:
                look_finger = event.index
                last_look = event.position
        else:
            if event.index == move_finger:
                move_finger = -1
                touch_move = Vector2.ZERO
            if event.index == look_finger:
                look_finger = -1
    elif event is InputEventScreenDrag:
        if event.index == move_finger:
            touch_move = (event.position - Vector2(150, get_viewport().get_visible_rect().size.y - 150)).limit_length(100) / 100.0
        elif event.index == look_finger:
            _rotate_view(event.relative)

func _rotate_view(delta: Vector2) -> void:
    player.rotate_y(-delta.x * LOOK_SENSITIVITY)
    pitch = clamp(pitch - delta.y * LOOK_SENSITIVITY, -0.65, 0.28)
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
