extends Move
## Earth / Ranged: Earth Spike. A line of spikes erupts from the player's feet out to
## `length` px, hitting every enemy along it once (pierces). Stops at arena walls,
## but not at the player's own Stone Wall.


func _perform() -> void:
	var dir := caster.facing
	var origin := caster.global_position + dir * caster.body_radius
	var length := _clip_to_walls(origin, dir, data.length)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(1.0, data.width)
	var hb := make_hitbox(shape, data.damage, data.knockback, dir)

	var line := SpikeLine.new()
	line.length = length
	line.width = data.width
	line.erupt_time = data.erupt_time
	line.linger = data.linger
	line.hitbox = hb
	line.art = Visuals.move(caster.element, slot)
	line.position = origin
	line.rotation = dir.angle()
	caster.get_parent().add_child(line)


## Shortens the line where it would go into a wall.
func _clip_to_walls(origin: Vector2, dir: Vector2, length: float) -> float:
	var space := caster.get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(origin, origin + dir * length,
			PhysicsLayers.WORLD)
	var exclude: Array[RID] = []
	for wall in caster.get_tree().get_nodes_in_group(StoneWall.GROUP):
		exclude.append((wall as CollisionObject2D).get_rid())
	query.exclude = exclude
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return length
	return origin.distance_to(hit.position)
