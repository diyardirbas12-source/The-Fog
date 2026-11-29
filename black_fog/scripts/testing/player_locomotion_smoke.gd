extends SceneTree

func _initialize() -> void:
    call_deferred("_run_locomotion_test")

func _run_locomotion_test() -> void:
    var packed := load("res://Main.tscn") as PackedScene
    if packed == null:
        push_error("PLAYER LOCOMOTION TEST: Main.tscn could not be loaded")
        quit(1)
        return
    var game := packed.instantiate()
    root.add_child(game)
    await process_frame
    await process_frame
    paused = false
    game.chapter_started = true
    if not is_instance_valid(game.player):
        push_error("PLAYER LOCOMOTION TEST: CharacterBody3D is missing")
        quit(1)
        return
    if not is_instance_valid(game.hero_animator):
        push_error("PLAYER LOCOMOTION TEST: rigged hero AnimationPlayer is missing")
        quit(1)
        return
    if game.hero_walk_clip == "":
        push_error("PLAYER LOCOMOTION TEST: walk clip was not selected")
        quit(1)
        return
    var start_position: Vector3 = game.player.global_position
    game.touch_actions["forward"] = true
    for frame in range(90):
        await physics_frame
    game.touch_actions["forward"] = false
    var travelled := start_position.distance_to(game.player.global_position)
    var walk_animation: Animation = game.hero_animator.get_animation(game.hero_walk_clip)
    if travelled < 1.0:
        push_error("PLAYER LOCOMOTION TEST: player did not move; travelled=%s" % travelled)
        quit(1)
        return
    if walk_animation == null or walk_animation.loop_mode != Animation.LOOP_LINEAR:
        push_error("PLAYER LOCOMOTION TEST: walk animation is not configured to loop")
        quit(1)
        return
    if game.hero_animator.current_animation != game.hero_walk_clip or not game.hero_animator.is_playing():
        push_error("PLAYER LOCOMOTION TEST: walk animation is not actively playing")
        quit(1)
        return
    print("PLAYER LOCOMOTION AUDIT: moved=true distance=", snappedf(travelled, 0.01), " walk_clip=", game.hero_walk_clip, " looping=true playing=true")
    quit()
