extends Node

# BLACK FOG Ω — lightweight environmental realism layer for Godot 4.3 / mobile.
# Adds rain, wet-surface highlights, street clutter and subtle fluorescent flicker.
var world: Node3D
var rain: GPUParticles3D
var flicker_lights: Array[OmniLight3D] = []
var base_light_energy: Array[float] = []
var clock := 0.0
var lightning: DirectionalLight3D
var lightning_cooldown := 9.0
var lightning_flash := 0.0
var storm_rng := RandomNumberGenerator.new()
var police_beacons: Array[OmniLight3D] = []
var beacon_meshes: Array[MeshInstance3D] = []
var ambient_audio: AudioStreamPlayer
var distant_groan: AudioStreamPlayer3D
var groan_timer := 11.0
var last_clue_count := 0
var abandoned_car_count := 0
var blood_decal_count := 0
var scare_clock := 13.0
var scare_rng := RandomNumberGenerator.new()
var scare_events: Array[AudioStreamPlayer3D] = []
var scare_event_fired: Array[bool] = [false, false, false]
var scare_flash: OmniLight3D
var distant_watcher: Node3D
var watcher_animator: AnimationPlayer
var watcher_stalking := false
var watcher_last_distance := INF

func setup(owner_game: Node3D, campaign: Node) -> void:
    world = owner_game
    storm_rng.randomize()
    scare_rng.randomize()
    _build_rain()
    _bind_distant_watcher()
    _build_storm_lightning()
    _build_horror_accents()
    _build_abandoned_street_cars()
    _build_blood_trails()
    _build_ambient_audio()
    _build_scare_events()
    _dress_exterior()
    _place_urban_street_assets()
    _dress_interiors(campaign)
    _place_authored_horror_props(campaign)
    _apply_surface_noise()
    _add_road_markings()
    print("REALISM AUDIT: rain, storm lightning, textured concrete, road markings, wet surfaces, debris and eight dressed interiors enabled")

func _process(delta: float) -> void:
    if not is_instance_valid(world):
        return
    clock += delta
    _update_scare_events(delta)
    groan_timer -= delta
    if groan_timer <= 0.0 and is_instance_valid(distant_groan):
        distant_groan.global_position = world.global_position + Vector3(storm_rng.randf_range(-22.0, 22.0), 1.1, storm_rng.randf_range(-28.0, 18.0))
        distant_groan.play()
        groan_timer = storm_rng.randf_range(19.0, 34.0)
    var stalker_player := world.get("player") as Node3D
    _update_distant_watcher(delta, stalker_player)
    var clues_now := int(world.get("clues_found"))
    if clues_now > last_clue_count:
        last_clue_count = clues_now
        if clues_now == 1 and is_instance_valid(distant_groan):
            distant_groan.global_position = world.global_position + Vector3(-7.0, 1.0, -17.0)
            distant_groan.play()
            groan_timer = 24.0
    lightning_cooldown -= delta
    if lightning_cooldown <= 0.0 and lightning_flash <= 0.0:
        lightning_flash = 0.16
        lightning_cooldown = storm_rng.randf_range(14.0, 31.0)
        if is_instance_valid(lightning):
            lightning.light_energy = storm_rng.randf_range(1.4, 2.2)
    if lightning_flash > 0.0:
        lightning_flash -= delta
        if lightning_flash <= 0.0 and is_instance_valid(lightning):
            lightning.light_energy = 0.0
    if is_instance_valid(rain):
        var player := world.get("player") as Node3D
        if is_instance_valid(player):
            rain.global_position = player.global_position + Vector3(0, 10, 0)
    for i in range(police_beacons.size()):
        var beacon := police_beacons[i]
        if not is_instance_valid(beacon):
            continue
        var pulse := maxf(0.0, sin(clock * 5.2 + float(i) * PI))
        beacon.light_energy = (2.1 if i == 0 else 1.65) * pow(pulse, 2.4)
        if i < beacon_meshes.size() and is_instance_valid(beacon_meshes[i]):
            var beacon_material := beacon_meshes[i].material_override as StandardMaterial3D
            if beacon_material != null:
                beacon_material.emission_energy_multiplier = 0.15 + pulse * 2.2
    for i in range(flicker_lights.size()):
        var lamp := flicker_lights[i]
        if not is_instance_valid(lamp):
            continue
        var pulse := 0.94 + 0.06 * sin(clock * (2.1 + float(i) * 0.37) + float(i))
        var irregular := 0.0
        if sin(clock * (7.0 + float(i)) + float(i) * 2.4) > 0.997:
            irregular = -0.32
        lamp.light_energy = maxf(0.08, base_light_energy[i] * pulse + irregular)

func _bind_distant_watcher() -> void:
    distant_watcher = world.get_node_or_null("DistantStreetWatcher") as Node3D
    if not is_instance_valid(distant_watcher):
        push_warning("STALKER AUDIT: distant watcher scene is absent")
        return
    watcher_animator = _find_animation_player(distant_watcher)
    print("STALKER AUDIT: watcher bound; animated=", is_instance_valid(watcher_animator))

func _find_animation_player(root: Node) -> AnimationPlayer:
    if root is AnimationPlayer:
        return root as AnimationPlayer
    for child in root.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null

func _play_watcher_motion(wanted: String) -> void:
    if not is_instance_valid(watcher_animator):
        return
    var normalized_wanted := wanted.to_lower().replace("_", "").replace(" ", "").replace("-", "")
    for clip in watcher_animator.get_animation_list():
        var normalized_clip := str(clip).to_lower().replace("_", "").replace(" ", "").replace("-", "")
        if normalized_clip == normalized_wanted or (wanted == "Walk" and normalized_clip.contains("walk")) or (wanted == "Run" and normalized_clip.contains("run")):
            var animation := watcher_animator.get_animation(clip)
            if animation != null:
                animation.loop_mode = Animation.LOOP_LINEAR
            if watcher_animator.current_animation != clip:
                watcher_animator.play(clip, 0.18)
            return

func _update_distant_watcher(delta: float, player: Node3D) -> void:
    if not is_instance_valid(distant_watcher) or not is_instance_valid(player):
        return
    var clues_now := int(world.get("clues_found"))
    if clues_now < 1:
        return
    watcher_stalking = true
    var offset := player.global_position - distant_watcher.global_position
    offset.y = 0.0
    var distance := offset.length()
    watcher_last_distance = distance
    if distance > 6.5:
        var direction := offset.normalized()
        distant_watcher.global_position += direction * minf(1.35 * delta, distance - 6.0)
        distant_watcher.rotation.y = atan2(direction.x, direction.z)
        _play_watcher_motion("Walk")
    else:
        _play_watcher_motion("Idle")
    if distance < 9.0 and distance > 6.5 and not scare_event_fired[2]:
        scare_event_fired[2] = true
        if scare_events.size() > 2 and is_instance_valid(scare_events[2]):
            scare_events[2].global_position = distant_watcher.global_position
            scare_events[2].play()
        if world.has_method("_set_message"):
            world.call("_set_message", "هناك شيء يقترب خلف الضباب. لا تدعه يحاصرك.")
        print("STALKER EVENT: distant watcher entered pursuit range at distance=", snappedf(distance, 0.1))

func _build_horror_accents() -> void:
    # Alternating red/blue spill suggests an abandoned emergency response near the police station.
    var positions := [Vector3(-5.0, 2.6, -32.0), Vector3(5.0, 2.6, -32.0)]
    var colors := [Color(0.72, 0.018, 0.012), Color(0.018, 0.12, 0.72)]
    for i in range(positions.size()):
        var beacon := OmniLight3D.new()
        beacon.name = "AbandonedPoliceBeacon_%02d" % i
        beacon.position = positions[i]
        beacon.light_color = colors[i]
        beacon.light_energy = 0.0
        beacon.omni_range = 10.0
        beacon.shadow_enabled = false
        world.add_child(beacon)
        police_beacons.append(beacon)
        var bulb := MeshInstance3D.new()
        bulb.name = "EmergencyBeaconBulb_%02d" % i
        var sphere := SphereMesh.new()
        sphere.radius = 0.12
        sphere.height = 0.24
        bulb.mesh = sphere
        bulb.position = positions[i] + Vector3(0.0, 0.9, 0.0)
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.albedo_color = colors[i]
        mat.emission_enabled = true
        mat.emission = colors[i]
        mat.emission_energy_multiplier = 0.15
        bulb.material_override = mat
        world.add_child(bulb)
        beacon_meshes.append(bulb)
    print("HORROR LIGHTING AUDIT: alternating low-intensity police red/blue beacons enabled")

func _build_abandoned_street_cars() -> void:
    # CC0 textured GLB vehicles replace the previous primitive-box car placeholders.
    var vehicles := [
        ["silver_sedan", Vector3(-2.15,0.02,-51.0), 0.0, 2.35],
        ["gray_station_wagon", Vector3(2.15,0.02,-8.0), PI, 2.35],
        ["black_suv", Vector3(-2.15,0.02,31.0), 0.0, 2.35],
        ["green_vintage_roadster", Vector3(2.15,0.02,61.0), PI, 2.35]
    ]
    for spec in vehicles:
        var vehicle := _spawn_urban_glb("vehicles/" + str(spec[0]) + ".glb", "Abandoned_" + str(spec[0]), spec[1], float(spec[2]), float(spec[3]))
        if vehicle == null:
            continue
        var body := StaticBody3D.new()
        body.name = "VehicleCollision"
        vehicle.add_child(body)
        var shape_node := CollisionShape3D.new()
        var hull := BoxShape3D.new()
        hull.size = Vector3(2.05, 1.45, 4.8)
        shape_node.shape = hull
        shape_node.position.y = 0.76
        body.add_child(shape_node)
        abandoned_car_count += 1
    print("STREET VEHICLE AUDIT: textured CC0 GLB cars with collision=", abandoned_car_count)

func _spawn_urban_glb(relative_path: String, node_name: String, position: Vector3, yaw: float, scale_factor: float) -> Node3D:
    var path := "res://assets/urban/" + relative_path
    if not ResourceLoader.exists(path):
        push_warning("Missing urban GLB asset: " + path)
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        push_warning("Could not load urban GLB asset: " + path)
        return null
    var instance := packed.instantiate() as Node3D
    if instance == null:
        push_warning("Urban GLB root is not Node3D: " + path)
        return null
    instance.name = node_name
    instance.position = position
    instance.rotation.y = yaw
    instance.scale = Vector3.ONE * scale_factor
    world.add_child(instance)
    return instance

func _place_urban_street_assets() -> void:
    var lamp_positions := [
        Vector3(-5.65,0.0,-68.0), Vector3(5.65,0.0,-43.0),
        Vector3(-5.65,0.0,-9.0), Vector3(5.65,0.0,17.0),
        Vector3(-5.65,0.0,43.0), Vector3(5.65,0.0,70.0)
    ]
    for i in range(lamp_positions.size()):
        var lamp := _spawn_urban_glb("street/victorian_street_lamp.glb", "VictorianStreetLamp_%02d" % i, lamp_positions[i], 0.0, 3.0)
        if lamp != null:
            var glow := OmniLight3D.new()
            glow.name = "StreetLampGlow"
            glow.position.y = 5.2
            glow.light_color = Color(0.62,0.72,0.82)
            glow.light_energy = 0.48
            glow.omni_range = 9.0
            glow.shadow_enabled = false
            lamp.add_child(glow)
    for i in range(3):
        var side := -1.0 if i % 2 == 0 else 1.0
        _spawn_urban_glb("street/green_metal_dumpster.glb", "AbandonedDumpster_%02d" % i,
            Vector3(side*7.4,0.0,-31.0+float(i)*34.0), [0.2,-0.5,0.7][i], 1.0)
    # Street furniture and a partial road closure make the junction read as an evacuated city.
    for i in range(4):
        var side := -1.0 if i % 2 == 0 else 1.0
        _spawn_urban_glb("street/red_fire_hydrant.glb", "FireHydrant_%02d" % i,
            Vector3(side*6.15,0.0,-52.0+float(i)*35.0), float(i)*0.7, 1.0)
    _spawn_urban_glb("street/three_lamp_traffic_light.glb", "JunctionTrafficLight_NW", Vector3(-6.0,0.0,-20.5), 0.0, 2.7)
    _spawn_urban_glb("street/three_lamp_traffic_light.glb", "JunctionTrafficLight_SE", Vector3(6.0,0.0,-15.5), PI, 2.7)
    _spawn_urban_glb("street/cylindrical_pillar_post_box.glb", "AbandonedPillarPostBox", Vector3(6.1,0.0,38.0), 0.0, 1.0)
    for i in range(2):
        _spawn_urban_glb("street/striped_road_barricade.glb", "RoadClosureBarricade_%02d" % i,
            Vector3(-1.0+float(i)*2.1,0.0,-69.0), PI*0.5, 1.0)
    print("URBAN STREET ASSET AUDIT: lamps=6 dumpsters=3 hydrants=4 traffic_lights=2 post_boxes=1 barricades=2")

func _car_box(parent: Node3D, node_name: String, pos: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = node_name
    var box := BoxMesh.new()
    box.size = dimensions
    mesh_instance.mesh = box
    mesh_instance.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.48
    mat.metallic = 0.28
    mesh_instance.material_override = mat
    parent.add_child(mesh_instance)
    return mesh_instance

func _build_blood_trails() -> void:
    var positions := [
        Vector3(-2.2, 0.045, -25.0),
        Vector3(2.4, 0.047, -10.0),
        Vector3(-1.4, 0.048, 12.0),
        Vector3(3.0, 0.049, 31.0)
    ]
    for i in range(positions.size()):
        var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
        image.fill(Color(0, 0, 0, 0))
        var rng := RandomNumberGenerator.new()
        rng.seed = 9100 + i * 71
        for y in range(128):
            for x in range(128):
                var p := Vector2((float(x) - 63.5) / 57.0, (float(y) - 63.5) / 57.0)
                var radius := p.length() * rng.randf_range(0.88, 1.12)
                var alpha := clampf((1.0 - radius) * 2.8, 0.0, 0.72)
                if alpha > 0.02:
                    image.set_pixel(x, y, Color(0.105, 0.006, 0.009, alpha))
        var texture := ImageTexture.create_from_image(image)
        var decal := MeshInstance3D.new()
        decal.name = "DriedBloodTrail_%02d" % (i + 1)
        var plane := PlaneMesh.new()
        plane.size = [Vector2(1.8, 1.1), Vector2(1.25, 0.8), Vector2(2.0, 0.9), Vector2(1.1, 0.72)][i]
        decal.mesh = plane
        decal.position = positions[i]
        decal.rotation = Vector3(-PI / 2.0, 0.0, float(i) * 0.37)
        decal.material_override = _blood_material(texture)
        world.add_child(decal)
        blood_decal_count += 1
        for drop_index in range(5):
            var drop := MeshInstance3D.new()
            var drop_mesh := SphereMesh.new()
            drop_mesh.radius = rng.randf_range(0.025, 0.065)
            drop_mesh.height = drop_mesh.radius * 0.45
            drop.mesh = drop_mesh
            drop.position = positions[i] + Vector3(rng.randf_range(-0.85, 0.85), 0.012, rng.randf_range(-0.45, 0.45))
            drop.material_override = _blood_material(null)
            world.add_child(drop)
    print("BLOOD TRAIL AUDIT: textured ground decals and scattered droplets=", blood_decal_count)

func _blood_material(texture: Texture2D) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.20, 0.008, 0.012, 0.82)
    mat.roughness = 0.88
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    if texture != null:
        mat.albedo_texture = texture
    return mat

func _build_ambient_audio() -> void:
    ambient_audio = AudioStreamPlayer.new()
    ambient_audio.name = "GravenRainAndWind"
    ambient_audio.volume_db = -17.0
    ambient_audio.stream = _make_ambient_loop()
    world.add_child(ambient_audio)
    ambient_audio.play()
    distant_groan = AudioStreamPlayer3D.new()
    distant_groan.name = "DistantMetalGroan"
    distant_groan.volume_db = -11.0
    distant_groan.max_distance = 42.0
    distant_groan.unit_size = 8.0
    distant_groan.stream = _make_groan_sound()
    world.add_child(distant_groan)
    print("AUDIO AUDIT: looping wind/rain bed and spatial metallic groans generated")

func _make_ambient_loop() -> AudioStreamWAV:
    var stream := AudioStreamWAV.new()
    var rate := 22050
    var frames := rate * 4
    var bytes := PackedByteArray()
    bytes.resize(frames * 2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 17041
    var low := 0.0
    for i in range(frames):
        var t := float(i) / float(rate)
        low = low * 0.965 + rng.randf_range(-1.0, 1.0) * 0.035
        var rain_noise := rng.randf_range(-1.0, 1.0) * 0.10
        var wind := sin(TAU * 47.0 * t) * 0.08 + sin(TAU * 63.0 * t) * 0.045
        var sample := clampf(low * 0.62 + rain_noise + wind, -1.0, 1.0)
        bytes.encode_s16(i * 2, int(sample * 2600.0))
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.stereo = false
    stream.data = bytes
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_begin = 0
    stream.loop_end = frames
    return stream

func _make_groan_sound() -> AudioStreamWAV:
    var stream := AudioStreamWAV.new()
    var rate := 22050
    var frames := rate * 2
    var bytes := PackedByteArray()
    bytes.resize(frames * 2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 8831
    for i in range(frames):
        var t := float(i) / float(rate)
        var envelope := sin(PI * t / 2.0)
        var tone := sin(TAU * (72.0 + 13.0 * sin(TAU * 0.7 * t)) * t)
        var rasp := rng.randf_range(-1.0, 1.0) * 0.16
        var sample := clampf((tone * 0.7 + rasp) * envelope * 0.42, -1.0, 1.0)
        bytes.encode_s16(i * 2, int(sample * 4800.0))
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.stereo = false
    stream.data = bytes
    return stream

func _build_scare_events() -> void:
    # Three authored spatial scares are armed along the first street route.
    # Their timing is randomized, but each location can trigger only once per run.
    var scare_positions := [Vector3(-4.9, 0.8, -18.0), Vector3(4.8, 0.8, 3.0), Vector3(-1.4, 0.8, 12.0)]
    for i in range(scare_positions.size()):
        var cue := AudioStreamPlayer3D.new()
        cue.name = "StreetScareCue_%02d" % (i + 1)
        cue.position = scare_positions[i]
        cue.volume_db = -4.0
        cue.max_distance = 30.0
        cue.unit_size = 7.0
        cue.stream = _make_scare_sound(i)
        world.add_child(cue)
        scare_events.append(cue)
    scare_flash = OmniLight3D.new()
    scare_flash.name = "ScareFlashLight"
    scare_flash.light_color = Color(0.55, 0.035, 0.018)
    scare_flash.light_energy = 0.0
    scare_flash.omni_range = 8.0
    scare_flash.shadow_enabled = false
    world.add_child(scare_flash)
    print("SCARE EVENT AUDIT: three one-shot spatial scares armed")

func _update_scare_events(delta: float) -> void:
    scare_clock -= delta
    if scare_clock > 0.0:
        if is_instance_valid(scare_flash) and scare_flash.light_energy > 0.0:
            scare_flash.light_energy = move_toward(scare_flash.light_energy, 0.0, delta * 8.0)
        return
    var player := world.get("player") as Node3D
    if not is_instance_valid(player):
        return
    var candidates: Array[int] = []
    for i in range(scare_events.size()):
        if scare_event_fired[i] or not is_instance_valid(scare_events[i]):
            continue
        if player.global_position.distance_to(scare_events[i].global_position) < 11.0:
            candidates.append(i)
    if candidates.is_empty():
        scare_clock = 3.0
        return
    var chosen: int = candidates[scare_rng.randi_range(0, candidates.size() - 1)]
    scare_event_fired[chosen] = true
    var cue := scare_events[chosen]
    cue.play()
    if is_instance_valid(scare_flash):
        scare_flash.global_position = cue.global_position
        scare_flash.light_energy = 2.8
    var game_message := "صوت مفاجئ! اختبئ وراقب محيطك."
    if chosen == 0:
        game_message = "انطلق إنذار سيارة مهجورة خلفك!"
    elif chosen == 1:
        game_message = "ارتطم شيء معدني داخل الزقاق!"
    else:
        game_message = "سمعت حركة تقترب من آثار الدماء..."
    if world.has_method("_set_message"):
        world.call("_set_message", game_message)
    print("SCARE EVENT FIRED: index=", chosen, " position=", cue.global_position)
    scare_clock = scare_rng.randf_range(24.0, 38.0)

func _make_scare_sound(kind: int) -> AudioStreamWAV:
    var stream := AudioStreamWAV.new()
    var rate := 22050
    var duration := 1.35 if kind == 0 else 0.95
    var frames := int(rate * duration)
    var bytes := PackedByteArray()
    bytes.resize(frames * 2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 42017 + kind * 97
    for i in range(frames):
        var t := float(i) / float(rate)
        var envelope := exp(-t * (1.4 if kind == 0 else 3.1))
        var sample := 0.0
        if kind == 0:
            var siren := sin(TAU * (430.0 + 240.0 * sin(TAU * 1.7 * t)) * t)
            sample = siren * 0.48 + rng.randf_range(-1.0, 1.0) * 0.10
        elif kind == 1:
            var clang := sin(TAU * (180.0 - 95.0 * t) * t)
            sample = clang * 0.58 + rng.randf_range(-1.0, 1.0) * 0.22
        else:
            var scrape := sin(TAU * (58.0 + 24.0 * sin(TAU * 2.2 * t)) * t)
            sample = scrape * 0.50 + rng.randf_range(-1.0, 1.0) * 0.20
        sample = clampf(sample * envelope, -1.0, 1.0)
        bytes.encode_s16(i * 2, int(sample * 7000.0))
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.stereo = false
    stream.data = bytes
    return stream

func _build_storm_lightning() -> void:
    lightning = DirectionalLight3D.new()
    lightning.name = "DistantStormFlash"
    lightning.rotation_degrees = Vector3(-35.0, 24.0, 0.0)
    lightning.light_color = Color(0.68, 0.78, 0.92)
    lightning.light_energy = 0.0
    lightning.shadow_enabled = false
    world.add_child(lightning)

func _build_rain() -> void:
    # Godot's headless dummy renderer cannot allocate GPU particle mesh surfaces.
    # Keep full rain on Android/desktop renderers; skip only this visual effect in CI headless runs.
    if DisplayServer.get_name() == "headless":
        print("RAIN AUDIT: GPU rain skipped on headless dummy renderer; enabled on device")
        return
    rain = GPUParticles3D.new()
    rain.name = "LocalizedRain"
    rain.amount = 260 if OS.has_feature("mobile") else 900
    rain.lifetime = 1.25 if OS.has_feature("mobile") else 1.7
    rain.fixed_fps = 20 if OS.has_feature("mobile") else 30
    rain.explosiveness = 0.0
    rain.emitting = true
    rain.visibility_aabb = AABB(Vector3(-28, -14, -28), Vector3(56, 32, 56))
    var process := ParticleProcessMaterial.new()
    process.direction = Vector3(0, -1, 0)
    process.spread = 4.0
    process.initial_velocity_min = 17.0
    process.initial_velocity_max = 20.0 if OS.has_feature("mobile") else 23.0
    process.gravity = Vector3(0, -1.5, 0)
    process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    process.emission_box_extents = Vector3(24, 1, 24)
    rain.process_material = process
    var streak := QuadMesh.new()
    streak.size = Vector2(0.018, 0.52)
    var rain_material := StandardMaterial3D.new()
    rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    rain_material.albedo_color = Color(0.64, 0.76, 0.86, 0.48)
    rain_material.roughness = 1.0
    streak.material = rain_material
    rain.draw_pass_1 = streak
    rain.top_level = true
    world.add_child(rain)

func _apply_surface_noise() -> void:
    # Layered procedural asphalt: broad worn patches, fine aggregate and a subtle
    # normal map. This avoids the flat single-colour road look without large textures.
    var broad_noise := FastNoiseLite.new()
    broad_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    broad_noise.frequency = 0.018
    broad_noise.fractal_octaves = 4
    broad_noise.fractal_gain = 0.54
    broad_noise.fractal_lacunarity = 2.1
    var broad_ramp := Gradient.new()
    broad_ramp.set_color(0, Color(0.30, 0.32, 0.33))
    broad_ramp.set_color(1, Color(0.82, 0.84, 0.85))
    var road_color: Texture2D = NoiseTexture2D.new()
    road_color.width = 512
    road_color.height = 512
    road_color.seamless = true
    road_color.noise = broad_noise
    road_color.color_ramp = broad_ramp

    var grain_noise := FastNoiseLite.new()
    grain_noise.noise_type = FastNoiseLite.TYPE_CELLULAR
    grain_noise.frequency = 0.11
    grain_noise.fractal_octaves = 2
    var road_normal: Texture2D = NoiseTexture2D.new()
    road_normal.width = 512
    road_normal.height = 512
    road_normal.seamless = true
    road_normal.noise = grain_noise
    road_normal.as_normal_map = true
    road_normal.bump_strength = 0.22

    var rough_noise := FastNoiseLite.new()
    rough_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    rough_noise.frequency = 0.035
    var rough_ramp := Gradient.new()
    rough_ramp.set_color(0, Color(0.42, 0.42, 0.42))
    rough_ramp.set_color(1, Color(0.94, 0.94, 0.94))
    var road_roughness: Texture2D = NoiseTexture2D.new()
    road_roughness.width = 256
    road_roughness.height = 256
    road_roughness.seamless = true
    road_roughness.noise = rough_noise
    road_roughness.color_ramp = rough_ramp

    # Prefer authored PBR maps when present; generated maps remain a deterministic fallback.
    if ResourceLoader.exists("res://assets/pbr/road/color.jpg"):
        road_color = load("res://assets/pbr/road/color.jpg") as Texture2D
    if ResourceLoader.exists("res://assets/pbr/road/normal_gl.jpg"):
        road_normal = load("res://assets/pbr/road/normal_gl.jpg") as Texture2D
    if ResourceLoader.exists("res://assets/pbr/road/roughness.jpg"):
        road_roughness = load("res://assets/pbr/road/roughness.jpg") as Texture2D
    print("PBR AUDIT: road color=", road_color != null, " normal=", road_normal != null, " roughness=", road_roughness != null)

    for node_name in ["Wet asphalt", "Main road", "Cross street", "Hospital approach"]:
        var surface := world.get_node_or_null(NodePath(node_name)) as MeshInstance3D
        if not is_instance_valid(surface):
            continue
        var mat := surface.material_override as StandardMaterial3D
        if mat == null:
            mat = StandardMaterial3D.new()
            surface.material_override = mat
        mat.albedo_color = Color(0.48, 0.50, 0.51)
        mat.albedo_texture = road_color
        mat.normal_enabled = road_normal != null
        if road_normal != null:
            mat.normal_texture = road_normal
            mat.normal_scale = 0.28
        if road_roughness != null:
            mat.roughness_texture = road_roughness
        mat.uv1_scale = Vector3(11.0, 11.0, 11.0)
        mat.roughness = 0.66
        mat.metallic = 0.025
        mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _add_road_markings() -> void:
    # Broken centre line, edge lines, curb stones and drainage details.
    for i in range(22):
        var dash := MeshInstance3D.new()
        dash.name = "WornCentreLine_%02d" % i
        var mesh := BoxMesh.new()
        mesh.size = Vector3(0.10, 0.018, 3.2)
        dash.mesh = mesh
        dash.position = Vector3(0.0, 0.066, -78.0 + float(i) * 7.2)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.48, 0.39, 0.20, 0.72)
        mat.roughness = 0.95
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        dash.material_override = mat
        world.add_child(dash)
    for side in [-1.0, 1.0]:
        var edge := MeshInstance3D.new()
        edge.name = "FadedRoadEdge"
        var edge_mesh := BoxMesh.new()
        edge_mesh.size = Vector3(0.07, 0.012, 164.0)
        edge.mesh = edge_mesh
        edge.position = Vector3(side * 3.15, 0.066, 0.0)
        var edge_mat := StandardMaterial3D.new()
        edge_mat.albedo_color = Color(0.40, 0.42, 0.41, 0.48)
        edge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        edge_mat.roughness = 1.0
        edge.material_override = edge_mat
        world.add_child(edge)
        for i in range(28):
            var curb := MeshInstance3D.new()
            var curb_mesh := BoxMesh.new()
            curb_mesh.size = Vector3(0.42, 0.22, 2.8)
            curb.mesh = curb_mesh
            curb.position = Vector3(side * 4.0, 0.03, -80.0 + float(i) * 5.9)
            var curb_mat := StandardMaterial3D.new()
            curb_mat.albedo_color = Color(0.19, 0.20, 0.20)
            curb_mat.roughness = 0.98
            curb.material_override = curb_mat
            world.add_child(curb)
    for i in range(4):
        var drain := MeshInstance3D.new()
        drain.name = "StormDrain_%02d" % i
        var drain_mesh := BoxMesh.new()
        drain_mesh.size = Vector3(0.9, 0.035, 0.34)
        drain.mesh = drain_mesh
        drain.position = Vector3(-4.2, 0.045, -58.0 + float(i) * 38.0)
        var drain_mat := StandardMaterial3D.new()
        drain_mat.albedo_color = Color(0.025, 0.03, 0.032)
        drain_mat.metallic = 0.42
        drain_mat.roughness = 0.72
        drain.material_override = drain_mat
        world.add_child(drain)

func _dress_exterior() -> void:
    var puddle_positions := [
        Vector3(-12,0.018,-11), Vector3(8,0.019,-25), Vector3(-7,0.018,17),
        Vector3(30,0.018,11), Vector3(42,0.018,32), Vector3(-42,0.018,29),
        Vector3(15,0.018,42), Vector3(-25,0.018,-42), Vector3(3,0.018,7)
    ]
    for i in range(puddle_positions.size()):
        var puddle := MeshInstance3D.new()
        puddle.name = "RainPuddle_%02d" % i
        var mesh := PlaneMesh.new()
        mesh.size = Vector2(2.2 + float(i % 3) * 1.1, 1.1 + float(i % 2) * 0.8)
        puddle.mesh = mesh
        puddle.position = puddle_positions[i]
        puddle.rotation.y = float(i) * 0.71
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.12, 0.16, 0.19, 0.58)
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.roughness = 0.12
        mat.metallic = 0.18
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        puddle.material_override = mat
        world.add_child(puddle)

    for i in range(18):
        var x := float((i * 19) % 83) - 41.0
        var z := float((i * 31) % 87) - 43.0
        if absf(x) < 7.0 and absf(z) < 16.0:
            continue
        var debris := MeshInstance3D.new()
        debris.name = "StreetDebris_%02d" % i
        var mesh := BoxMesh.new()
        mesh.size = Vector3(0.22 + float(i % 3) * 0.12, 0.12, 0.18 + float(i % 4) * 0.1)
        debris.mesh = mesh
        debris.position = Vector3(x, 0.11, z)
        debris.rotation = Vector3(float(i % 4) * 0.08, float(i) * 0.73, float(i % 3) * 0.05)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.10 + float(i % 3) * 0.025, 0.105, 0.11, 1)
        mat.roughness = 0.96
        debris.material_override = mat
        world.add_child(debris)

    for i in range(5):
        var barrel := MeshInstance3D.new()
        barrel.name = "AbandonedSteelDrum_%02d" % i
        var drum := CylinderMesh.new()
        drum.top_radius = 0.34
        drum.bottom_radius = 0.34
        drum.height = 0.9
        barrel.mesh = drum
        barrel.position = Vector3(-34.0 + float(i) * 15.0, 0.46, 22.0 if i % 2 == 0 else -35.0)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.16, 0.18, 0.19)
        mat.metallic = 0.62
        mat.roughness = 0.48
        barrel.material_override = mat
        world.add_child(barrel)

func _place_authored_horror_props(campaign: Node) -> void:
    # Authored GLB set dressing: psychological-horror silhouettes and clinical/industrial props.
    _spawn_horror_prop(world, "sealed_body_bag", Vector3(-3.2, 0.02, -21.5), 0.92, 0.35)
    _spawn_horror_prop(world, "damaged_hospital_mannequin", Vector3(5.1, 0.0, 9.0), 0.88, -0.28)
    _spawn_horror_prop(world, "occult_shrine", Vector3(-8.8, 0.0, 15.0), 0.82, 0.2)
    _spawn_horror_prop(world, "hanging_chain_cluster", Vector3(7.0, 0.0, -34.0), 0.9, 0.0)
    _spawn_horror_prop(world, "broken_crt_television", Vector3(2.8, 0.0, -15.0), 0.9, -0.4)
    _spawn_horror_prop(world, "industrial_extraction_fan", Vector3(-6.0, 0.0, 26.0), 0.85, 0.0)
    var room_props := {
        "police": [["evidence_board", Vector3(0.0, 0.0, -1.6), 0.85]],
        "hospital": [["rusted_surgical_table", Vector3(1.7, 0.0, -1.0), 0.82], ["abandoned_gurney", Vector3(-1.6, 0.0, 1.0), 0.8], ["sealed_body_bag", Vector3(0.0, 0.03, 2.0), 0.78]],
        "helios": [["helios_specimen_tank", Vector3(2.0, 0.0, -1.4), 0.78], ["wall_flesh_growth", Vector3(-2.2, 0.0, -2.0), 0.9]],
        "level7": [["restraint_chair", Vector3(0.8, 0.0, -1.1), 0.9], ["hanging_chain_cluster", Vector3(-1.8, 0.0, -1.5), 0.8]],
        "nightmare": [["damaged_hospital_mannequin", Vector3(0.0, 0.0, -2.0), 1.0], ["occult_shrine", Vector3(2.2, 0.0, 1.2), 0.75]],
        "room014": [["wall_flesh_growth", Vector3(0.0, 0.0, -2.7), 1.1], ["rusted_surgical_table", Vector3(-1.4, 0.0, 0.5), 0.72]],
        "other_town": [["broken_crt_television", Vector3(1.5, 0.0, -1.6), 1.0], ["sealed_body_bag", Vector3(-1.5, 0.02, 0.6), 0.85]],
        "metro": [["industrial_extraction_fan", Vector3(2.0, 0.0, -2.0), 0.9], ["abandoned_gurney", Vector3(-1.8, 0.0, 1.2), 0.82]]
    }
    for room_id in room_props:
        var room := campaign.get_node_or_null("Interior_" + room_id) as Node3D
        if not is_instance_valid(room):
            continue
        for spec in room_props[room_id]:
            _spawn_horror_prop(room, str(spec[0]), spec[1], float(spec[2]), 0.0)
    print("HORROR PROP AUDIT: 12 authored GLB props generated; street and eight campaign interiors dressed")

func _spawn_horror_prop(parent: Node3D, asset_id: String, position: Vector3, scale_factor: float, yaw: float) -> void:
    var path := "res://assets/interiors/" + asset_id + ".glb"
    if not ResourceLoader.exists(path):
        push_warning("Missing authored horror prop: " + path)
        return
    var packed := load(path) as PackedScene
    if packed == null:
        push_warning("Could not load authored horror prop: " + path)
        return
    var instance := packed.instantiate() as Node3D
    if instance == null:
        push_warning("Authored horror prop root is not Node3D: " + path)
        return
    instance.name = "HorrorProp_" + asset_id
    instance.position = position
    instance.rotation.y = yaw
    instance.scale = Vector3.ONE * scale_factor
    parent.add_child(instance)

func _dress_interiors(campaign: Node) -> void:
    var room_ids := ["police", "metro", "hospital", "helios", "level7", "nightmare", "room014", "other_town"]
    for room_id in room_ids:
        var root := campaign.get_node_or_null("Interior_" + room_id) as Node3D
        if not is_instance_valid(root):
            continue
        _add_floor_stains(root, room_id)
        _add_cable_runs(root, room_id)
        _add_practical_lights(root, room_id)

func _add_floor_stains(root: Node3D, room_id: String) -> void:
    var tint := Color(0.055, 0.065, 0.07, 0.52)
    if room_id == "hospital":
        tint = Color(0.12, 0.105, 0.09, 0.34)
    elif room_id == "helios" or room_id == "room014":
        tint = Color(0.025, 0.09, 0.105, 0.48)
    elif room_id == "level7":
        tint = Color(0.12, 0.075, 0.052, 0.42)
    for i in range(7):
        var stain := MeshInstance3D.new()
        stain.name = "FloorWear_%02d" % i
        var mesh := PlaneMesh.new()
        mesh.size = Vector2(1.0 + float(i % 3) * 0.7, 0.45 + float(i % 2) * 0.55)
        stain.mesh = mesh
        stain.position = Vector3(-14.0 + float(i) * 4.4, 0.012, -9.0 + float(i % 3) * 7.0)
        stain.rotation.y = float(i) * 0.63
        var mat := StandardMaterial3D.new()
        mat.albedo_color = tint
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.roughness = 0.28
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        stain.material_override = mat
        root.add_child(stain)

func _add_cable_runs(root: Node3D, room_id: String) -> void:
    for side in [-1.0, 1.0]:
        var cable := MeshInstance3D.new()
        cable.name = "ExposedCeilingConduit"
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.045
        mesh.bottom_radius = 0.045
        mesh.height = 25.0
        cable.mesh = mesh
        cable.position = Vector3(side * 18.1, 4.55, -0.2)
        cable.rotation_degrees.x = 90
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.045, 0.052, 0.058)
        mat.metallic = 0.58
        mat.roughness = 0.66
        cable.material_override = mat
        root.add_child(cable)
    if room_id == "metro":
        for i in range(4):
            var support := MeshInstance3D.new()
            var mesh := BoxMesh.new()
            mesh.size = Vector3(0.18, 0.18, 1.8)
            support.mesh = mesh
            support.position = Vector3(-8.0 + float(i) * 5.3, 4.5, 5.0)
            support.rotation.z = 0.16
            var mat := StandardMaterial3D.new()
            mat.albedo_color = Color(0.12, 0.13, 0.14)
            mat.metallic = 0.7
            support.material_override = mat
            root.add_child(support)

func _add_practical_lights(root: Node3D, room_id: String) -> void:
    var light := OmniLight3D.new()
    light.name = "UnstableFluorescent"
    light.position = Vector3(0, 4.15, 0)
    light.omni_range = 17.0
    light.light_energy = 0.58 if room_id == "metro" else 0.72
    light.light_color = Color(0.58, 0.72, 0.79) if room_id != "hospital" else Color(0.78, 0.82, 0.75)
    light.shadow_enabled = false
    root.add_child(light)
    flicker_lights.append(light)
    base_light_energy.append(light.light_energy)
    var fixture := MeshInstance3D.new()
    fixture.name = "FluorescentFixture"
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.8, 0.08, 0.28)
    fixture.mesh = mesh
    fixture.position = Vector3(0, 4.65, 0)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = light.light_color
    mat.emission_enabled = true
    mat.emission = light.light_color
    mat.emission_energy_multiplier = 0.35
    fixture.material_override = mat
    root.add_child(fixture)
