class_name HorrorBuildingRuntime
extends RefCounted
## Runtime helpers for modular modern-horror building GLBs in Godot 4.3.
## Call prepare_building(instance) immediately after adding an imported building root.

static func prepare_building(root: Node3D, create_collisions: bool = true) -> Dictionary:
    var result := {"mesh_count": 0, "collision_count": 0, "door_hinges": 0}
    _walk_and_prepare(root, result, create_collisions)
    return result

static func _walk_and_prepare(node: Node, result: Dictionary, create_collisions: bool) -> void:
    if node is MeshInstance3D:
        var mesh_instance := node as MeshInstance3D
        if mesh_instance.mesh != null:
            result["mesh_count"] += 1
            if create_collisions:
                var has_collision := false
                for child in mesh_instance.get_children():
                    if child is StaticBody3D:
                        has_collision = true
                        break
                if not has_collision:
                    mesh_instance.create_trimesh_collision()
                    result["collision_count"] += 1
    if node is Node3D and (str(node.name).ends_with("InteractiveHinge") or node.has_meta("interactive_door")):
        result["door_hinges"] += 1
    for child in node.get_children():
        _walk_and_prepare(child, result, create_collisions)

static func set_all_doors(root: Node, opened: bool, open_angle_degrees: float = 95.0) -> int:
    var hinges: Array[Node3D] = []
    _collect_hinges(root, hinges)
    for hinge in hinges:
        var target := deg_to_rad(open_angle_degrees) if opened else 0.0
        hinge.rotation.y = target
    return hinges.size()

static func _collect_hinges(node: Node, output: Array[Node3D]) -> void:
    if node is Node3D and (str(node.name).ends_with("InteractiveHinge") or node.has_meta("interactive_door")):
        output.append(node as Node3D)
    for child in node.get_children():
        _collect_hinges(child, output)
