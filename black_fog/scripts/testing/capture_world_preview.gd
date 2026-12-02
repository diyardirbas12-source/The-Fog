extends SceneTree

# Captures the actual playable exterior scene, not the isolated character LookDev.
func _initialize() -> void:
    call_deferred("_capture_world")

func _capture_world() -> void:
    var scene_resource := load("res://Main.tscn") as PackedScene
    if scene_resource == null:
        push_error("WORLD CAPTURE FAILED: Main.tscn could not be loaded")
        quit(1)
        return
    var game := scene_resource.instantiate()
    root.add_child(game)
    await process_frame
    await process_frame

    # Start from the playable world while dismissing only the title menu.
    var title_overlay = game.get("title_overlay")
    if title_overlay is Control:
        title_overlay.visible = false
    paused = false
    await create_timer(2.5, true, false, true).timeout
    await process_frame

    var viewport := root.get_viewport()
    var active_camera := viewport.get_camera_3d()
    if active_camera == null:
        push_error("WORLD CAPTURE FAILED: no active gameplay camera")
        quit(1)
        return
    var player_node := game.get_node_or_null("Adam Cole") as Node3D
    if player_node == null:
        push_error("WORLD CAPTURE FAILED: Adam Cole player node is missing")
        quit(1)
        return
    var watcher := game.get_node_or_null("DistantStreetWatcher") as Node3D
    if watcher == null:
        push_error("WORLD CAPTURE FAILED: distant horror watcher was not staged")
        quit(1)
        return
    var red_beacon := game.find_child("AbandonedPoliceBeacon_00", true, false) as OmniLight3D
    var blue_beacon := game.find_child("AbandonedPoliceBeacon_01", true, false) as OmniLight3D
    if red_beacon == null or blue_beacon == null:
        push_error("WORLD CAPTURE FAILED: emergency horror lighting accents are missing")
        quit(1)
        return
    print("HORROR WORLD AUDIT: watcher=", watcher.name, " red_beacon=", red_beacon.name, " blue_beacon=", blue_beacon.name)
    var car_count := 0
    var blood_count := 0
    for node in game.find_children("*", "Node3D", true, false):
        # Current textured GLB vehicles use the Abandoned_<asset_id> naming scheme.
        # Keep the legacy prefix accepted for older scenes during migration.
        var node_name := str(node.name)
        if node_name.begins_with("Abandoned_") or node_name.begins_with("AbandonedWreck_"):
            car_count += 1
        if str(node.name).begins_with("DriedBloodTrail_"):
            blood_count += 1
    var rain_audio := game.find_child("GravenRainAndWind", true, false) as AudioStreamPlayer
    var groan_audio := game.find_child("DistantMetalGroan", true, false) as AudioStreamPlayer3D
    if car_count < 3 or blood_count < 4 or rain_audio == null or groan_audio == null:
        push_error("WORLD CAPTURE FAILED: horror street dressing incomplete loaded_vehicles=%d blood=%d rain=%s groans=%s" % [car_count, blood_count, rain_audio != null, groan_audio != null])
        quit(1)
        return
    var scare_count := 0
    for node in game.find_children("*", "AudioStreamPlayer3D", true, false):
        if str(node.name).begins_with("StreetScareCue_") and node.stream != null:
            scare_count += 1
    if scare_count < 3:
        push_error("WORLD CAPTURE FAILED: only %d of 3 spatial scare cues are ready" % scare_count)
        quit(1)
        return
    print("SCARE EVENT AUDIT: spatial cues=", scare_count, " all authored and loaded")
    print("HORROR STREET AUDIT: cars=", car_count, " blood_trails=", blood_count, " rain_audio=", rain_audio.playing, " spatial_groans=", groan_audio.stream != null)
    var horror_runtime := game.get_node_or_null("HorrorEnvironmentRuntime")
    if horror_runtime == null:
        push_error("STALKER TEST FAILED: HorrorEnvironmentRuntime is missing")
        quit(1)
        return
    var watcher_start := watcher.global_position
    game.set("clues_found", 1)
    for frame_index in range(90):
        await physics_frame
    var watcher_travel := watcher_start.distance_to(watcher.global_position)
    print("STALKER PURSUIT AUDIT: moved_after_first_clue=", watcher_travel > 0.8, " distance=", snappedf(watcher_travel, 0.01))
    if watcher_travel <= 0.8:
        push_error("STALKER TEST FAILED: distant watcher did not stalk Adam after first clue")
        quit(1)
        return
    var camera_distance := active_camera.global_position.distance_to(player_node.global_position)
    var camera_pivot_node := game.get("camera_pivot") as Node3D
    var spring_arm_node := active_camera.get_parent() as SpringArm3D
    if spring_arm_node == null:
        push_error("WORLD CAPTURE FAILED: SpringArm3D parent is missing")
        quit(1)
        return
    if camera_pivot_node == null:
        push_error("WORLD CAPTURE FAILED: camera pivot is missing")
        quit(1)
        return
    var camera_local := camera_pivot_node.to_local(active_camera.global_position)
    var player_forward := -camera_pivot_node.global_transform.basis.z.normalized()
    var camera_forward := -active_camera.global_transform.basis.z.normalized()
    var forward_alignment := player_forward.dot(camera_forward)
    var spring_hit_length := spring_arm_node.get_hit_length()
    print("CAMERA CLEARANCE AUDIT: distance_from_Adam=", snappedf(camera_distance, 0.01), " pivot_local_z=", snappedf(camera_local.z, 0.01), " spring_hit_length=", snappedf(spring_hit_length, 0.01), " forward_alignment=", snappedf(forward_alignment, 0.01))
    if camera_distance < 3.5 or camera_local.z < 3.0 or spring_hit_length < 4.5 or forward_alignment < 0.7:
        push_error("WORLD CAPTURE FAILED: camera is not safely behind Adam and aimed forward")
        quit(1)
        return
    await RenderingServer.frame_post_draw
    var image := viewport.get_texture().get_image()
    var output_path := OS.get_environment("BLACK_FOG_WORLD_PREVIEW_PATH")
    if output_path.is_empty():
        output_path = "user://black-fog-world-preview.png"
    var error := image.save_png(output_path)
    if error != OK:
        push_error("WORLD CAPTURE FAILED: PNG save error %s" % error)
        quit(1)
        return

    print("IN-GAME WORLD SCREENSHOT SAVED: ", output_path, " size=", image.get_width(), "x", image.get_height())

    # Capture additional genuine views from the same running playable scene.
    var output_dir := output_path.get_base_dir()
    var original_camera_transform := active_camera.global_transform
    var original_fov := active_camera.fov
    var capture_specs := [
        {"name": "city-aerial-high.png", "offset": Vector3(0.0, 72.0, 42.0), "target_offset": Vector3(0.0, 0.0, -24.0), "fov": 92.0},
        {"name": "city-aerial-oblique.png", "offset": Vector3(48.0, 36.0, 54.0), "target_offset": Vector3(-12.0, 0.0, -28.0), "fov": 88.0},
        {"name": "street-wide.png", "offset": Vector3(8.0, 5.0, 12.0), "target_offset": Vector3(0.0, 1.0, -5.0), "fov": 82.0}
    ]
    for spec in capture_specs:
        active_camera.global_position = player_node.global_position + spec["offset"]
        active_camera.look_at(player_node.global_position + spec["target_offset"], Vector3.UP)
        active_camera.fov = spec["fov"]
        await process_frame
        await RenderingServer.frame_post_draw
        var view_image := viewport.get_texture().get_image()
        var view_path := output_dir.path_join(spec["name"])
        var view_error := view_image.save_png(view_path)
        if view_error != OK:
            push_error("WORLD CAPTURE FAILED: could not save %s error=%s" % [view_path, view_error])
            quit(1)
            return
        print("IN-GAME WORLD VIEW SAVED: ", view_path, " size=", view_image.get_width(), "x", view_image.get_height())
    active_camera.global_transform = original_camera_transform
    active_camera.fov = original_fov
    await process_frame
    var enemy_node := game.get("enemy") as CharacterBody3D
    if enemy_node == null:
        push_error("HORROR PURSUIT FAILED: active creature body is missing")
        quit(1)
        return
    enemy_node.visible = true
    game.set("enemy_active", true)
    game.set("enemy_target_position", player_node.global_position)
    game.set("enemy_alert_timer", 8.0)
    game.set("enemy_investigate_timer", 12.0)
    var enemy_start := enemy_node.global_position
    for frame_index in range(12):
        await physics_frame
        game.call("_update_enemy", 0.25)
    var pursuit_distance := enemy_start.distance_to(enemy_node.global_position)
    print("HORROR PURSUIT AUDIT: moved=", pursuit_distance > 0.5, " distance=", snappedf(pursuit_distance, 0.01))
    if pursuit_distance <= 0.5:
        push_error("HORROR PURSUIT FAILED: creature did not move toward Adam")
        quit(1)
        return
    quit()
