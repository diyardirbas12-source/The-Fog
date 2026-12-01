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
    quit()
