extends Node3D

# BLACK FOG Ω — playable Android survival-horror chapter
const EnemyNavigation = preload("res://scripts/enemy_navigation.gd")
const WALK_SPEED := 3.2
const RUN_SPEED := 5.0
# The exterior city spans roughly 410 x 410 metres; campaign interiors use separate coordinates.
const MAP_LIMIT := 204.0
const CLUE_TOTAL := 5
const SAVE_PATH := "user://black_fog_save.cfg"

var player: CharacterBody3D
var player_collision_shape: CollisionShape3D
var player_is_crouched := false
var camera_pivot: Node3D
var camera: Camera3D
var flashlight: SpotLight3D
var enemy: CharacterBody3D
var enemy_active := false
var enemy_models: Dictionary = {}
var enemy_animators: Dictionary = {}
var enemy_animator: AnimationPlayer
var enemy_current_clip := ""
var enemy_variant := ""
var enemy_health := 4
var enemy_attack_clock := 0.0
var enemy_attack_windup := 0.0
var enemy_hearing_cooldown := 0.0
var enemy_search_clock := 0.0
var enemy_search_phase := 0.0
var enemy_investigate_timer := 0.0
var player_health := 100.0
var ammo := 12
var batteries := 2
var clues_found := 0
var clue_nodes: Array[Node3D] = []
var clue_data: Array[Dictionary] = []
var collected_clue_ids: Array[String] = []
var collected_pickups: Array[String] = []
var pickup_nodes: Array[Node3D] = []
var nearby_clue: Node3D
var nearby_pickup: Node3D
var interact_button: Button
var objective_label: Label
var message_label: Label
var stats_label: Label
var title_overlay: ColorRect
var pause_overlay: ColorRect
var ending_overlay: ColorRect
var game_over_overlay: ColorRect
var touch_move := Vector2.ZERO
var move_touch_id := -1
var move_touch_origin := Vector2.ZERO
var touch_actions: Dictionary = {"forward":false,"back":false,"left":false,"right":false,"run":false,"crouch":false}
var yaw := 0.0
var pitch := -0.16
var look_finger := -1
var flashlight_on := true
var flashlight_charge := 100.0
var flashlight_charge_save_mark := 100.0
var message_timer := 0.0
var enemy_stun := 0.0
var enemy_cooldown := 0.0
var enemy_alert_timer := 0.0
var enemy_target_position := Vector3.ZERO
var is_game_over := false
var world_env: WorldEnvironment
var imported_house_count := 0
var imported_tree_count := 0
var imported_model_mesh_count := 0
var mesh_triangle_cache: Dictionary = {}
var weathered_brick_textures: Dictionary = {}
var chapter_started := false
var evidence_log: Array[String] = []
var touch_buttons: Dictionary = {}
var journal_overlay: ColorRect
var journal_content: VBoxContainer
var campaign_manager: Node
var hero_model: Node3D
var hero_animator: AnimationPlayer
var hero_animation_tree: AnimationTree
var hero_blend_space: AnimationNodeBlendSpace1D
var hero_idle_clip := ""
var hero_walk_clip := ""
var hero_run_clip := ""
var hero_current_clip := ""
var hero_action_timer := 0.0

const CLUES := [
    {"name":"بطاقة شرطة غرايفن","text":"الملف مختوم بتاريخ 2009. الضابط المكلّف: آدم كول. ملاحظة بخط أحمر: أُغلق التحقيق بعد اختفاء البلدة. في أسفل البطاقة بصمة دم لا تخص صاحبها."},
    {"name":"تسجيل إيميلي","text":"«آدم، إذا وصلت إلى غرايفن فهذا يعني أنهم أعادوا تشغيل النظام. لا تثق بذكرياتك. المستشفى ليس مكاناً للعلاج... إنه المكان الذي صنعوك فيه»."},
    {"name":"ملف المريضة 014","text":"المريضة 014: إيميلي كول. الحالة: اتصال عصبي مستمر مع نواة HELIOS. ملاحظة الدكتور هول: النمط واعٍ، ويقاوم الفصل. لا تسمحوا لها بالتواصل مع Subject 001."},
    {"name":"صورة Subject 001","text":"الصورة تُظهر جسداً محفوظاً داخل أسطوانة زجاجية. الاسم على السجل: آدم كول. تاريخ الوفاة: قبل سبعة عشر عاماً. ملاحظة: هذه هي العينة الأصلية، وليست النسخة التي تتحرك خارج المختبر."},
    {"name":"مفتاح منشأة HELIOS","text":"مفتاح معدني يحمل شعار HELIOS. على ظهره بخط إيميلي: افصل الذاكرة عن الجسد. لا تسمح للنواة باختيار من سيعيش."}
]

func _ready() -> void:
    _configure_performance_profile()
    _build_environment()
    _build_world()
    _build_player()
    _build_enemy()
    _build_distant_watcher()
    _build_clues()
    _build_hud()
    _build_journal_overlay()
    _layout_touch_controls()
    get_viewport().size_changed.connect(_layout_touch_controls)
    _build_menus()
    var campaign_script := preload("res://scripts/campaign_expansion.gd")
    campaign_manager = campaign_script.new()
    add_child(campaign_manager)
    campaign_manager.setup(self)
    var realism_script := preload("res://scripts/environment_realism.gd")
    var realism_layer := realism_script.new()
    realism_layer.name = "HorrorEnvironmentRuntime"
    add_child(realism_layer)
    realism_layer.setup(self, campaign_manager)
    _load_game()
    # Final scene-wide sanitation catches empty mesh placeholders added by nested scenes.
    var removed_mesh_placeholders := _remove_empty_mesh_instances(self)
    print("SCENE AUDIT: removed empty mesh placeholders=", removed_mesh_placeholders)
    _set_message("غرايفن — 11:46 مساءً. افحص الدليل الأول ثم ادخل مركز الشرطة.")
    get_tree().paused = true

func _configure_performance_profile() -> void:
    if OS.has_feature("mobile"):
        Engine.max_fps = 30
        get_viewport().scaling_3d_scale = 0.75
        print("PERFORMANCE PROFILE: Android low preset, 30 FPS cap, 0.75x 3D scale")
    else:
        Engine.max_fps = 60
        print("PERFORMANCE PROFILE: desktop preset, 60 FPS cap")


func _build_environment() -> void:
    world_env = WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    # Cloud-heavy midnight sky: retain a faint horizon lift without the flat grey daylight look.
    sky_mat.sky_top_color = Color(0.018,0.030,0.048)
    sky_mat.sky_horizon_color = Color(0.105,0.135,0.158)
    sky_mat.ground_bottom_color = Color(0.008,0.012,0.018)
    sky_mat.ground_horizon_color = Color(0.052,0.072,0.088)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.27,0.34,0.42)
    env.ambient_light_energy = 0.40 if OS.has_feature("mobile") else 0.48
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.08
    env.fog_enabled = true
    env.fog_light_color = Color(0.105,0.145,0.18)
    env.fog_density = 0.012
    env.fog_sky_affect = 0.82
    env.adjustment_enabled = true
    env.adjustment_contrast = 1.12
    env.adjustment_saturation = 0.64
    world_env.environment = env
    add_child(world_env)
    var moon := DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-48,-28,0)
    moon.light_color = Color(0.63,0.72,0.82)
    moon.light_energy = 0.46 if OS.has_feature("mobile") else 0.54
    # Keep one restrained moon key light with real cast shadows on both renderers.
    moon.shadow_enabled = true
    add_child(moon)

func _material(color: Color, roughness := 0.92, metallic := 0.0) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    mat.metallic = metallic
    return mat

func _box(parent: Node, name: String, pos: Vector3, size: Vector3, color: Color, collision := false) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = name
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    mesh_instance.material_override = _material(color)
    parent.add_child(mesh_instance)
    if collision:
        var body := StaticBody3D.new()
        body.position = pos
        var shape_node := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        shape_node.shape = shape
        body.add_child(shape_node)
        parent.add_child(body)
    return mesh_instance

func _make_weathered_brick_material(base_color: Color) -> StandardMaterial3D:
    var cache_key: String = base_color.to_html(false)
    if weathered_brick_textures.has(cache_key):
        return weathered_brick_textures[cache_key] as StandardMaterial3D
    # Build a running-bond masonry atlas with coherent brick-to-brick variation.
    # Variation is calculated once per brick (not once per pixel), avoiding a noisy
    # speckled/cartoon finish while preserving subtle mineral grain.
    var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
    var rng := RandomNumberGenerator.new()
    rng.seed = 481516 + int(base_color.r * 10000.0) + int(base_color.g * 1000.0)
    var brick_tones: Array[float] = []
    for row in range(8):
        for brick in range(4):
            brick_tones.append(rng.randf_range(0.91, 1.07))
    for y in range(256):
        var row := int(y / 32)
        var row_y := y % 32
        var row_offset := 32 if row % 2 == 1 else 0
        for x in range(256):
            var shifted_x := (x + row_offset) % 64
            var mortar := row_y < 3 or shifted_x < 3
            var brick_index := row * 4 + int(x / 64)
            var grain := rng.randf_range(-0.009, 0.009)
            var factor := 0.34 if mortar else brick_tones[brick_index]
            var pixel := Color(
                clampf(base_color.r * factor + grain, 0.0, 1.0),
                clampf(base_color.g * factor + grain, 0.0, 1.0),
                clampf(base_color.b * factor + grain, 0.0, 1.0),
                1.0
            )
            image.set_pixel(x, y, pixel)
    # Godot 4.3 Image has no bump_map() method. Build a tangent-space
    # normal map from the brick/mortar height contrast using finite differences.
    # Godot 4.3-compatible tangent-space normal map; avoid Image.bump_map(), which is unavailable.
    var normal_image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
    var roughness_image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
    var height_scale: float = 2.4
    for normal_y in range(256):
        var sample_y0: int = maxi(normal_y - 1, 0)
        var sample_y1: int = mini(normal_y + 1, 255)
        for normal_x in range(256):
            var sample_x0: int = maxi(normal_x - 1, 0)
            var sample_x1: int = mini(normal_x + 1, 255)
            var left_height: float = image.get_pixel(sample_x0, normal_y).get_luminance()
            var right_height: float = image.get_pixel(sample_x1, normal_y).get_luminance()
            var up_height: float = image.get_pixel(normal_x, sample_y0).get_luminance()
            var down_height: float = image.get_pixel(normal_x, sample_y1).get_luminance()
            var normal_vector := Vector3(
                -(right_height - left_height) * height_scale,
                -(down_height - up_height) * height_scale,
                1.0
            ).normalized()
            normal_image.set_pixel(normal_x, normal_y, Color(
                normal_vector.x * 0.5 + 0.5,
                normal_vector.y * 0.5 + 0.5,
                normal_vector.z * 0.5 + 0.5,
                1.0
            ))
            var surface_luminance: float = image.get_pixel(normal_x, normal_y).get_luminance()
            var roughness_value: float = 0.94 if surface_luminance < 0.16 else 0.78
            roughness_value += rng.randf_range(-0.025, 0.025)
            roughness_image.set_pixel(normal_x, normal_y, Color(roughness_value, roughness_value, roughness_value, 1.0))
    var material := StandardMaterial3D.new()
    material.albedo_texture = ImageTexture.create_from_image(image)
    material.normal_enabled = true
    material.normal_texture = ImageTexture.create_from_image(normal_image)
    material.normal_scale = 0.22
    material.roughness_texture = ImageTexture.create_from_image(roughness_image)
    material.roughness = 0.88
    material.metallic = 0.0
    material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    material.uv1_scale = Vector3(8.0, 8.0, 8.0)
    weathered_brick_textures[cache_key] = material
    return material

func _build_world() -> void:
    var ground := _box(self,"Wet asphalt",Vector3(0,-0.25,0),Vector3(440,0.5,440),Color(0.075,0.085,0.09),true)
    ground.material_override = _material(Color(0.075,0.085,0.09),0.38,0.12)
    _box(self,"Main road",Vector3(0,0.015,0),Vector3(7,0.08,410),Color(0.12,0.13,0.14))
    _box(self,"Cross street",Vector3(0,0.025,-18),Vector3(410,0.08,6),Color(0.11,0.12,0.13))
    _box(self,"Hospital approach",Vector3(38,0.03,20),Vector3(5,0.08,150),Color(0.10,0.11,0.12))
    # Dense abandoned urban street: continuous brick/concrete blocks replace sparse village houses.
    _make_urban_street_blocks()
    for side in [-1.0, 1.0]:
        _box(self, "Raised sidewalk", Vector3(side * 5.0, 0.10, 0.0), Vector3(3.0, 0.20, 410.0), Color(0.22,0.22,0.21))
        _box(self, "Stone curb", Vector3(side * 3.62, 0.11, 0.0), Vector3(0.22, 0.22, 410.0), Color(0.31,0.30,0.27))
    _box(self, "Cross street sidewalk north", Vector3(0,0.10,-21.7), Vector3(410,0.20,2.4), Color(0.22,0.22,0.21))
    _box(self, "Cross street sidewalk south", Vector3(0,0.10,-14.3), Vector3(410,0.20,2.4), Color(0.22,0.22,0.21))
    _build_city_grid()
    _populate_city_districts()
    # A recognizable police station and the distant Helios hospital.
    _make_landmark(Vector3(-2,0,-39),Vector3(18,7,13),Color(0.19,0.22,0.25),"مركز الشرطة")
    _make_landmark(Vector3(38,0,48),Vector3(23,11,19),Color(0.22,0.24,0.26),"مستشفى سانت ماري")
    _make_landmark(Vector3(-48,0,36),Vector3(13,5,12),Color(0.16,0.18,0.20),"محطة المترو")
    # Large, recognizably European urban/industrial facades from Poly Haven CC0.
    _place_polyhaven_facade("res://assets/modular_urban_apartments_facade.glb",Vector3(-2,0,-58),0.58)
    _place_polyhaven_facade("res://assets/modular_factory_facade.glb",Vector3(38,0,69),0.62)
    # Keep a consistent mobile-friendly foliage budget in editor, CI and Android builds.
    var tree_budget := 76
    for i in range(tree_budget):
        var x := float((i*137)%396)-198.0
        var z := float((i*193)%396)-198.0
        if absf(x)>24.0 or absf(z)>27.0:
            _make_tree(Vector3(x,0,z),0.8+float(i%5)*0.12)
    for p in [Vector3(-8,0,-13),Vector3(9,0,-27),Vector3(-8,0,20),Vector3(33,0,8),Vector3(39,0,35)]:
        _make_lamp(p)
    print("ASSET AUDIT: houses=",imported_house_count," trees=",imported_tree_count," mesh_instances=",imported_model_mesh_count)

func _build_city_grid() -> void:
    # Six secondary avenues in each direction turn the old single corridor into a navigable grid.
    var avenue_lines: Array[float] = [-144.0, -96.0, -48.0, 48.0, 96.0, 144.0]
    var asphalt := _material(Color(0.085,0.095,0.105),0.72,0.015)
    for x in avenue_lines:
        var road := _box(self,"NorthSouth Avenue",Vector3(x,0.012,0),Vector3(6.5,0.075,410),Color(0.085,0.095,0.105))
        road.material_override = asphalt
        for side in [-1.0,1.0]:
            _box(self,"Avenue Sidewalk",Vector3(x+side*5.0,0.105,0),Vector3(2.5,0.19,410),Color(0.19,0.19,0.18))
            _box(self,"Avenue Curb",Vector3(x+side*3.35,0.12,0),Vector3(0.18,0.22,410),Color(0.29,0.28,0.25))
    for z in avenue_lines:
        var road := _box(self,"EastWest Avenue",Vector3(0,0.018,z),Vector3(410,0.075,6.5),Color(0.085,0.095,0.105))
        road.material_override = asphalt
        for side in [-1.0,1.0]:
            _box(self,"Avenue Sidewalk",Vector3(0,0.105,z+side*5.0),Vector3(410,0.19,2.5),Color(0.19,0.19,0.18))
            _box(self,"Avenue Curb",Vector3(0,0.12,z+side*3.35),Vector3(410,0.22,0.18),Color(0.29,0.28,0.25))
    print("CITY GRID AUDIT: 6 north-south avenues + 6 east-west avenues; 410m city span")

func _populate_city_districts() -> void:
    # Procedural city blocks are placed between avenues, leaving the central story landmarks clear.
    var centers: Array[float] = [-168.0,-120.0,-72.0,72.0,120.0,168.0]
    var palette: Array[Color] = [
        Color(0.22,0.20,0.18), Color(0.25,0.24,0.22), Color(0.18,0.21,0.23),
        Color(0.27,0.23,0.20), Color(0.20,0.22,0.21), Color(0.24,0.25,0.25)
    ]
    var count := 0
    for x in centers:
        for z in centers:
            # Leave room for the police station, metro, hospital and the original high street.
            if absf(x) < 60.0 or absf(z + 18.0) < 58.0:
                continue
            if Vector2(x - 38.0,z - 48.0).length() < 30.0:
                continue
            var variation := int(absf(x * 3.0 + z * 5.0)) % palette.size()
            var width := 15.0 + float(int(absf(x + z)) % 3) * 2.0
            var depth := 15.0 + float(int(absf(x * 2.0 - z)) % 3) * 2.0
            var floors := 7.5 + float(count % 4) * 1.15
            _place_authored_district_building(Vector3(x,0,z),Vector3(width,floors,depth),palette[variation],count)
            count += 1
    # Open civic squares and a derelict industrial yard give the districts distinct breathing space.
    for plaza in [Vector3(-120,0,24),Vector3(120,0,24),Vector3(-120,0,-120),Vector3(120,0,-120)]:
        _box(self,"Abandoned civic plaza",plaza+Vector3(0,0.035,0),Vector3(25,0.07,21),Color(0.16,0.17,0.17))
        for corner in [Vector3(-9,0.15,-7),Vector3(9,0.15,-7),Vector3(-9,0.15,7),Vector3(9,0.15,7)]:
            _make_lamp(plaza+corner)
    _make_landmark(Vector3(-168,0,120),Vector3(26,9,24),Color(0.16,0.18,0.19),"مستودع صناعي")
    _make_landmark(Vector3(168,0,120),Vector3(24,8,22),Color(0.22,0.20,0.18),"مبنى البلدية القديم")
    print("CITY DISTRICT AUDIT: procedural buildings=",count+2," plazas=4 industrial/civic landmarks=2")



func _place_authored_district_building(pos: Vector3, size: Vector3, wall_color: Color, seed: int) -> void:
    # Prefer the ten authored, UV-unwrapped and PBR-textured GLB building shells
    # generated by the Blender asset pipeline. Keep a procedural fallback for missing assets.
    var specs: Array = [
        ["apartment_block.glb",16.0,11.0,3],
        ["medical_clinic.glb",14.0,10.0,2],
        ["administrative_office.glb",16.0,11.0,3],
        ["police_station_annex.glb",15.0,10.0,2],
        ["metro_station_concourse.glb",20.0,12.0,1],
        ["motel_building.glb",18.0,10.0,2],
        ["research_laboratory.glb",16.0,12.0,2],
        ["industrial_warehouse.glb",22.0,14.0,1],
        ["hospital_wing.glb",18.0,12.0,2],
        ["residential_tower_lobby.glb",14.0,12.0,1]
    ]
    var spec: Array = specs[seed % specs.size()]
    var path := "res://assets/buildings/" + str(spec[0])
    if DisplayServer.get_name() != "headless" and ResourceLoader.exists(path):
        var packed := load(path) as PackedScene
        if packed != null:
            var root := packed.instantiate() as Node3D
            if root != null:
                root.name = "AuthoredDistrict_" + str(spec[0]).trim_suffix(".glb") + "_%02d" % seed
                var scale_x := size.x / float(spec[1])
                var scale_z := size.z / float(spec[2])
                var scale_value := minf(scale_x,scale_z)
                # Avoid oversized imported structures in narrow medieval street blocks.
                scale_value = clampf(scale_value,0.72,1.08)
                root.position = pos
                root.scale = Vector3.ONE * scale_value
                add_child(root)
                var collision_body := StaticBody3D.new()
                collision_body.name = "BuildingExteriorCollision"
                var collision := CollisionShape3D.new()
                var shape := BoxShape3D.new()
                shape.size = Vector3(float(spec[1])*scale_value,float(spec[3])*3.25*scale_value,float(spec[2])*scale_value)
                collision.shape = shape
                collision.position.y = shape.size.y * 0.5
                collision_body.add_child(collision)
                root.add_child(collision_body)
                imported_model_mesh_count += _count_meshes(root)
                print("AUTHORED CITY BUILDING LOADED: ",path," scale=",snappedf(scale_value,0.01)," floors=",spec[3])
                return
    _make_district_building(pos,size,wall_color,seed)

func _make_district_building(pos: Vector3, size: Vector3, wall_color: Color, seed: int) -> void:
    # Multi-use European block with varied masonry, recessed windows, balconies and roof clutter.
    var root := Node3D.new()
    root.name = "DistrictBuilding_%02d" % seed
    root.position = pos
    add_child(root)
    var rng := RandomNumberGenerator.new()
    rng.seed = 91000 + seed * 7919
    var wall := _material(wall_color,0.96)
    var stone := _material(wall_color.darkened(0.30),0.94)
    var iron := _material(Color(0.055,0.065,0.072),0.78,0.42)
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.012,0.026,0.034)
    glass.roughness = 0.24
    glass.metallic = 0.18
    var warm := StandardMaterial3D.new()
    warm.albedo_color = Color(0.28,0.19,0.095)
    warm.emission_enabled = true
    warm.emission = Color(0.42,0.22,0.075)
    warm.emission_energy_multiplier = 0.28
    warm.roughness = 0.34
    var hx := size.x * 0.5
    var hz := size.z * 0.5
    var floors := maxi(3,int(round(size.y / 2.8)))
    var fh := size.y / float(floors)
    _box(root,"Stone foundation",Vector3(0,0.42,0),Vector3(size.x+0.5,0.84,size.z+0.5),stone.albedo_color,true)
    var shell := _box(root,"Weathered brick shell",Vector3(0,size.y*0.5,0),Vector3(size.x,size.y,size.z),wall_color,true)
    shell.material_override = _make_weathered_brick_material(wall_color)
    _box(root,"Roof parapet",Vector3(0,size.y+0.38,0),Vector3(size.x+0.55,0.72,size.z+0.55),stone.albedo_color,true)
    _box(root,"Front cornice",Vector3(0,size.y-0.18,-hz-0.10),Vector3(size.x+0.35,0.24,0.22),stone.albedo_color)
    _box(root,"Ground floor fascia",Vector3(0,3.05,-hz-0.12),Vector3(size.x+0.25,0.22,0.24),iron.albedo_color)
    var windows: Array[Transform3D] = []
    var surrounds: Array[Transform3D] = []
    var sills: Array[Transform3D] = []
    var warm_windows: Array[Transform3D] = []
    var side_windows: Array[Transform3D] = []
    var balconies: Array[Transform3D] = []
    var balcony_rails: Array[Transform3D] = []
    var balcony_posts: Array[Transform3D] = []
    var columns := maxi(2,int(floor(size.x / 4.2)))
    for floor_index in range(1,floors):
        var y := 1.55 + float(floor_index)*fh
        for column in range(columns):
            var x := -hx + (float(column)+0.5)*size.x/float(columns)
            var p := Vector3(x,y,-hz-0.075)
            windows.append(Transform3D(Basis.IDENTITY,p))
            surrounds.append(Transform3D(Basis.IDENTITY,p+Vector3(0,0,-0.10)))
            sills.append(Transform3D(Basis.IDENTITY,p+Vector3(0,-0.83,-0.15)))
            if (seed + floor_index*3 + column) % 9 == 0:
                warm_windows.append(Transform3D(Basis.IDENTITY,p+Vector3(0,0,-0.13)))
            if seed % 3 == 0 and column % 2 == 0:
                balconies.append(Transform3D(Basis.IDENTITY,Vector3(x,y-0.98,-hz-0.78)))
                balcony_rails.append(Transform3D(Basis.IDENTITY,Vector3(x,y-0.35,-hz-1.10)))
                for post in range(3):
                    balcony_posts.append(Transform3D(Basis.IDENTITY,Vector3(x-0.72+float(post)*0.72,y-0.62,-hz-1.10)))
        for side in [-1.0,1.0]:
            for side_index in range(2):
                var z := -hz + (float(side_index)+0.5)*size.z*0.5
                side_windows.append(Transform3D(Basis.IDENTITY,Vector3(side*(hx+0.075),y,z)))
    _add_district_multimesh(root,"Recessed facade glazing",Vector3(1.42,1.55,0.12),glass,windows)
    _add_district_multimesh(root,"Stone window surrounds",Vector3(1.66,1.78,0.10),stone,surrounds)
    _add_district_multimesh(root,"Projecting stone sills",Vector3(1.82,0.13,0.30),stone,sills)
    _add_district_multimesh(root,"Side elevation windows",Vector3(0.12,1.45,1.48),glass,side_windows)
    _add_district_multimesh(root,"Warm occupied windows",Vector3(1.30,1.42,0.13),warm,warm_windows)
    _add_district_multimesh(root,"Concrete balcony slabs",Vector3(2.0,0.14,0.82),stone,balconies)
    _add_district_multimesh(root,"Iron balcony rails",Vector3(1.95,0.10,0.10),iron,balcony_rails)
    _add_district_multimesh(root,"Balcony railing posts",Vector3(0.075,0.72,0.075),iron,balcony_posts)
    var shop_glass: Array[Transform3D] = []
    var shutters: Array[Transform3D] = []
    for column in range(columns):
        var x := -hx + (float(column)+0.5)*size.x/float(columns)
        var p := Transform3D(Basis.IDENTITY,Vector3(x,1.65,-hz-0.09))
        if (seed+column) % 4 == 0:
            shutters.append(p)
        else:
            shop_glass.append(p)
    _add_district_multimesh(root,"Abandoned shopfronts",Vector3(size.x/float(columns)*0.72,2.25,0.14),glass,shop_glass)
    _add_district_multimesh(root,"Corroded roller shutters",Vector3(size.x/float(columns)*0.72,2.1,0.12),iron,shutters)
    var roof_units: Array[Transform3D] = []
    var chimneys: Array[Transform3D] = []
    for roof_index in range(1+seed%3):
        var rx := rng.randf_range(-hx*0.68,hx*0.68)
        var rz := rng.randf_range(-hz*0.55,hz*0.55)
        roof_units.append(Transform3D(Basis.IDENTITY,Vector3(rx,size.y+0.95,rz)))
        if roof_index % 2 == 0:
            chimneys.append(Transform3D(Basis.IDENTITY,Vector3(rx+1.4,size.y+1.35,rz-1.0)))
    _add_district_multimesh(root,"Rooftop ventilation",Vector3(1.45,0.9,1.15),iron,roof_units)
    _add_district_multimesh(root,"Old masonry chimneys",Vector3(0.72,1.8,0.72),stone,chimneys)
    print("DISTRICT ARCHITECTURE AUDIT: ",root.name," floors=",floors," windows=",windows.size()," balconies=",balconies.size()," roof_units=",roof_units.size())

func _add_district_multimesh(parent: Node3D, node_name: String, dimensions: Vector3, material: Material, transforms: Array[Transform3D]) -> void:
    if transforms.is_empty():
        return
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.mesh = mesh
    mm.instance_count = transforms.size()
    for i in range(transforms.size()):
        mm.set_instance_transform(i,transforms[i])
    var instance := MultiMeshInstance3D.new()
    instance.name = node_name
    instance.multimesh = mm
    instance.material_override = material
    parent.add_child(instance)

func _make_urban_street_blocks() -> void:
    var positions := [-140.0, -112.0, -84.0, -56.0, -28.0, 0.0, 28.0, 56.0, 84.0, 112.0, 140.0]
    var brick_colors := [
        Color(0.24,0.19,0.16), Color(0.29,0.27,0.24), Color(0.20,0.22,0.23),
        Color(0.26,0.22,0.19), Color(0.31,0.29,0.25), Color(0.19,0.20,0.21),
        Color(0.25,0.23,0.21)
    ]
    for side in [-1.0, 1.0]:
        for i in range(positions.size()):
            # Leave the police-station frontage and the central junction readable.
            if side < 0.0 and i == 4:
                continue
            _make_urban_block(Vector3(side * 16.0, 0.0, positions[i]), side, i, brick_colors[i % brick_colors.size()])

func _make_urban_block(pos: Vector3, side: float, index: int, wall_color: Color) -> void:
    var height := 13.2 + float(index % 3) * 1.4
    var front := -side
    var body := _box(self, "UrbanBrickBlock_%s_%02d" % [str(int(side)), index],
        pos + Vector3(0.0, height * 0.5, 0.0), Vector3(16.0, height, 18.0), wall_color, true)
    body.material_override = _make_weathered_brick_material(wall_color)
    var facade_x := pos.x + front * 8.08
    var stone := _material(Color(0.31,0.30,0.27),0.91)
    var dark_glass := _material(Color(0.018,0.031,0.038),0.20,0.28)
    var iron := _material(Color(0.045,0.052,0.055),0.74,0.68)
    var rust := _material(Color(0.20,0.075,0.035),0.86,0.35)
    var courses: Array[Transform3D] = []
    for y in [3.05, 6.35, 9.65, height - 0.55]:
        courses.append(Transform3D(Basis.IDENTITY, Vector3(facade_x, y, pos.z)))
    _add_box_multimesh("FacadeStringCourses", Vector3(0.24,0.16,17.7), stone, courses)
    _box(self, "ShopfrontHeader", Vector3(facade_x + front*0.08, 3.0, pos.z),
        Vector3(0.18,0.22,17.5), Color(0.045,0.052,0.055))
    var shop_glass: Array[Transform3D] = []
    var shop_sills: Array[Transform3D] = []
    var shop_lintels: Array[Transform3D] = []
    for col in range(3):
        var z := pos.z + (float(col)-1.0)*5.35
        shop_glass.append(Transform3D(Basis.IDENTITY, Vector3(facade_x+front*0.10,1.65,z)))
        shop_sills.append(Transform3D(Basis.IDENTITY, Vector3(facade_x+front*0.18,0.48,z)))
        shop_lintels.append(Transform3D(Basis.IDENTITY, Vector3(facade_x+front*0.18,2.82,z)))
        if col == 1 and index % 2 == 0:
            _box(self,"ClosedRollerShutter",Vector3(facade_x+front*0.18,1.55,z),Vector3(0.12,2.0,2.1),Color(0.20,0.075,0.035))
    _add_box_multimesh("ShopfrontGlazing",Vector3(0.10,2.25,3.55),dark_glass,shop_glass)
    _add_box_multimesh("ShopfrontSills",Vector3(0.28,0.12,3.85),stone,shop_sills)
    _add_box_multimesh("ShopfrontLintels",Vector3(0.28,0.14,3.85),stone,shop_lintels)
    var upper_glass: Array[Transform3D] = []
    var upper_horizontal: Array[Transform3D] = []
    var upper_vertical: Array[Transform3D] = []
    var broken_boards: Array[Transform3D] = []
    var lit_windows: Array[Transform3D] = []
    for floor in range(3):
        var y := 4.55 + float(floor)*3.25
        for col in range(3):
            var z := pos.z + (float(col)-1.0)*5.35
            upper_glass.append(Transform3D(Basis.IDENTITY,Vector3(facade_x+front*0.12,y,z)))
            upper_horizontal.append(Transform3D(Basis.IDENTITY,Vector3(facade_x+front*0.20,y-0.88,z)))
            upper_horizontal.append(Transform3D(Basis.IDENTITY,Vector3(facade_x+front*0.20,y+0.88,z)))
            upper_vertical.append(Transform3D(Basis.IDENTITY,Vector3(facade_x+front*0.20,y,z-0.94)))
            upper_vertical.append(Transform3D(Basis.IDENTITY,Vector3(facade_x+front*0.20,y,z+0.94)))
            if (index + col + floor) % 4 == 0:
                broken_boards.append(Transform3D(Basis.IDENTITY,Vector3(facade_x+front*0.30,y,z)))
    _add_box_multimesh("UpperWindowGlass",Vector3(0.10,1.62,1.72),dark_glass,upper_glass)
    _add_box_multimesh("UpperWindowSillsAndLintels",Vector3(0.25,0.12,2.02),stone,upper_horizontal)
    _add_box_multimesh("UpperWindowJambs",Vector3(0.25,1.82,0.12),stone,upper_vertical)
    if not broken_boards.is_empty():
        _add_box_multimesh("BrokenWindowBoards",Vector3(0.08,0.18,1.75),rust,broken_boards)
    if index % 2 == 0:
        var landings: Array[Transform3D] = []
        var rails: Array[Transform3D] = []
        var posts: Array[Transform3D] = []
        var stairs: Array[Transform3D] = []
        for floor in range(3):
            var y := 3.35 + float(floor)*3.25
            var z := pos.z + 5.2
            landings.append(Transform3D(Basis.IDENTITY,Vector3(facade_x+front*1.05,y,z)))
            rails.append(Transform3D(Basis.IDENTITY,Vector3(facade_x+front*1.88,y+0.62,z)))
            for dz in [-1.9,-0.95,0.0,0.95,1.9]:
                posts.append(Transform3D(Basis.IDENTITY,Vector3(facade_x+front*1.88,y+0.60,z+dz)))
            if floor < 2:
                for step in range(7):
                    var t := float(step)/6.0
                    var stair_basis := Basis(Vector3(0,0,1),-front*0.62)
                    stairs.append(Transform3D(stair_basis,Vector3(facade_x+front*(2.15+1.25*t),y+0.20+1.0*t,z-2.25)))
        _add_box_multimesh("FireEscapeLandings",Vector3(1.75,0.13,4.1),iron,landings)
        _add_box_multimesh("FireEscapeOuterRails",Vector3(0.10,1.2,4.1),iron,rails)
        _add_box_multimesh("FireEscapeRailingPosts",Vector3(0.10,1.2,0.10),iron,posts)
        _add_box_multimesh("FireEscapeStairTreads",Vector3(0.85,0.09,0.48),iron,stairs)
    _box(self,"RoofParapet",Vector3(pos.x,height+0.38,pos.z),Vector3(16.2,0.76,18.2),Color(0.31,0.30,0.27))
    if index % 3 == 0:
        _box(self,"RooftopWaterTank",Vector3(pos.x+side*2.8,height+1.55,pos.z-4.0),Vector3(2.4,2.3,2.4),Color(0.045,0.052,0.055))
    # Small, repeated facade services break up the procedural silhouette without
    # adding expensive individual draw calls.
    var drainpipes: Array[Transform3D] = []
    var pipe_brackets: Array[Transform3D] = []
    var air_conditioners: Array[Transform3D] = []
    var cable_runs: Array[Transform3D] = []
    for pipe_side in [-1.0, 1.0]:
        var pipe_z: float = pos.z + float(pipe_side) * 8.55
        drainpipes.append(Transform3D(Basis.IDENTITY, Vector3(facade_x + front * 0.28, height * 0.5, pipe_z)))
        for floor_index in range(4):
            pipe_brackets.append(Transform3D(Basis.IDENTITY, Vector3(facade_x + front * 0.39, 1.2 + float(floor_index) * 3.25, pipe_z)))
        if pipe_side > 0.0:
            for floor_index in range(2):
                air_conditioners.append(Transform3D(Basis.IDENTITY, Vector3(facade_x + front * 0.42, 5.0 + float(floor_index) * 3.25, pos.z - 5.1)))
    _add_box_multimesh("WeatheredRainwaterDownpipes", Vector3(0.12, height, 0.12), iron, drainpipes)
    _add_box_multimesh("DownpipeWallBrackets", Vector3(0.28, 0.055, 0.16), rust, pipe_brackets)
    _add_box_multimesh("FacadeAirConditioningUnits", Vector3(0.72, 0.48, 0.42), dark_glass, air_conditioners)
    for cable_index in range(3):
        var cable_y := 2.9 + float(cable_index) * 0.13
        cable_runs.append(Transform3D(Basis.IDENTITY, Vector3(facade_x + front * 0.31, cable_y, pos.z)))
    _add_box_multimesh("ShopfrontServiceCables", Vector3(0.045, 0.045, 16.8), iron, cable_runs)
    # Architectural wear: stone corner quoins, rain-stained masonry and a few
    # occupied-looking windows. MultiMesh keeps the extra facade detail inexpensive.
    var corner_stones: Array[Transform3D] = []
    var grime_bands: Array[Transform3D] = []
    for floor_index in range(5):
        var stone_y := 0.72 + float(floor_index) * 2.48
        for corner_z in [-8.72, 8.72]:
            corner_stones.append(Transform3D(Basis.IDENTITY, Vector3(facade_x + front * 0.16, stone_y, pos.z + corner_z)))
        if floor_index < 4:
            grime_bands.append(Transform3D(Basis.IDENTITY, Vector3(facade_x + front * 0.055, 1.8 + float(floor_index) * 3.05, pos.z - 2.68)))
            grime_bands.append(Transform3D(Basis.IDENTITY, Vector3(facade_x + front * 0.055, 1.8 + float(floor_index) * 3.05, pos.z + 2.68)))
    _add_box_multimesh("FacadeCornerStoneQuoins", Vector3(0.30, 0.72, 0.42), stone, corner_stones)
    var grime_material := _material(Color(0.105, 0.095, 0.082), 1.0)
    _add_box_multimesh("RainStreakedFacadeBands", Vector3(0.025, 2.25, 0.34), grime_material, grime_bands)

    var lit_glass := StandardMaterial3D.new()
    lit_glass.albedo_color = Color(0.22, 0.17, 0.095)
    lit_glass.roughness = 0.32
    lit_glass.metallic = 0.12
    lit_glass.emission_enabled = true
    lit_glass.emission = Color(0.62, 0.34, 0.12)
    lit_glass.emission_energy_multiplier = 0.32

    for floor_index in range(3):
        for col in range(3):
            if (index * 7 + floor_index * 3 + col) % 8 == 0:
                var lit_y := 4.55 + float(floor_index) * 3.25
                var lit_z := pos.z + (float(col) - 1.0) * 5.35
                lit_windows.append(Transform3D(Basis.IDENTITY, Vector3(facade_x + front * 0.145, lit_y, lit_z)))
    _add_box_multimesh("SparseWarmOccupiedWindows", Vector3(0.105, 1.52, 1.62), lit_glass, lit_windows)
    # Rooftop service clutter breaks the repeated block silhouette and reads clearly
    # from elevated camera angles; grouped into MultiMeshes to protect mobile draw calls.
    var chimney_stacks: Array[Transform3D] = []
    var chimney_caps: Array[Transform3D] = []
    var roof_hatches: Array[Transform3D] = []
    var rooftop_hvac: Array[Transform3D] = []
    var antenna_masts: Array[Transform3D] = []
    var antenna_crossbars: Array[Transform3D] = []
    if index % 2 == 0:
        chimney_stacks.append(Transform3D(Basis.IDENTITY, Vector3(pos.x - side * 4.8, height + 0.95, pos.z - 5.8)))
        chimney_caps.append(Transform3D(Basis.IDENTITY, Vector3(pos.x - side * 4.8, height + 1.92, pos.z - 5.8)))
    if index % 3 != 1:
        chimney_stacks.append(Transform3D(Basis.IDENTITY, Vector3(pos.x + side * 4.9, height + 0.72, pos.z + 5.9)))
        chimney_caps.append(Transform3D(Basis.IDENTITY, Vector3(pos.x + side * 4.9, height + 1.48, pos.z + 5.9)))
    roof_hatches.append(Transform3D(Basis.IDENTITY, Vector3(pos.x + side * 1.8, height + 0.48, pos.z - 1.8)))
    if index % 2 == 1:
        rooftop_hvac.append(Transform3D(Basis.IDENTITY, Vector3(pos.x - side * 2.4, height + 0.72, pos.z + 2.8)))
        rooftop_hvac.append(Transform3D(Basis.IDENTITY, Vector3(pos.x - side * 0.8, height + 0.72, pos.z + 2.8)))
    if index % 3 == 0:
        antenna_masts.append(Transform3D(Basis.IDENTITY, Vector3(pos.x + side * 5.8, height + 1.45, pos.z - 2.8)))
        antenna_crossbars.append(Transform3D(Basis.IDENTITY, Vector3(pos.x + side * 5.8, height + 1.95, pos.z - 2.8)))
    _add_box_multimesh("WeatheredRoofChimneyStacks", Vector3(0.62, 1.75, 0.62), rust, chimney_stacks)
    _add_box_multimesh("RoofChimneyStoneCaps", Vector3(0.86, 0.16, 0.86), stone, chimney_caps)
    _add_box_multimesh("RoofAccessHatches", Vector3(1.15, 0.48, 1.35), iron, roof_hatches)
    _add_box_multimesh("RooftopVentilationUnits", Vector3(1.15, 0.82, 0.92), dark_glass, rooftop_hvac)
    _add_box_multimesh("RooftopAntennaMasts", Vector3(0.055, 2.9, 0.055), iron, antenna_masts)
    _add_box_multimesh("RooftopAntennaCrossbars", Vector3(0.85, 0.055, 0.055), iron, antenna_crossbars)
    print("URBAN BLOCK AUDIT: ", body.name, " floors=4 fire_escape=", index%2==0, " drainpipes=", drainpipes.size(), " AC_units=", air_conditioners.size(), " quoins=", corner_stones.size(), " lit_windows=", lit_windows.size())

func _add_box_multimesh(node_name: String, dimensions: Vector3, material: Material, transforms: Array[Transform3D]) -> void:
    if transforms.is_empty():
        return
    var box := BoxMesh.new()
    box.size = dimensions
    var instances := MultiMesh.new()
    instances.transform_format = MultiMesh.TRANSFORM_3D
    instances.mesh = box
    instances.instance_count = transforms.size()
    for i in range(transforms.size()):
        instances.set_instance_transform(i, transforms[i])
    var node := MultiMeshInstance3D.new()
    node.name = node_name
    node.multimesh = instances
    node.material_override = material
    add_child(node)

func _place_house(pos: Vector3, color: Color, index: int) -> void:
    var paths := ["res://assets/village_house_lod1.glb","res://assets/red_cottage_lod1.glb","res://assets/timber_frame_house_lod2.glb"]
    var path: String = paths[index%paths.size()]
    if DisplayServer.get_name() != "headless" and ResourceLoader.exists(path):
        var packed := load(path) as PackedScene
        if packed:
            var model := packed.instantiate() as Node3D
            if model:
                _remove_empty_mesh_instances(model)
                var house_mesh_count := _count_meshes(model)
                var house_triangles := _count_mesh_triangles(model)
                # A detailed building may be a single combined mesh; judge geometry,
                # not the number of MeshInstance3D nodes.
                if house_mesh_count >= 1 and house_triangles >= 1800:
                    model.position = pos
                    model.scale = Vector3.ONE * 1.35
                    add_child(model)
                    imported_house_count += 1
                    imported_model_mesh_count += house_mesh_count
                    print("GLB BUILDING ACCEPTED: ", path, " mesh_count=", house_mesh_count, " triangles=", house_triangles)
                    _box(self,"House collision",pos+Vector3(0,2.4,0),Vector3(10,5,9),Color(0,0,0,0),true).visible=false
                    return
                model.free()
                print("GLB BUILDING REJECTED: insufficient triangle detail ", path, " mesh_count=", house_mesh_count, " triangles=", house_triangles)
    _make_landmark(pos,Vector3(10,5.2,9),color,"منزل مهجور")
    imported_house_count += 1

func _make_landmark(pos: Vector3, size: Vector3, color: Color, label: String) -> void:
    # Modular facade: layered masonry, recessed openings, pitched roof and weathered trim.
    # Interior gameplay remains in the dedicated campaign room, so the shell is a visual landmark.
    var root := Node3D.new()
    root.name = label
    root.position = pos
    add_child(root)
    var wall_mat := _material(color, 0.96)
    var stone_mat := _material(Color(0.105,0.115,0.12),0.94)
    var trim_mat := _material(Color(0.055,0.065,0.072),0.82)
    var glass_mat := StandardMaterial3D.new()
    glass_mat.albedo_color = Color(0.012,0.025,0.034)
    glass_mat.roughness = 0.22
    glass_mat.metallic = 0.32
    glass_mat.emission_enabled = true
    glass_mat.emission = Color(0.012,0.022,0.028)
    _box(root,"Masonry foundation",Vector3(0,0.28,0),Vector3(size.x+0.45,0.56,size.z+0.45),stone_mat.albedo_color,true)
    var brick_mat := _make_weathered_brick_material(color)
    var rear_wall := _box(root,"Rear masonry wall",Vector3(0,size.y*0.5, size.z*0.46),Vector3(size.x,size.y,size.z*0.08),color,true)
    rear_wall.material_override = brick_mat
    var left_wall := _box(root,"Left masonry wall",Vector3(-size.x*0.46,size.y*0.5,0),Vector3(size.x*0.08,size.y,size.z),color,true)
    left_wall.material_override = brick_mat
    var right_wall := _box(root,"Right masonry wall",Vector3(size.x*0.46,size.y*0.5,0),Vector3(size.x*0.08,size.y,size.z),color,true)
    right_wall.material_override = brick_mat
    # Front is split around a visible entrance instead of presenting a featureless solid cube.
    var side_width := maxf(1.0,(size.x-2.2)*0.5)
    var front_left := _box(root,"Front facade left",Vector3(-(size.x-side_width)*0.5,size.y*0.5,-size.z*0.46),Vector3(side_width,size.y,size.z*0.08),color,true)
    front_left.material_override = brick_mat
    var front_right := _box(root,"Front facade right",Vector3((size.x-side_width)*0.5,size.y*0.5,-size.z*0.46),Vector3(side_width,size.y,size.z*0.08),color,true)
    front_right.material_override = brick_mat
    _box(root,"Entrance lintel",Vector3(0,size.y-0.32,-size.z*0.46),Vector3(2.25,0.64,size.z*0.08),stone_mat.albedo_color,true)
    _box(root,"Entrance recess",Vector3(0,1.18,-size.z*0.515),Vector3(1.72,2.36,0.12),trim_mat.albedo_color)
    _box(root,"Entrance door",Vector3(0,1.12,-size.z*0.535),Vector3(1.35,2.20,0.10),Color(0.075,0.065,0.052))
    _box(root,"Door glass slit",Vector3(0.30,1.55,-size.z*0.595),Vector3(0.22,0.72,0.025),glass_mat.albedo_color)
    _box(root,"Door handle",Vector3(-0.43,1.05,-size.z*0.60),Vector3(0.055,0.32,0.055),Color(0.42,0.36,0.22))
    # Recessed windows with frames and sills on both sides of the entrance.
    var window_count := 2 if size.x < 16.0 else 3
    for side in [-1.0,1.0]:
        for index in range(window_count):
            var x: float = float(side)*(1.65 + float(index)*maxf(2.0,(size.x*0.5-2.8)/float(window_count)))
            var y := minf(size.y*0.66, maxf(1.8,size.y-1.6))
            _box(root,"Window recess",Vector3(x,y,-size.z*0.515),Vector3(1.22,1.34,0.10),trim_mat.albedo_color)
            _box(root,"Window glass",Vector3(x,y,-size.z*0.58),Vector3(0.96,1.08,0.035),glass_mat.albedo_color)
            _box(root,"Window sill",Vector3(x,y-0.72,-size.z*0.59),Vector3(1.42,0.12,0.20),stone_mat.albedo_color)
            _box(root,"Window lintel",Vector3(x,y+0.72,-size.z*0.59),Vector3(1.42,0.12,0.20),stone_mat.albedo_color)
    # Pitched roof planes, fascia and gutter-like edges replace the flat slab roof.
    var roof_width := size.x*0.58
    var roof_depth := size.z+1.0
    var roof_angle := deg_to_rad(27.0)
    for side in [-1.0,1.0]:
        var roof_panel := MeshInstance3D.new()
        var roof_mesh := BoxMesh.new()
        roof_mesh.size = Vector3(roof_width,0.28,roof_depth)
        roof_panel.mesh = roof_mesh
        roof_panel.position = Vector3(side*roof_width*0.38,size.y+roof_width*0.18,-0.02)
        roof_panel.rotation.z = -side*roof_angle
        roof_panel.material_override = _material(Color(0.055,0.067,0.078),0.88)
        root.add_child(roof_panel)
        _box(root,"Roof fascia",Vector3(side*size.x*0.48,size.y+0.25,0),Vector3(0.18,0.35,roof_depth),Color(0.035,0.045,0.052))
    _box(root,"Roof ridge",Vector3(0,size.y+roof_width*0.36,0),Vector3(0.22,0.22,roof_depth),Color(0.035,0.045,0.052))
    # Corroded corner trim and a weathered sign establish architectural scale.
    for side in [-1.0,1.0]:
        _box(root,"Facade corner trim",Vector3(side*size.x*0.47,size.y*0.5,-size.z*0.50),Vector3(0.22,size.y,0.20),stone_mat.albedo_color)
    var sign := Label3D.new()
    sign.text = label
    sign.position = Vector3(0,size.y+0.75,-size.z*0.62)
    sign.font_size = 30
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sign.modulate = Color(0.78,0.82,0.82)
    root.add_child(sign)

func _make_tree(pos: Vector3, scale_value: float) -> void:
    var tree_scene: PackedScene
    if DisplayServer.get_name() != "headless" and ResourceLoader.exists("res://assets/tree_small_02.glb"):
        tree_scene = load("res://assets/tree_small_02.glb") as PackedScene
    elif DisplayServer.get_name() != "headless" and ResourceLoader.exists("res://assets/spooky_tree_lod2.glb"):
        tree_scene = load("res://assets/spooky_tree_lod2.glb") as PackedScene
    elif DisplayServer.get_name() != "headless" and ResourceLoader.exists("res://assets/norway_spruce_lod2.glb"):
        tree_scene = load("res://assets/norway_spruce_lod2.glb") as PackedScene
    if tree_scene:
        var tree := tree_scene.instantiate() as Node3D
        if tree:
            _remove_empty_mesh_instances(tree)
            var tree_mesh_count := _count_meshes(tree)
            var tree_triangles := _count_mesh_triangles(tree)
            # High-quality scanned trees are often one combined mesh. Validate actual
            # triangle density rather than requiring an arbitrary number of mesh nodes.
            if tree_mesh_count >= 1 and tree_triangles >= 5000:
                tree.position=pos
                tree.rotation.y = float(int(absf(pos.x*3.0+pos.z)) % 6) * PI / 3.0
                tree.scale=Vector3.ONE*scale_value
                add_child(tree)
                if imported_tree_count == 0:
                    print("GLB TREE ACCEPTED: ", "res://assets/tree_small_02.glb" if ResourceLoader.exists("res://assets/tree_small_02.glb") else "fallback tree asset", " mesh_count=",tree_mesh_count," triangles=",tree_triangles)
                imported_tree_count += 1
                imported_model_mesh_count += tree_mesh_count
                return
            tree.free()
            print("GLB TREE REJECTED: insufficient triangle detail; using layered fallback meshes=",tree_mesh_count," triangles=",tree_triangles)
    # Multi-layer conifer silhouette with irregular foliage clusters and visible branches.
    var trunk := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius=0.13*scale_value
    cylinder.bottom_radius=0.34*scale_value
    cylinder.height=4.2*scale_value
    trunk.mesh=cylinder
    trunk.position=pos+Vector3(0,2.1*scale_value,0)
    trunk.material_override=_material(Color(0.075,0.061,0.052),0.98)
    add_child(trunk)
    var foliage_colors := [Color(0.025,0.060,0.052),Color(0.035,0.078,0.064),Color(0.045,0.085,0.071)]
    for tier in range(4):
        var crown := MeshInstance3D.new()
        var cone := CylinderMesh.new()
        cone.top_radius=0.06*scale_value
        cone.bottom_radius=(1.15-float(tier)*0.17)*scale_value
        cone.height=(2.65-float(tier)*0.28)*scale_value
        crown.mesh=cone
        crown.position=pos+Vector3(0,(2.25+float(tier)*0.72)*scale_value,0)
        crown.material_override=_material(foliage_colors[tier%foliage_colors.size()],0.98)
        add_child(crown)
        for branch_side in [-1.0,1.0]:
            var branch := MeshInstance3D.new()
            var branch_mesh := CylinderMesh.new()
            branch_mesh.top_radius=0.035*scale_value
            branch_mesh.bottom_radius=0.075*scale_value
            branch_mesh.height=1.05*scale_value
            branch.mesh=branch_mesh
            branch.position=pos+Vector3(branch_side*(0.62-float(tier)*0.10)*scale_value,(2.45+float(tier)*0.72)*scale_value,0.0)
            branch.rotation.z=branch_side*deg_to_rad(48.0)
            branch.material_override=_material(Color(0.065,0.052,0.043),0.96)
            add_child(branch)
    imported_tree_count += 1
    imported_model_mesh_count += 13

func _make_lamp(pos: Vector3) -> void:
    var pole := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius=0.06
    mesh.bottom_radius=0.12
    mesh.height=5.5
    pole.mesh=mesh
    pole.position=pos+Vector3(0,2.75,0)
    pole.material_override=_material(Color(0.06,0.07,0.08),0.45,0.6)
    add_child(pole)
    var light := OmniLight3D.new()
    light.position=pos+Vector3(0,5.5,0)
    light.light_color=Color(0.68,0.72,0.76)
    light.light_energy=0.65
    light.omni_range=8.0
    add_child(light)

# Remove invalid empty mesh placeholders found in third-party GLB scenes.
# This prevents Godot from querying surfaces on a null mesh resource.
func _remove_empty_mesh_instances(node: Node) -> int:
    var removed := 0
    for child in node.get_children():
        if child is MeshInstance3D and (child as MeshInstance3D).mesh == null:
            node.remove_child(child)
            child.free()
            removed += 1
        else:
            removed += _remove_empty_mesh_instances(child)
    return removed
func _count_meshes(node: Node) -> int:
    var count := 0
    if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
        count += 1
    for child in node.get_children():
        count += _count_meshes(child)
    return count

func _count_mesh_triangles(node: Node) -> int:
    var total := 0
    if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
        var mesh: Mesh = (node as MeshInstance3D).mesh
        var mesh_id := mesh.get_instance_id()
        if mesh_triangle_cache.has(mesh_id):
            total += int(mesh_triangle_cache[mesh_id])
        else:
            var triangle_count := int(mesh.get_faces().size() / 3)
            mesh_triangle_cache[mesh_id] = triangle_count
            total += triangle_count
    for child in node.get_children():
        total += _count_mesh_triangles(child)
    return total

func _place_polyhaven_facade(path: String, pos: Vector3, scale_value: float) -> void:
    if DisplayServer.get_name() == "headless" or not ResourceLoader.exists(path):
        return
    var packed := load(path) as PackedScene
    if packed == null:
        push_error("POLY HAVEN FACADE FAILED TO LOAD: " + path)
        return
    var model := packed.instantiate() as Node3D
    if model == null:
        push_error("POLY HAVEN FACADE ROOT IS NOT Node3D: " + path)
        return
    _remove_empty_mesh_instances(model)
    var triangles := _count_mesh_triangles(model)
    if triangles < 10000:
        push_error("POLY HAVEN FACADE FAILED DETAIL GATE: %s triangles=%d" % [path, triangles])
        model.free()
        return
    model.position = pos
    model.scale = Vector3.ONE * scale_value
    add_child(model)
    imported_model_mesh_count += _count_meshes(model)
    print("POLY HAVEN FACADE LOADED: ", path, " triangles=", triangles)

func _build_player() -> void:
    player=CharacterBody3D.new()
    player.name="Adam Cole"
    player.position=Vector3(0,0.2,30)
    add_child(player)
    var capsule := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius=0.36
    shape.height=1.8
    capsule.shape=shape
    capsule.position.y=0.9
    player.add_child(capsule)
    player_collision_shape = capsule
    var hero: Node3D
    if DisplayServer.get_name() != "headless" and ResourceLoader.exists("res://assets/characters/adam_cole.glb"):
        var packed := load("res://assets/characters/adam_cole.glb") as PackedScene
        if packed:
            hero=packed.instantiate() as Node3D
            if hero:
                _remove_empty_mesh_instances(hero)
                hero.scale=Vector3.ONE
                hero.rotation.y=PI
                hero.position.y=0.0
                player.add_child(hero)
                hero_model = hero
                _configure_hero_animations(hero)
                print("HERO MODEL LOADED: Ara 3D Gen Adam Cole, real-scale GLB")
    if hero==null:
        var body := MeshInstance3D.new()
        var body_mesh := CapsuleMesh.new()
        body_mesh.radius=0.34
        body_mesh.height=1.55
        body.mesh=body_mesh
        body.position.y=0.95
        body.material_override=_material(Color(0.12,0.15,0.18))
        player.add_child(body)
    camera_pivot=Node3D.new()
    camera_pivot.position=Vector3(0,1.58,0)
    player.add_child(camera_pivot)
    var spring_arm := SpringArm3D.new()
    spring_arm.name = "SpringArm3D"
    # Keep a true over-the-shoulder distance. The player capsule is explicitly
    # excluded: otherwise the spring-arm ray starts inside Adam's own collider
    # and retracts the camera into his head/shoulders.
    spring_arm.spring_length = 5.2
    spring_arm.margin = 0.22
    spring_arm.collision_mask = 1
    spring_arm.add_excluded_object(player.get_rid())
    # SpringArm3D casts along local +Z; the Camera3D naturally looks along -Z.
    # This places the camera behind Adam while keeping the view aimed forward.
    camera_pivot.add_child(spring_arm)
    camera=Camera3D.new()
    camera.name = "Camera3D"
    camera.position=Vector3.ZERO
    camera.fov=58
    camera.current=true
    spring_arm.add_child(camera)
    flashlight=SpotLight3D.new()
    flashlight.position=Vector3(0,0.1,0)
    flashlight.rotation_degrees=Vector3(-4,0,0)
    flashlight.light_color=Color(0.82,0.88,1.0)
    flashlight.light_energy=3.6
    flashlight.spot_range=25.0
    flashlight.spot_angle=29.0
    flashlight.shadow_enabled = not OS.has_feature("mobile")
    camera.add_child(flashlight)

func _configure_hero_animations(root: Node) -> void:
    hero_animator = _find_animation_player(root)
    if not is_instance_valid(hero_animator):
        print("HERO ANIMATION AUDIT: no AnimationPlayer found; procedural idle fallback")
        return
    var clips := hero_animator.get_animation_list()
    for clip in clips:
        var lower := clip.to_lower()
        var normalized := _normalize_animation_name(str(clip))
        # Adam carries a pistol, so prefer the matching armed locomotion set.
        if normalized.begins_with("pistolidle"):
            hero_idle_clip = clip
        elif hero_idle_clip == "" and lower == "idle":
            hero_idle_clip = clip
        elif hero_idle_clip == "" and (lower.contains("idle") or lower.contains("stand")):
            hero_idle_clip = clip
        # Prefer unarmed walk/run for natural arm swing while the weapon is holstered.
        # Keep pistol locomotion as a fallback for rigs without standard clips.
        if normalized == "walk":
            hero_walk_clip = clip
        elif hero_walk_clip == "" and normalized == "pistolwalk":
            hero_walk_clip = clip
        elif hero_walk_clip == "" and lower.contains("walk"):
            hero_walk_clip = clip
        if normalized == "run":
            hero_run_clip = clip
        elif hero_run_clip == "" and normalized == "pistolrun":
            hero_run_clip = clip
        elif hero_run_clip == "" and (lower.contains("run") or lower.contains("jog")):
            hero_run_clip = clip
    if hero_idle_clip == "" and clips.size() > 0:
        hero_idle_clip = clips[0]
    if hero_walk_clip == "":
        hero_walk_clip = hero_run_clip if hero_run_clip != "" else hero_idle_clip
    if hero_run_clip == "":
        hero_run_clip = hero_walk_clip
    # Locomotion clips must loop; imported GLB clips often arrive as one-shots.
    # Without this, Adam's legs complete one cycle and freeze while the body keeps moving.
    for locomotion_clip in [hero_idle_clip, hero_walk_clip, hero_run_clip]:
        if locomotion_clip != "":
            var locomotion_animation := hero_animator.get_animation(locomotion_clip)
            if locomotion_animation != null:
                locomotion_animation.loop_mode = Animation.LOOP_LINEAR
    hero_current_clip = hero_idle_clip
    if hero_idle_clip != "":
        hero_animator.play(hero_idle_clip)
    # Use direct AnimationPlayer cross-fades for locomotion on Android.
    # This avoids AnimationTree blend graphs freezing imported GLB rigs whose
    # animation tracks are nested under different skeleton paths.
    hero_animation_tree = null
    print("HERO ANIMATION AUDIT: clips=", clips, " idle=", hero_idle_clip.to_lower(), " walk=", hero_walk_clip.to_lower(), " run=", hero_run_clip.to_lower(), " direct_player=true looping=true")

func _build_hero_animation_tree() -> void:
    if not is_instance_valid(hero_animator):
        return
    hero_animation_tree = AnimationTree.new()
    hero_animation_tree.name = "AnimationTree"
    player.add_child(hero_animation_tree)
    hero_animation_tree.anim_player = hero_animation_tree.get_path_to(hero_animator)
    hero_blend_space = AnimationNodeBlendSpace1D.new()
    hero_blend_space.min_space = 0.0
    hero_blend_space.max_space = RUN_SPEED
    hero_blend_space.snap = 0.05
    var idle_node := AnimationNodeAnimation.new()
    idle_node.animation = hero_idle_clip
    var walk_node := AnimationNodeAnimation.new()
    walk_node.animation = hero_walk_clip
    var run_node := AnimationNodeAnimation.new()
    run_node.animation = hero_run_clip
    hero_blend_space.add_blend_point(idle_node, 0.0)
    hero_blend_space.add_blend_point(walk_node, WALK_SPEED)
    hero_blend_space.add_blend_point(run_node, RUN_SPEED)
    var blend_tree := AnimationNodeBlendTree.new()
    blend_tree.add_node("Locomotion", hero_blend_space, Vector2(260, 120))
    blend_tree.connect_node("output", 0, "Locomotion")
    hero_animation_tree.tree_root = blend_tree
    hero_animation_tree.active = true
    hero_animation_tree.set("parameters/Locomotion/blend_position", 0.0)
    hero_animator.stop()


func _find_animation_player(node: Node) -> AnimationPlayer:
    var candidates: Array[AnimationPlayer] = []
    _collect_animation_players(node, candidates)
    var best: AnimationPlayer
    var best_score := -1
    for candidate in candidates:
        var score := 0
        for clip in candidate.get_animation_list():
            var normalized := _normalize_animation_name(str(clip))
            if normalized.contains("idle") or normalized.contains("stand"):
                score += 1
            if normalized.contains("walk"):
                score += 3
            if normalized.contains("run") or normalized.contains("jog"):
                score += 3
        if score > best_score:
            best_score = score
            best = candidate
    return best

func _collect_animation_players(node: Node, result: Array[AnimationPlayer]) -> void:
    if node is AnimationPlayer:
        result.append(node as AnimationPlayer)
    for child in node.get_children():
        _collect_animation_players(child, result)

func _update_hero_animation(is_moving: bool, is_running: bool) -> void:
    if not is_instance_valid(hero_animator) or hero_action_timer > 0.0:
        return
    if is_instance_valid(hero_animation_tree):
        if not hero_animation_tree.active:
            hero_animation_tree.active = true
        var blend_speed := Vector2(player.velocity.x, player.velocity.z).length()
        hero_animation_tree.set("parameters/Locomotion/blend_position", clampf(blend_speed, 0.0, RUN_SPEED))
        return
    var desired := hero_idle_clip
    if is_moving:
        desired = hero_run_clip if is_running else hero_walk_clip
    if desired == "":
        return
    var locomotion_animation := hero_animator.get_animation(desired)
    if locomotion_animation != null:
        locomotion_animation.loop_mode = Animation.LOOP_LINEAR
    if desired != hero_current_clip or not hero_animator.is_playing():
        hero_animator.play(desired, 0.18)
        hero_current_clip = desired
    hero_animator.speed_scale = 1.12 if is_running else (0.92 if is_moving else 1.0)

func _play_hero_action(action_name: String) -> void:
    if not is_instance_valid(hero_animator):
        return
    var selected := ""
    for clip in hero_animator.get_animation_list():
        if clip.to_lower() == action_name.to_lower():
            selected = clip
            break
    if selected == "":
        var wanted := _normalize_animation_name(action_name)
        for clip in hero_animator.get_animation_list():
            var normalized := _normalize_animation_name(str(clip))
            if (wanted == "pickup" and normalized.contains("pickup")) or (wanted == "pistolfire" and (normalized.contains("pistol") and (normalized.contains("fire") or normalized.contains("shoot")))):
                selected = str(clip)
                break
    if selected == "":
        return
    var animation := hero_animator.get_animation(selected)
    if animation == null:
        return
    animation.loop_mode = Animation.LOOP_NONE
    if is_instance_valid(hero_animation_tree):
        hero_animation_tree.active = false
    hero_animator.speed_scale = 1.0
    hero_animator.play(selected, 0.08)
    hero_current_clip = selected
    hero_action_timer = maxf(0.25, animation.length)

func _build_enemy() -> void:
    enemy=CharacterBody3D.new()
    enemy.name="The Hollow"
    enemy.position=Vector3(-17,0.2,-29)
    add_child(enemy)
    var capsule := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius=0.43
    shape.height=2.0
    capsule.shape=shape
    capsule.position.y=1.0
    enemy.add_child(capsule)
    var variants := {
        "walker":"res://assets/creatures/zombie_walker.glb",
        "runner":"res://assets/creatures/zombie_runner.glb",
        "brute":"res://assets/creatures/zombie_brute.glb"
    }
    for variant_name in variants:
        var asset_path: String = variants[variant_name]
        if not ResourceLoader.exists(asset_path):
            push_error("CREATURE MODEL MISSING: " + asset_path)
            continue
        var packed := load(asset_path) as PackedScene
        if packed == null:
            push_error("CREATURE MODEL FAILED TO IMPORT: " + asset_path)
            continue
        var model := packed.instantiate() as Node3D
        if model == null:
            push_error("CREATURE ROOT IS NOT Node3D: " + asset_path)
            continue
        model.name = "Creature_" + variant_name
        model.scale = Vector3.ONE
        # The GLBs face +Z; CharacterBody3D.look_at faces -Z.
        model.rotation.y = PI
        _remove_empty_mesh_instances(model)
        enemy.add_child(model)
        enemy_models[variant_name] = model
        var animator := _find_animation_player(model)
        if animator == null:
            push_error("CREATURE HAS NO AnimationPlayer: " + asset_path)
        else:
            enemy_animators[variant_name] = animator
        model.visible = false
        print("CREATURE MODEL LOADED: ", variant_name, " meshes=", _count_meshes(model), " clips=", animator.get_animation_list() if animator != null else [])
    _set_enemy_variant(_enemy_variant_for_clues())
    enemy.visible=false
    if enemy_models.is_empty():
        push_error("No rigged creature model could be loaded; refusing to create a capsule monster.")

func _build_distant_watcher() -> void:
    # A single authored creature silhouette creates a readable threat in the first
    # street view without triggering combat or duplicating the active enemy AI.
    var asset_path := "res://assets/creatures/zombie_walker.glb"
    if not ResourceLoader.exists(asset_path):
        push_warning("DISTANT WATCHER SKIPPED: zombie_walker.glb is unavailable")
        return
    var packed := load(asset_path) as PackedScene
    if packed == null:
        push_warning("DISTANT WATCHER SKIPPED: creature scene failed to import")
        return
    var watcher := packed.instantiate() as Node3D
    if watcher == null:
        push_warning("DISTANT WATCHER SKIPPED: creature root is not Node3D")
        return
    watcher.name = "DistantStreetWatcher"
    watcher.position = Vector3(2.2, 0.0, 4.0)
    watcher.rotation.y = 0.0
    watcher.scale = Vector3.ONE * 0.92
    _remove_empty_mesh_instances(watcher)
    add_child(watcher)
    var animator := _find_animation_player(watcher)
    if animator != null:
        var clips := animator.get_animation_list()
        var idle_clip := ""
        for clip in clips:
            if _normalize_animation_name(str(clip)).contains("idle"):
                idle_clip = str(clip)
                break
        if idle_clip == "" and not clips.is_empty():
            idle_clip = str(clips[0])
        if idle_clip != "":
            var idle_animation := animator.get_animation(idle_clip)
            if idle_animation != null:
                idle_animation.loop_mode = Animation.LOOP_LINEAR
            animator.play(idle_clip)
    var eye_glow := OmniLight3D.new()
    eye_glow.name = "WatcherSignal"
    eye_glow.position = Vector3(0.0, 1.62, 0.0)
    eye_glow.light_color = Color(0.48, 0.018, 0.012)
    eye_glow.light_energy = 0.22
    eye_glow.omni_range = 2.2
    eye_glow.shadow_enabled = false
    watcher.add_child(eye_glow)
    print("HORROR STAGING: distant street watcher loaded at ", watcher.position, " idle=", animator != null)

func _enemy_variant_for_clues() -> String:
    if clues_found >= 4:
        return "brute"
    if clues_found >= 2:
        return "runner"
    return "walker"

func _set_enemy_variant(variant_name: String) -> void:
    if not is_instance_valid(enemy) or not enemy_models.has(variant_name):
        return
    for key in enemy_models:
        var model := enemy_models[key] as Node3D
        if is_instance_valid(model):
            model.visible = key == variant_name
    enemy_variant = variant_name
    enemy_animator = enemy_animators.get(variant_name) as AnimationPlayer
    enemy_current_clip = ""
    _play_enemy_animation("Idle")
    print("CREATURE VARIANT SELECTED: ", variant_name)

func _normalize_animation_name(value: String) -> String:
    return value.to_lower().replace("_","").replace(" ","").replace("-","").replace("(","").replace(")","")

func _play_enemy_animation(action_name: String, one_shot: bool = false) -> void:
    if not is_instance_valid(enemy_animator):
        return
    var wanted := _normalize_animation_name(action_name)
    var selected := ""
    for clip in enemy_animator.get_animation_list():
        if _normalize_animation_name(str(clip)) == wanted:
            selected = str(clip)
            break
    if selected == "":
        return
    if selected == enemy_current_clip and enemy_animator.is_playing():
        return
    var animation := enemy_animator.get_animation(selected)
    if animation == null:
        return
    if one_shot:
        animation.loop_mode = Animation.LOOP_NONE
    enemy_animator.speed_scale = 1.0
    enemy_animator.play(selected, 0.12)
    enemy_current_clip = selected

func _darken_model(node: Node) -> void:
    for child in node.get_children():
        if child is MeshInstance3D:
            var mesh_instance := child as MeshInstance3D
            # Imported GLB scenes can contain empty MeshInstance3D placeholders.
            # Do not assign a material override until a real mesh is present.
            if mesh_instance.mesh != null:
                var dark := _material(Color(0.018,0.022,0.028))
                mesh_instance.material_override = dark
        _darken_model(child)

func _build_clues() -> void:
    # Keep the first clue outside the police station collision shell so it is reachable.
    var positions := [Vector3(-5,0,-29),Vector3(12,0,-14),Vector3(-26,0,8),Vector3(40,0,26),Vector3(51.5,0,34)]
    for i in range(CLUE_TOTAL):
        var root := Node3D.new()
        root.name = "Evidence_" + str(i + 1)
        root.position = positions[i] + Vector3(0, 0.035, 0)
        add_child(root)
        # Evidence should be discovered through inspection, not an oversized glowing marker.
        var glow := OmniLight3D.new()
        glow.position.y = 0.22
        glow.light_color = Color(0.58, 0.16, 0.08)
        glow.light_energy = 0.12
        glow.omni_range = 1.15
        glow.shadow_enabled = false
        root.add_child(glow)
        _build_evidence_prop(root, i)
        clue_nodes.append(root)
        clue_data.append(CLUES[i].duplicate(true))
    _spawn_pickup(Vector3(5,0,-8),"بطارية")
    _spawn_pickup(Vector3(-30,0,14),"ذخيرة")

func _evidence_mesh(parent: Node3D, node_name: String, mesh: Mesh, pos: Vector3, material: Material, rotation_value := Vector3.ZERO) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    instance.mesh = mesh
    instance.position = pos
    instance.rotation = rotation_value
    instance.material_override = material
    parent.add_child(instance)
    return instance

func _build_evidence_prop(root: Node3D, evidence_index: int) -> void:
    var paper := _material(Color(0.48, 0.43, 0.34), 0.94)
    var faded_paper := _material(Color(0.30, 0.31, 0.29), 0.98)
    var dark_metal := _material(Color(0.055, 0.064, 0.068), 0.38, 0.72)
    var worn_metal := _material(Color(0.27, 0.24, 0.18), 0.58, 0.78)
    var blood := _material(Color(0.19, 0.018, 0.012), 0.82)
    var glass := _material(Color(0.12, 0.19, 0.20, 0.78), 0.16, 0.25)
    var black_plastic := _material(Color(0.025, 0.031, 0.034), 0.72)
    match evidence_index:
        0:
            # Worn police badge with a recessed centre and small attachment pin.
            var badge := CylinderMesh.new()
            badge.top_radius = 0.17
            badge.bottom_radius = 0.17
            badge.height = 0.035
            badge.radial_segments = 12
            _evidence_mesh(root, "PoliceBadge", badge, Vector3(0,0.07,0), worn_metal)
            var inset := CylinderMesh.new()
            inset.top_radius = 0.105
            inset.bottom_radius = 0.105
            inset.height = 0.039
            inset.radial_segments = 12
            _evidence_mesh(root, "BadgeInset", inset, Vector3(0,0.091,0), dark_metal)
            var pin := BoxMesh.new()
            pin.size = Vector3(0.035,0.025,0.16)
            _evidence_mesh(root, "BadgePin", pin, Vector3(0,0.12,0.22), worn_metal)
        1:
            # Portable field recorder: casing, display, speaker grille and control keys.
            var casing := BoxMesh.new()
            casing.size = Vector3(0.28,0.075,0.19)
            _evidence_mesh(root, "RecorderCasing", casing, Vector3(0,0.045,0), black_plastic, Vector3(0,0.12,0))
            var display := BoxMesh.new()
            display.size = Vector3(0.105,0.008,0.055)
            _evidence_mesh(root, "RecorderDisplay", display, Vector3(-0.055,0.086,-0.025), glass)
            for button_index in range(3):
                var key := CylinderMesh.new()
                key.top_radius = 0.014
                key.bottom_radius = 0.014
                key.height = 0.012
                key.radial_segments = 8
                _evidence_mesh(root, "RecorderKey_%d" % button_index, key, Vector3(0.045 + button_index * 0.045,0.09,0.045), worn_metal)
        2:
            # Patient file with paper sheets, a dark clip and a small dried blood mark.
            var folder := BoxMesh.new()
            folder.size = Vector3(0.31,0.025,0.23)
            _evidence_mesh(root, "PatientFolder", folder, Vector3(0,0.035,0), paper, Vector3(0,0.08,0))
            var sheet := BoxMesh.new()
            sheet.size = Vector3(0.25,0.009,0.18)
            _evidence_mesh(root, "PatientSheet", sheet, Vector3(0.012,0.053,-0.005), faded_paper, Vector3(0,0.08,0))
            var clip := BoxMesh.new()
            clip.size = Vector3(0.07,0.018,0.025)
            _evidence_mesh(root, "FolderClip", clip, Vector3(0,0.067,-0.09), dark_metal)
            var stain := SphereMesh.new()
            stain.radius = 0.025
            stain.height = 0.008
            _evidence_mesh(root, "DriedBloodMark", stain, Vector3(0.075,0.061,0.035), blood)
        3:
            # Damaged archival photograph in a thin, tarnished metal frame.
            var photo := BoxMesh.new()
            photo.size = Vector3(0.27,0.018,0.19)
            _evidence_mesh(root, "SubjectPhotograph", photo, Vector3(0,0.035,0), faded_paper, Vector3(0,-0.1,0))
            var frame := BoxMesh.new()
            frame.size = Vector3(0.295,0.012,0.215)
            _evidence_mesh(root, "PhotographFrame", frame, Vector3(0,0.024,0), worn_metal, Vector3(0,-0.1,0))
        4:
            # Heavy facility key on a split ring with a rectangular stamped tag.
            var shaft := BoxMesh.new()
            shaft.size = Vector3(0.22,0.022,0.035)
            _evidence_mesh(root, "FacilityKeyShaft", shaft, Vector3(0.04,0.035,0), worn_metal, Vector3(0,0,0.08))
            var bow := TorusMesh.new()
            bow.inner_radius = 0.045
            bow.outer_radius = 0.058
            _evidence_mesh(root, "FacilityKeyBow", bow, Vector3(-0.105,0.045,0), dark_metal, Vector3(PI * 0.5,0,0))
            var tag := BoxMesh.new()
            tag.size = Vector3(0.11,0.018,0.07)
            _evidence_mesh(root, "HeliosKeyTag", tag, Vector3(0.14,0.035,0.055), paper)
        _:
            var fallback := BoxMesh.new()
            fallback.size = Vector3(0.16,0.035,0.12)
            _evidence_mesh(root, "EvidenceObject", fallback, Vector3(0,0.035,0), paper)
func _spawn_pickup(pos: Vector3, label: String) -> void:
    var root := Node3D.new()
    root.name = "Pickup_" + label
    root.position=pos
    root.set_meta("pickup_label",label)
    add_child(root)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size=Vector3(0.35,0.35,0.35)
    mesh.mesh=box
    mesh.position.y=0.25
    mesh.material_override=_material(Color(0.65,0.48,0.16),0.4)
    root.add_child(mesh)
    pickup_nodes.append(root)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    layer.layer=5
    add_child(layer)
    objective_label=Label.new()
    objective_label.position=Vector2(24,18)
    objective_label.add_theme_font_size_override("font_size",22)
    objective_label.text="المهمة: اعثر على مدخل مركز الشرطة"
    layer.add_child(objective_label)
    stats_label=Label.new()
    stats_label.position=Vector2(24,52)
    stats_label.add_theme_font_size_override("font_size",18)
    layer.add_child(stats_label)
    message_label=Label.new()
    message_label.anchor_left=0.18
    message_label.anchor_right=0.82
    message_label.anchor_top=0.69
    message_label.anchor_bottom=0.82
    message_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    message_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    message_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    message_label.add_theme_font_size_override("font_size",21)
    message_label.add_theme_color_override("font_color",Color(0.92,0.88,0.78))
    layer.add_child(message_label)
    interact_button=_make_button(layer,"فحص / التقاط",Vector2(1050,555),Vector2(190,72),"interact")
    interact_button.visible=false
    _make_button(layer,"ركض",Vector2(1080,465),Vector2(140,64),"run")
    _make_button(layer,"مصباح",Vector2(900,555),Vector2(130,64),"flashlight")
    _make_button(layer,"إطلاق",Vector2(900,465),Vector2(130,64),"shoot")
    _make_button(layer,"↑",Vector2(135,500),Vector2(76,64),"forward")
    _make_button(layer,"↓",Vector2(135,632),Vector2(76,64),"back")
    _make_button(layer,"←",Vector2(55,566),Vector2(76,64),"left")
    _make_button(layer,"→",Vector2(215,566),Vector2(76,64),"right")
    _make_button(layer,"تسلل",Vector2(300,566),Vector2(132,54),"crouch")
    _make_button(layer,"دفتر الأدلة",Vector2(24,104),Vector2(180,54),"journal")
    _update_stats()

func _build_journal_overlay() -> void:
    var layer := CanvasLayer.new()
    layer.layer=12
    layer.process_mode=Node.PROCESS_MODE_ALWAYS
    add_child(layer)
    journal_overlay=ColorRect.new()
    journal_overlay.color=Color(0.004,0.007,0.012,0.94)
    journal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    journal_overlay.visible=false
    journal_overlay.mouse_filter=Control.MOUSE_FILTER_STOP
    layer.add_child(journal_overlay)
    var panel := PanelContainer.new()
    panel.anchor_left=0.08
    panel.anchor_top=0.08
    panel.anchor_right=0.92
    panel.anchor_bottom=0.92
    journal_overlay.add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation",12)
    panel.add_child(column)
    var heading := Label.new()
    heading.text="دفتر الأدلة — غرايفن"
    heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size",28)
    column.add_child(heading)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    column.add_child(scroll)
    journal_content=VBoxContainer.new()
    journal_content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    journal_content.add_theme_constant_override("separation",16)
    scroll.add_child(journal_content)
    var close := Button.new()
    close.text="إغلاق الدفتر"
    close.custom_minimum_size=Vector2(0,54)
    close.pressed.connect(_close_journal)
    column.add_child(close)

func _layout_touch_controls() -> void:
    if touch_buttons.is_empty():
        return
    var viewport_size := get_viewport().get_visible_rect().size
    var w := viewport_size.x
    var h := viewport_size.y
    # Scale the touch layout for compact phones and landscape orientation.
    var control_scale := clampf(minf(w / 600.0, h / 760.0), 0.72, 1.0)
    var button_size := Vector2(62,58) * control_scale
    var side_size := Vector2(112,50) * control_scale
    var bottom_gap := 12.0 * control_scale
    _place_touch_button("forward",Vector2(16,h-3.0*button_size.y-2.0*bottom_gap),button_size)
    _place_touch_button("back",Vector2(16,h-button_size.y-bottom_gap),button_size)
    _place_touch_button("left",Vector2(16+button_size.x+8*control_scale,h-2.0*button_size.y-1.5*bottom_gap),button_size)
    _place_touch_button("right",Vector2(16+2.0*(button_size.x+8*control_scale),h-2.0*button_size.y-1.5*bottom_gap),button_size)
    _place_touch_button("crouch",Vector2(16,h-4.0*button_size.y-3.0*bottom_gap),side_size)
    _place_touch_button("run",Vector2(w-side_size.x-16,h-3.0*side_size.y-2.0*bottom_gap),side_size)
    _place_touch_button("shoot",Vector2(w-side_size.x-16,h-2.0*side_size.y-bottom_gap),side_size)
    _place_touch_button("flashlight",Vector2(w-side_size.x-16,h-side_size.y-bottom_gap),side_size)
    var interact_size := Vector2(184,52) * control_scale
    _place_touch_button("interact",Vector2(w-interact_size.x-16,h-4.0*side_size.y-3.0*bottom_gap-interact_size.y),interact_size)

func _place_touch_button(action: String, pos: Vector2, dimensions: Vector2) -> void:
    if touch_buttons.has(action) and is_instance_valid(touch_buttons[action]):
        var button: Button=touch_buttons[action]
        button.position=pos
        button.size=dimensions

func _make_button(parent: Node, caption: String, pos: Vector2, dimensions: Vector2, action: String) -> Button:
    var button := Button.new()
    button.text=caption
    button.position=pos
    button.size=dimensions
    button.add_theme_font_size_override("font_size",19)
    button.modulate=Color(0.88,0.91,0.94,0.9)
    parent.add_child(button)
    touch_buttons[action]=button
    if action in ["forward","back","left","right","run"]:
        button.button_down.connect(func(): touch_actions[action]=true)
        button.button_up.connect(func(): touch_actions[action]=false)
        button.tree_exiting.connect(func(): touch_actions[action]=false)
    else:
        button.pressed.connect(func(): _button_action(action))
    return button

func _button_action(action: String) -> void:
    match action:
        "interact": _interact()
        "flashlight":
            if flashlight_on:
                flashlight_on = false
            elif flashlight_charge <= 0.0 and batteries > 0:
                batteries -= 1
                flashlight_charge = 100.0
                flashlight_charge_save_mark = 100.0
                flashlight_on = true
                _set_message("تم تركيب بطارية احتياطية. عادت طاقة المصباح إلى 100%.")
            elif flashlight_charge > 0.0:
                flashlight_on = true
            else:
                _set_message("نفدت طاقة المصباح ولا توجد بطارية احتياطية.")
            flashlight.visible = flashlight_on
            _update_stats()
            _save_game()
        "shoot": _shoot()
        "crouch":
            touch_actions["crouch"] = not bool(touch_actions["crouch"])
            if touch_buttons.has("crouch") and is_instance_valid(touch_buttons["crouch"]):
                touch_buttons["crouch"].text = "تسلل: ON" if touch_actions["crouch"] else "تسلل"
        "journal": _show_journal()
        "run":
            touch_actions["run"] = not bool(touch_actions["run"])

func _build_menus() -> void:
    var layer := CanvasLayer.new()
    layer.layer=20
    layer.process_mode=Node.PROCESS_MODE_ALWAYS
    add_child(layer)
    title_overlay=_make_overlay(layer)
    _menu_panel(title_overlay,"BLACK FOG","غرايفن، 2009. بلدة اختفت من الخرائط. رسالة من أختك الميتة تقودك إلى مستشفى سانت ماري. ابحث عن الأدلة، حافظ على ذخيرتك، ولا تثق بكل صوت تسمعه في الضباب.","ابدأ اللعبة",Callable(self,"_start_game"))
    var title_panel := title_overlay.get_child(0) as PanelContainer
    if title_panel != null:
        title_panel.offset_top = -225
        title_panel.offset_bottom = 225
        var title_column := title_panel.get_child(0) as VBoxContainer
        if title_column != null:
            var credits_button := Button.new()
            credits_button.text = "اعتمادات الأصول والتراخيص"
            credits_button.custom_minimum_size = Vector2(230,52)
            credits_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
            title_column.add_child(credits_button)
            var credits_overlay := _make_overlay(layer)
            credits_overlay.visible = false
            var credits_panel := PanelContainer.new()
            credits_panel.anchor_left = 0.5
            credits_panel.anchor_top = 0.5
            credits_panel.anchor_right = 0.5
            credits_panel.anchor_bottom = 0.5
            credits_panel.offset_left = -360
            credits_panel.offset_top = -310
            credits_panel.offset_right = 360
            credits_panel.offset_bottom = 310
            credits_overlay.add_child(credits_panel)
            var credits_column := VBoxContainer.new()
            credits_column.add_theme_constant_override("separation", 14)
            credits_panel.add_child(credits_column)
            var credits_heading := Label.new()
            credits_heading.text = "اعتمادات الأصول والتراخيص"
            credits_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            credits_heading.add_theme_font_size_override("font_size", 25)
            credits_column.add_child(credits_heading)
            var credits_scroll := ScrollContainer.new()
            credits_scroll.custom_minimum_size = Vector2(650, 485)
            credits_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
            credits_column.add_child(credits_scroll)
            var credits_text := Label.new()
            credits_text.text = FileAccess.get_file_as_string("res://ASSET_CREDITS.txt")
            credits_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            credits_text.custom_minimum_size = Vector2(620, 0)
            credits_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            credits_scroll.add_child(credits_text)
            var credits_back := Button.new()
            credits_back.text = "العودة"
            credits_back.custom_minimum_size = Vector2(180, 48)
            credits_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
            credits_back.pressed.connect(func():
                credits_overlay.visible = false
                title_overlay.visible = true
            )
            credits_column.add_child(credits_back)
            credits_button.pressed.connect(func():
                title_overlay.visible = false
                credits_overlay.visible = true
            )
    pause_overlay=_make_overlay(layer)
    pause_overlay.visible=false
    _menu_panel(pause_overlay,"توقف مؤقت","يمكنك متابعة التحقيق أو إعادة الفصل من البداية.","متابعة",Callable(self,"_resume_game"))
    ending_overlay=_make_overlay(layer)
    ending_overlay.visible=false
    _menu_panel(ending_overlay,"نهاية الفصل الأول","فصلت الذاكرة عن النواة... لكن جهاز التسجيل عاد للعمل. المرحلة الثانية بدأت.","إعادة الفصل",Callable(self,"_restart"))
    game_over_overlay=_make_overlay(layer)
    game_over_overlay.visible=false
    _menu_panel(game_over_overlay,"انتهت المحاولة","ابتلع الضباب آخر أثر لآدم كول.","إعادة المحاولة",Callable(self,"_restart"))

func _make_overlay(parent: Node) -> ColorRect:
    var overlay := ColorRect.new()
    overlay.color=Color(0.006,0.009,0.014,0.94)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter=Control.MOUSE_FILTER_STOP
    parent.add_child(overlay)
    return overlay

func _menu_panel(overlay: ColorRect, heading: String, body_text: String, button_text: String, callback: Callable) -> void:
    var panel := PanelContainer.new()
    panel.anchor_left=0.5
    panel.anchor_top=0.5
    panel.anchor_right=0.5
    panel.anchor_bottom=0.5
    panel.offset_left=-290
    panel.offset_top=-190
    panel.offset_right=290
    panel.offset_bottom=190
    overlay.add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation",18)
    panel.add_child(column)
    var title := Label.new()
    title.text=heading
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size",36)
    title.add_theme_color_override("font_color",Color(0.82,0.86,0.92))
    column.add_child(title)
    var body := Label.new()
    body.text=body_text
    body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    body.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    body.add_theme_font_size_override("font_size",20)
    column.add_child(body)
    var button := Button.new()
    button.text=button_text
    button.custom_minimum_size=Vector2(230,60)
    button.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
    button.pressed.connect(callback)
    column.add_child(button)

func _start_game() -> void:
    title_overlay.visible=false
    get_tree().paused=false
    chapter_started=true
    _set_message("أنت على مشارف غرايفن. اعثر على مركز الشرطة واجمع خمسة أدلة.")
    if not OS.has_feature("mobile"):
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    _save_game()

func _resume_game() -> void:
    pause_overlay.visible=false
    get_tree().paused=false

func _restart() -> void:
    get_tree().paused=false
    var save_absolute_path := ProjectSettings.globalize_path(SAVE_PATH)
    if FileAccess.file_exists(SAVE_PATH):
        DirAccess.remove_absolute(save_absolute_path)
    get_tree().reload_current_scene()


func _save_game() -> void:
    if not is_instance_valid(player) or not chapter_started:
        return
    var config := ConfigFile.new()
    config.set_value("game", "version", 1)
    config.set_value("game", "chapter_started", chapter_started)
    config.set_value("game", "player_position", player.global_position)
    config.set_value("game", "player_health", player_health)
    config.set_value("game", "ammo", ammo)
    config.set_value("game", "batteries", batteries)
    config.set_value("game", "clues_found", clues_found)
    config.set_value("game", "evidence_log", evidence_log)
    config.set_value("game", "collected_clue_ids", collected_clue_ids)
    config.set_value("game", "collected_pickups", collected_pickups)
    config.set_value("game", "flashlight_on", flashlight_on)
    config.set_value("game", "flashlight_charge", flashlight_charge)
    config.set_value("game", "enemy_active", enemy_active)
    config.set_value("game", "enemy_health", enemy_health)
    config.set_value("game", "enemy_alert_timer", enemy_alert_timer)
    config.set_value("game", "enemy_investigate_timer", enemy_investigate_timer)
    config.set_value("game", "enemy_search_clock", enemy_search_clock)
    config.set_value("game", "enemy_search_phase", enemy_search_phase)
    config.set_value("game", "enemy_attack_clock", enemy_attack_clock)
    config.set_value("game", "yaw", yaw)
    config.set_value("game", "pitch", pitch)
    if is_instance_valid(enemy):
        config.set_value("game", "enemy_position", enemy.global_position)
        config.set_value("game", "enemy_target_position", enemy_target_position)
    if is_instance_valid(campaign_manager) and campaign_manager.has_method("get_save_data"):
        config.set_value("campaign", "state", campaign_manager.call("get_save_data"))
    var error := config.save(SAVE_PATH)
    if error != OK:
        push_warning("BLACK FOG save failed: %s" % error)


func _load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var config := ConfigFile.new()
    var error := config.load(SAVE_PATH)
    if error != OK:
        push_warning("BLACK FOG save could not be loaded: %s" % error)
        return
    if int(config.get_value("game", "version", 0)) != 1:
        push_warning("BLACK FOG save version is not supported.")
        return
    chapter_started = bool(config.get_value("game", "chapter_started", false))
    player_health = clampf(float(config.get_value("game", "player_health", 100.0)), 1.0, 100.0)
    ammo = maxi(0, int(config.get_value("game", "ammo", 12)))
    batteries = maxi(0, int(config.get_value("game", "batteries", 2)))
    clues_found = clampi(int(config.get_value("game", "clues_found", 0)), 0, CLUE_TOTAL)
    _set_enemy_variant(_enemy_variant_for_clues())
    flashlight_charge = clampf(float(config.get_value("game", "flashlight_charge", 100.0)), 0.0, 100.0)
    flashlight_charge_save_mark = floorf(flashlight_charge / 10.0) * 10.0
    flashlight_on = bool(config.get_value("game", "flashlight_on", true)) and flashlight_charge > 0.0
    flashlight.visible = flashlight_on
    enemy_active = bool(config.get_value("game", "enemy_active", false))
    enemy_health = maxi(1, int(config.get_value("game", "enemy_health", 4)))
    enemy_alert_timer = maxf(0.0, float(config.get_value("game", "enemy_alert_timer", 0.0)))
    enemy_investigate_timer = maxf(0.0, float(config.get_value("game", "enemy_investigate_timer", 0.0)))
    enemy_search_clock = maxf(0.0, float(config.get_value("game", "enemy_search_clock", 0.0)))
    enemy_search_phase = float(config.get_value("game", "enemy_search_phase", 0.0))
    enemy_attack_clock = maxf(0.0, float(config.get_value("game", "enemy_attack_clock", 0.0)))
    yaw = float(config.get_value("game", "yaw", yaw))
    pitch = clampf(float(config.get_value("game", "pitch", pitch)), -0.8, 0.25)
    camera_pivot.rotation = Vector3(pitch, yaw, 0.0)
    enemy_target_position = config.get_value("game", "enemy_target_position", Vector3.ZERO)
    var saved_position: Variant = config.get_value("game", "player_position", player.global_position)
    if saved_position is Vector3:
        player.global_position = saved_position
    var saved_enemy_position: Variant = config.get_value("game", "enemy_position", enemy.global_position)
    if saved_enemy_position is Vector3:
        enemy.global_position = saved_enemy_position
    enemy.visible = enemy_active
    collected_clue_ids.clear()
    for clue_id in config.get_value("game", "collected_clue_ids", []):
        collected_clue_ids.append(str(clue_id))
    for i in range(clue_nodes.size() - 1, -1, -1):
        if collected_clue_ids.has(str(clue_nodes[i].name)):
            clue_nodes[i].queue_free()
            clue_nodes.remove_at(i)
            clue_data.remove_at(i)
    collected_pickups.clear()
    for pickup_id in config.get_value("game", "collected_pickups", []):
        collected_pickups.append(str(pickup_id))
    for i in range(pickup_nodes.size() - 1, -1, -1):
        if collected_pickups.has(str(pickup_nodes[i].name)):
            pickup_nodes[i].queue_free()
            pickup_nodes.remove_at(i)
    evidence_log.clear()
    for entry in config.get_value("game", "evidence_log", []):
        evidence_log.append(str(entry))
    if is_instance_valid(campaign_manager) and campaign_manager.has_method("restore_save_data"):
        campaign_manager.call("restore_save_data", config.get_value("campaign", "state", {}))
    if clues_found >= CLUE_TOTAL:
        objective_label.text = "المهمة: ادخل مستشفى سانت ماري"
    _update_stats()
    print("SAVE AUDIT: checkpoint restored; clues=", clues_found, " evidence=", evidence_log.size(), " room=", campaign_manager.get("current_room") if is_instance_valid(campaign_manager) else "")


func _set_message(text_value: String) -> void:
    if message_label:
        message_label.text=text_value
    message_timer=7.0

func _update_stats() -> void:
    if stats_label:
        stats_label.text="الصحة %d%%   |   الذخيرة %d   |   البطاريات %d   |   المصباح %d%%   |   الأدلة %d/%d" % [int(player_health),ammo,batteries,int(flashlight_charge),clues_found,CLUE_TOTAL]

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
        if chapter_started and not is_game_over:
            var should_pause := not get_tree().paused
            get_tree().paused=should_pause
            pause_overlay.visible=should_pause
    elif event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        yaw-=event.relative.x*0.0024
        pitch=clampf(pitch-event.relative.y*0.0018,-0.72,0.20)
    elif event is InputEventScreenTouch:
        var viewport_size := get_viewport().get_visible_rect().size
        if event.pressed and move_touch_id == -1 and event.position.x < viewport_size.x * 0.43:
            move_touch_id = event.index
            move_touch_origin = event.position
            touch_move = Vector2.ZERO
        elif not event.pressed and event.index == move_touch_id:
            move_touch_id = -1
            touch_move = Vector2.ZERO
    elif event is InputEventScreenDrag:
        var viewport_size := get_viewport().get_visible_rect().size
        if event.index == move_touch_id:
            var drag: Vector2 = (event.position - move_touch_origin) / 72.0
            touch_move = Vector2(clampf(drag.x,-1.0,1.0),clampf(drag.y,-1.0,1.0))
        elif event.position.x > viewport_size.x * 0.48:
            yaw-=event.relative.x*0.0028
            pitch=clampf(pitch-event.relative.y*0.0022,-0.72,0.20)
    elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not OS.has_feature("mobile"):
        if chapter_started and not get_tree().paused:
            _interact()

func _physics_process(delta: float) -> void:
    if not chapter_started or is_game_over:
        return
    camera_pivot.rotation.y=yaw
    camera_pivot.rotation.x=pitch
    var input_vector := Vector2.ZERO
    input_vector.x=Input.get_action_strength("move_right")-Input.get_action_strength("move_left")
    input_vector.y=Input.get_action_strength("move_back")-Input.get_action_strength("move_forward")
    if touch_actions["left"]: input_vector.x-=1.0
    if touch_actions["right"]: input_vector.x+=1.0
    if touch_actions["forward"]: input_vector.y-=1.0
    if touch_actions["back"]: input_vector.y+=1.0
    input_vector += touch_move
    input_vector=input_vector.limit_length(1.0)
    var direction := (Vector3(input_vector.x,0,input_vector.y)).rotated(Vector3.UP,yaw).normalized()
    var running: bool = (bool(touch_actions["run"]) or Input.is_key_pressed(KEY_SHIFT)) and not bool(touch_actions["crouch"]) and not Input.is_key_pressed(KEY_CTRL)
    var crouching: bool = bool(touch_actions["crouch"]) or Input.is_key_pressed(KEY_CTRL)
    player_is_crouched = crouching
    var speed := 1.55 if crouching else (RUN_SPEED if running else WALK_SPEED)
    if is_instance_valid(player_collision_shape):
        var capsule_shape := player_collision_shape.shape as CapsuleShape3D
        if is_instance_valid(capsule_shape):
            capsule_shape.height = 1.16 if crouching else 1.8
            player_collision_shape.position.y = 0.58 if crouching else 0.9
    if is_instance_valid(camera_pivot):
        camera_pivot.position.y = move_toward(camera_pivot.position.y, 1.02 if crouching else 1.45, 4.8 * delta)
    player.velocity.x=move_toward(player.velocity.x,direction.x*speed,18.0*delta)
    player.velocity.z=move_toward(player.velocity.z,direction.z*speed,18.0*delta)
    if player.is_on_floor():
        if player.velocity.y < 0.0:
            player.velocity.y = 0.0
    else:
        player.velocity.y-=18.0*delta
    player.move_and_slide()
    if is_instance_valid(hero_model) and direction.length_squared() > 0.01:
        hero_model.rotation.y = atan2(direction.x, direction.z)
    hero_action_timer = maxf(0.0, hero_action_timer - delta)
    if hero_action_timer <= 0.0 and is_instance_valid(hero_animation_tree) and not hero_animation_tree.active:
        hero_animator.stop()
        hero_animation_tree.active = true
    var actual_horizontal_speed := Vector2(player.velocity.x, player.velocity.z).length()
    var actually_moving := actual_horizontal_speed > 0.12
    _update_hero_animation(actually_moving, running and actually_moving)
    # Movement creates a distance-based sound stimulus: crouching is nearly silent,
    # walking is local, and sprinting can draw the creature from across the street.
    # Interior chapters are intentionally placed beyond the exterior map bounds.
    # Clamp only while Adam is outside; otherwise Level Seven and Room 014 get cut off.
    var inside_campaign_room := campaign_manager != null and str(campaign_manager.get("current_room")) != ""
    if not inside_campaign_room:
        player.global_position.x=clampf(player.global_position.x,-MAP_LIMIT,MAP_LIMIT)
        player.global_position.z=clampf(player.global_position.z,-MAP_LIMIT,MAP_LIMIT)
    if flashlight_on:
        flashlight_charge = maxf(0.0, flashlight_charge - delta * 0.20)
        if flashlight_charge <= 0.0:
            flashlight_on = false
            flashlight.visible = false
            _set_message("نفدت طاقة المصباح. اضغط زر المصباح لتركيب بطارية احتياطية.")
            _save_game()
        elif floorf(flashlight_charge / 10.0) < floorf(flashlight_charge_save_mark / 10.0):
            flashlight_charge_save_mark = floorf(flashlight_charge / 10.0) * 10.0
            _save_game()
    _update_nearby()
    if enemy_hearing_cooldown > 0.0:
        enemy_hearing_cooldown = maxf(0.0, enemy_hearing_cooldown - delta)
    _update_enemy(delta)
    if message_timer>0.0:
        message_timer-=delta
    _update_stats()

func _update_nearby() -> void:
    nearby_clue=null
    nearby_pickup=null
    var nearest := 3.2
    for item in clue_nodes:
        if not is_instance_valid(item): continue
        var d := player.global_position.distance_to(item.global_position)
        if d<nearest:
            nearest=d
            nearby_clue=item
            nearby_pickup=null
    for pickup in pickup_nodes:
        if not is_instance_valid(pickup): continue
        var d := player.global_position.distance_to(pickup.global_position)
        if d<nearest:
            nearest=d
            nearby_pickup=pickup
            nearby_clue=null
    # Campaign progression owns hospital entry through its dedicated interaction system.
    # Do not expose the legacy button here: its _interact() path is intentionally disabled
    # whenever campaign_manager exists, which otherwise leaves a visible dead control.
    interact_button.visible = nearby_clue != null or nearby_pickup != null or (campaign_manager == null and clues_found == CLUE_TOTAL and player.global_position.distance_to(Vector3(38,0,35)) < 9.0)
    if nearby_clue: interact_button.text="افحص الدليل"
    elif nearby_pickup: interact_button.text="التقط"
    else: interact_button.text="ادخل المستشفى"

func _interact() -> void:
    if nearby_pickup and is_instance_valid(nearby_pickup):
        _play_hero_action("pickup")
        var label: String=nearby_pickup.get_meta("pickup_label","مورد")
        var pickup_id := str(nearby_pickup.name)
        if not collected_pickups.has(pickup_id):
            collected_pickups.append(pickup_id)
        if label=="بطارية":
            batteries+=1
            _set_message("التقطت بطارية احتياطية. استخدم زر المصباح لتركيبها عندما تنفد طاقته.")
        else:
            ammo+=8
            _set_message("عثرت على ذخيرة للمسدس.")
        pickup_nodes.erase(nearby_pickup)
        nearby_pickup.queue_free()
        nearby_pickup=null
        _update_stats()
        _save_game()
        return
    if nearby_clue and is_instance_valid(nearby_clue):
        _play_hero_action("Interact")
        var idx := clue_nodes.find(nearby_clue)
        if idx<0: return
        var data: Dictionary=clue_data[idx]
        var clue_id := str(nearby_clue.name)
        if not collected_clue_ids.has(clue_id):
            collected_clue_ids.append(clue_id)
        evidence_log.append(str(data["name"])+": "+str(data["text"]))
        _set_message(str(data["text"]))
        clue_nodes[idx].queue_free()
        clue_nodes.remove_at(idx)
        clue_data.remove_at(idx)
        clues_found+=1
        _set_enemy_variant(_enemy_variant_for_clues())
        if clues_found==1:
            enemy_active=true
            enemy.visible=true
            enemy_target_position=player.global_position
            enemy_alert_timer=8.0
            enemy_investigate_timer=12.0
            enemy_search_clock=0.0
            _play_enemy_animation("Run")
            _set_message("صوت خطوات ثقيلة يقترب من بين السيارات. شيء ما سمعك. "+str(data["text"]))
        elif clues_found==3:
            _set_message("تم فتح مسار المستشفى. المخلوق بدأ يطاردك.")
        elif clues_found==CLUE_TOTAL:
            objective_label.text="المهمة: ادخل مستشفى سانت ماري"
            _set_message("لديك كل الأدلة. اتجه إلى المستشفى عند الطرف الشرقي.")
        _update_stats()
        _save_game()
        return

func _shoot() -> void:
    if ammo<=0:
        _set_message("لا توجد ذخيرة. ابحث عن صندوق ذخيرة.")
        return
    ammo-=1
    _play_hero_action("pistolfire")
    var hit_enemy := false
    if enemy_active and is_instance_valid(enemy):
        # Fire along the camera reticle, not directly toward the creature. Cover
        # blocks shots and the player must actually aim at the target.
        var ray := PhysicsRayQueryParameters3D.new()
        ray.from = camera.global_position
        ray.to = camera.global_position + (-camera.global_transform.basis.z * 28.0)
        ray.exclude = [player.get_rid()]
        ray.collide_with_areas = false
        var hit := get_world_3d().direct_space_state.intersect_ray(ray)
        hit_enemy = not hit.is_empty() and hit.get("collider") == enemy and player.global_position.distance_to(enemy.global_position) < 22.0
    if hit_enemy:
        enemy_health-=1
        enemy_stun=1.15
        enemy_attack_windup=0.0
        _play_enemy_animation("Hit", true)
        enemy_alert_timer=maxf(enemy_alert_timer,2.0)
        _set_message("أصبت المخلوق. الطلقة أوقفته مؤقتاً!")
        if enemy_health<=0:
            enemy_active=false
            _play_enemy_animation("Death", true)
            enemy.collision_layer = 0
            enemy.collision_mask = 0
            get_tree().create_timer(1.8).timeout.connect(Callable(enemy, "queue_free"))
            _set_message("سقط المخلوق، لكن الصوت القادم من المستشفى أقرب الآن.")
    else:
        _set_message("لم تخترق الطلقة العائق أو أخطأت الهدف. صوت الرصاصة جذب المخلوق!")
        if enemy_active:
            enemy_target_position=player.global_position
            enemy_alert_timer=9.0
    _update_stats()
    # Persist ammunition and creature state immediately after each shot.
    _save_game()

func _update_enemy(delta: float) -> void:
    if not enemy_active or not is_instance_valid(enemy):
        return
    if enemy_stun>0.0:
        enemy_stun-=delta
        enemy.velocity=Vector3.ZERO
        enemy_attack_windup=0.0
        if _normalize_animation_name(enemy_current_clip) != "hit":
            _play_enemy_animation("Hit", true)
        return
    var offset := player.global_position-enemy.global_position
    offset.y=0
    var distance := offset.length()
    var can_see_player := false
    if distance < 22.0:
        var sight_ray := PhysicsRayQueryParameters3D.new()
        sight_ray.from=enemy.global_position+Vector3(0,1.35,0)
        sight_ray.to=player.global_position+Vector3(0,0.68 if player_is_crouched else 1.1,0)
        sight_ray.exclude=[enemy.get_rid()]
        sight_ray.collide_with_areas=false
        var sight_hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(sight_ray)
        var to_player := (player.global_position-enemy.global_position).normalized()
        var enemy_forward := -enemy.global_transform.basis.z
        var fov_dot := enemy_forward.dot(to_player)
        var visibility_threshold := 0.08 if flashlight_on else 0.28
        var sight_range := (15.0 if flashlight_on else 11.0) if player_is_crouched else (29.0 if flashlight_on else 21.0)
        if player_is_crouched:
            visibility_threshold = maxf(visibility_threshold, 0.42)
        can_see_player = distance <= sight_range and fov_dot >= visibility_threshold and (sight_hit.is_empty() or sight_hit.get("collider")==player)
    if can_see_player:
        enemy_target_position=player.global_position
        enemy_alert_timer=3.8
        enemy_investigate_timer=9.0
        enemy_search_clock=0.0
    else:
        # Noise perception: a sprint is audible at long range, walking nearby,
        # while crouching suppresses movement noise. Gunshots override this timer.
        var moving_speed := Vector2(player.velocity.x,player.velocity.z).length()
        var crouching := bool(touch_actions["crouch"]) or Input.is_key_pressed(KEY_CTRL)
        var noise_radius := 0.0
        if moving_speed > 0.2 and not crouching:
            noise_radius = 25.0 if moving_speed > WALK_SPEED + 0.25 else 9.0
        if noise_radius > 0.0 and distance <= noise_radius and enemy_hearing_cooldown <= 0.0:
            enemy_target_position=player.global_position
            enemy_alert_timer=5.8 if noise_radius > 15.0 else 2.6
            enemy_investigate_timer=10.0 if noise_radius > 15.0 else 6.0
            enemy_hearing_cooldown=1.1
        elif enemy_alert_timer>0.0:
            enemy_alert_timer=maxf(0.0,enemy_alert_timer-delta)
    var target_offset := enemy_target_position-enemy.global_position
    target_offset.y=0.0
    if enemy_investigate_timer>0.0 and target_offset.length()>1.4:
        enemy_investigate_timer=maxf(0.0,enemy_investigate_timer-delta)
        enemy_search_clock=0.0
        var direction := EnemyNavigation.steer(get_world_3d(), enemy, enemy_target_position, player)
        var chase_speed := 4.1 if enemy_alert_timer>0.0 and distance<8.0 else (3.25 if enemy_alert_timer>0.0 else 2.2)
        enemy.velocity.x=direction.x*chase_speed
        enemy.velocity.z=direction.z*chase_speed
        if direction.length_squared() > 0.01:
            enemy.look_at(enemy.global_position + direction, Vector3.UP)
        enemy.velocity.y-=18.0*delta
        enemy.move_and_slide()
        _play_enemy_animation("Run" if chase_speed >= 3.0 else "Walk")
    elif enemy_investigate_timer>0.0:
        enemy_investigate_timer=0.0
        enemy_search_clock=3.2
        enemy_search_phase=0.0
        enemy.velocity.x=0.0
        enemy.velocity.z=0.0
    elif enemy_search_clock>0.0:
        enemy_search_clock=maxf(0.0,enemy_search_clock-delta)
        enemy_search_phase+=delta*2.7
        enemy.rotation.y+=sin(enemy_search_phase)*delta*1.8
        enemy.velocity.x=move_toward(enemy.velocity.x,0.0,7.0*delta)
        enemy.velocity.z=move_toward(enemy.velocity.z,0.0,7.0*delta)
        _play_enemy_animation("Walk")
    else:
        enemy.velocity.x=move_toward(enemy.velocity.x,0.0,6.0*delta)
        enemy.velocity.z=move_toward(enemy.velocity.z,0.0,6.0*delta)
        _play_enemy_animation("Idle")
    enemy_attack_clock=maxf(0.0,enemy_attack_clock-delta)
    if distance<1.7 and enemy_attack_clock<=0.0:
        if enemy_attack_windup<=0.0:
            enemy_attack_windup=0.48
            _play_enemy_animation("Attack", true)
            _set_message("المخلوق يستعد للهجوم! تراجع بسرعة.")
        else:
            _play_enemy_animation("Attack", true)
            enemy_attack_windup=maxf(0.0,enemy_attack_windup-delta)
            if enemy_attack_windup<=0.0:
                _play_enemy_animation("Bite", true)
                player_health-=18.0
                enemy_attack_clock=1.45
                enemy_attack_windup=0.0
                _set_message("أصابك المخلوق! ابتعد واستخدم السلاح.")
                if player_health<=0.0:
                    _game_over()
                # Persist damage and attack cooldown so reloading cannot restore lost health.
                _save_game()
    else:
        enemy_attack_windup=0.0
        if distance < 1.7:
            _play_enemy_animation("Idle")

func _show_journal() -> void:
    for child in journal_content.get_children():
        child.queue_free()
    if evidence_log.is_empty():
        var empty_label := Label.new()
        empty_label.text="لا توجد أدلة مسجلة بعد. افحص العلامات الحمراء المضيئة في أنحاء غرايفن."
        empty_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        empty_label.add_theme_font_size_override("font_size",20)
        journal_content.add_child(empty_label)
    else:
        for i in range(evidence_log.size()):
            var entry := Label.new()
            entry.text="%02d — %s" % [i+1,evidence_log[i]]
            entry.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
            entry.size_flags_horizontal=Control.SIZE_EXPAND_FILL
            entry.add_theme_font_size_override("font_size",20)
            journal_content.add_child(entry)
            if i<evidence_log.size()-1:
                journal_content.add_child(HSeparator.new())
    journal_overlay.visible=true
    get_tree().paused=true

func _close_journal() -> void:
    journal_overlay.visible=false
    if chapter_started and not is_game_over:
        get_tree().paused=false

func _game_over() -> void:
    _play_hero_action("Death_A")
    is_game_over=true
    game_over_overlay.visible=true
    get_tree().paused=true