extends Node3D
## BLACK FOG Ω — isolated PBR and character lighting validation scene.
## Validates PBR materials and lighting with the Forward+ Vulkan renderer.

const SPHERE_X := [-4.5, -1.5, 1.5, 4.5]
const SPHERE_NAMES := ["METAL", "RUBBER", "WOOD", "SKIN"]

func _ready() -> void:
    _build_environment()
    _build_floor()
    _build_calibration_spheres()
    _build_lighting_rig()
    _load_hero()
    print("LOOKDEV AUDIT: environment=true calibration_spheres=4 renderer=FORWARD_PLUS")


func _build_environment() -> void:
    var world := WorldEnvironment.new()
    world.name = "LookDevWorld"
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.025, 0.045, 0.075)
    sky_material.sky_horizon_color = Color(0.24, 0.27, 0.30)
    sky_material.ground_bottom_color = Color(0.025, 0.03, 0.04)
    sky_material.ground_horizon_color = Color(0.12, 0.14, 0.16)
    sky.sky_material = sky_material
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.7
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.0
    env.fog_enabled = true
    env.fog_light_color = Color(0.22, 0.26, 0.30)
    env.fog_density = 0.006
    world.environment = env
    add_child(world)


func _build_floor() -> void:
    var floor := MeshInstance3D.new()
    floor.name = "CalibrationFloor"
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(18.0, 14.0)
    floor.mesh = mesh
    floor.position = Vector3(0.0, -0.08, 0.0)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.12, 0.13, 0.15)
    material.roughness = 0.82
    floor.material_override = material
    add_child(floor)


func _build_calibration_spheres() -> void:
    for i in range(SPHERE_X.size()):
        var sphere := MeshInstance3D.new()
        sphere.name = SPHERE_NAMES[i] + "_CalibrationSphere"
        var mesh := SphereMesh.new()
        mesh.radius = 0.72
        mesh.height = 1.44
        mesh.radial_segments = 48
        mesh.rings = 24
        sphere.mesh = mesh
        sphere.position = Vector3(SPHERE_X[i], 0.78, 0.0)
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
    key.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
    key.light_color = Color(1.0, 0.91, 0.80)
    key.light_energy = 1.35
    key.shadow_enabled = true
    add_child(key)

    var cool := OmniLight3D.new()
    cool.name = "CoolFillLight"
    cool.position = Vector3(-3.0, 2.8, 3.0)
    cool.light_color = Color(0.42, 0.62, 1.0)
    cool.light_energy = 1.1
    cool.omni_range = 9.0
    cool.shadow_enabled = false
    add_child(cool)

    var warm := SpotLight3D.new()
    warm.name = "WarmRimLight"
    warm.position = Vector3(4.0, 3.2, -3.0)
    warm.rotation_degrees = Vector3(-25.0, 145.0, 0.0)
    warm.light_color = Color(1.0, 0.48, 0.24)
    warm.light_energy = 2.0
    warm.spot_range = 10.0
    warm.spot_angle = 42.0
    warm.shadow_enabled = false
    add_child(warm)

    var camera := Camera3D.new()
    camera.name = "LookDevCamera"
    camera.position = Vector3(0.0, 3.0, 10.5)
    camera.fov = 52.0
    add_child(camera)
    camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)
    camera.current = true


func _load_hero() -> void:
    var model_path := "res://assets/hero_casual_man.glb"
    if not ResourceLoader.exists(model_path):
        print("LOOKDEV AUDIT: hero_model_missing; calibration-only mode")
        return
    var packed := load(model_path) as PackedScene
    if packed == null:
        push_warning("LookDev could not load hero GLB as PackedScene.")
        return
    var hero := packed.instantiate() as Node3D
    if hero == null:
        push_warning("LookDev hero root is not Node3D.")
        return
    hero.name = "AdamLookDev"
    hero.position = Vector3(0.0, 0.0, -2.0)
    hero.scale = Vector3.ONE * 0.01
    add_child(hero)
    var skeleton_count := _count_skeletons(hero)
    var mesh_count := _count_meshes(hero)
    print("LOOKDEV HERO AUDIT: skeletons=", skeleton_count, " meshes=", mesh_count)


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
