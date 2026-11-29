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
    var skeleton := _find_skeleton(game.hero_model)
    if skeleton == null:
        push_error("PLAYER LOCOMOTION TEST: hero Skeleton3D is missing")
        quit(1)
        return
    var leg_bones: Array[int] = []
    var arm_bones: Array[int] = []
    var hand_bones: Array[int] = []
    for bone_index in range(skeleton.get_bone_count()):
        var bone_name := skeleton.get_bone_name(bone_index).to_lower().replace("_", "").replace("-", "")
        if bone_name.contains("leg") or bone_name.contains("thigh") or bone_name.contains("calf") or bone_name.contains("foot"):
            leg_bones.append(bone_index)
        if bone_name.contains("upperarm") or bone_name.contains("lowerarm") or bone_name.contains("forearm") or bone_name.ends_with("arm"):
            arm_bones.append(bone_index)
        if bone_name.contains("hand") or bone_name.contains("wrist"):
            hand_bones.append(bone_index)
    if leg_bones.is_empty() or arm_bones.is_empty() or hand_bones.is_empty():
        push_error("PLAYER LOCOMOTION TEST: rig must contain leg, arm and hand bones; legs=%s arms=%s hands=%s" % [leg_bones.size(), arm_bones.size(), hand_bones.size()])
        quit(1)
        return
    var initial_leg_pose: Array[Quaternion] = []
    var initial_arm_pose: Array[Quaternion] = []
    var initial_hand_pose: Array[Quaternion] = []
    for bone_index in leg_bones:
        initial_leg_pose.append(skeleton.get_bone_pose_rotation(bone_index))
    for bone_index in arm_bones:
        initial_arm_pose.append(skeleton.get_bone_pose_rotation(bone_index))
    for bone_index in hand_bones:
        initial_hand_pose.append(skeleton.get_bone_pose_rotation(bone_index))
    for frame in range(30):
        await physics_frame
    var leg_pose_changed := _any_bone_pose_changed(skeleton, leg_bones, initial_leg_pose)
    var arm_pose_changed := _any_bone_pose_changed(skeleton, arm_bones, initial_arm_pose)
    var hand_pose_changed := _any_bone_pose_changed(skeleton, hand_bones, initial_hand_pose)
    if not leg_pose_changed or not arm_pose_changed or not hand_pose_changed:
        push_error("PLAYER LOCOMOTION TEST: expected leg, arm and hand animation; legs=%s arms=%s hands=%s" % [leg_pose_changed, arm_pose_changed, hand_pose_changed])
        quit(1)
        return
    game.touch_actions["forward"] = false
    print("PLAYER LOCOMOTION AUDIT: moved=true distance=", snappedf(travelled, 0.01), " walk_clip=", game.hero_walk_clip, " looping=true playing=true leg_bones_moving=true arm_bones_moving=true hand_bones_moving=true")
    quit()

func _any_bone_pose_changed(skeleton: Skeleton3D, bone_indices: Array[int], initial_pose: Array[Quaternion]) -> bool:
    for i in range(bone_indices.size()):
        var current_rotation: Quaternion = skeleton.get_bone_pose_rotation(bone_indices[i])
        if initial_pose[i].angle_to(current_rotation) > 0.01:
            return true
    return false

func _find_skeleton(node: Node) -> Skeleton3D:
    if node is Skeleton3D:
        return node as Skeleton3D
    for child in node.get_children():
        var found := _find_skeleton(child)
        if found != null:
            return found
    return null
