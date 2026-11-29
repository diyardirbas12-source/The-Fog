extends RefCounted
class_name EnemyNavigation

# Lightweight steering for the existing creature controller.
# Uses short physics probes instead of requiring a baked NavigationMesh,
# so it remains compatible with procedurally generated rooms and mobile builds.

static func steer(world: World3D, actor: CharacterBody3D, target: Vector3, target_body: CollisionObject3D = null) -> Vector3:
    var desired := target - actor.global_position
    desired.y = 0.0
    if desired.length_squared() < 0.01:
        return Vector3.ZERO
    desired = desired.normalized()

    var candidates: Array[Vector3] = [
        desired,
        desired.rotated(Vector3.UP, deg_to_rad(38.0)),
        desired.rotated(Vector3.UP, deg_to_rad(-38.0)),
        desired.rotated(Vector3.UP, deg_to_rad(72.0)),
        desired.rotated(Vector3.UP, deg_to_rad(-72.0))
    ]
    var best_direction := desired
    var best_score := -INF
    var origin := actor.global_position + Vector3(0.0, 0.9, 0.0)
    var excluded: Array[RID] = [actor.get_rid()]
    if is_instance_valid(target_body):
        excluded.append(target_body.get_rid())

    for candidate in candidates:
        var endpoint := origin + candidate * 2.8
        var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
        query.exclude = excluded
        query.collide_with_areas = false
        var hit := world.direct_space_state.intersect_ray(query)
        var clearance := 1.0 if hit.is_empty() else 0.0
        var alignment := candidate.dot(desired)
        var score := alignment * 2.0 + clearance * 1.25
        if score > best_score:
            best_score = score
            best_direction = candidate

    return best_direction.normalized()
