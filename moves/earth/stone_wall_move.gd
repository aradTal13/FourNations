extends Move
## Earth / Defense: Stone Wall. Raises a solid wall in front of the player, fixed in
## the world. It lasts active_time or until it takes `hp` damage; the cooldown starts
## when it is gone. While it stands, hits on the player whose line of attack crosses
## the wall are blocked; step out from behind it and you are exposed.

var _wall: StoneWall


func _perform() -> void:
	_wall = StoneWall.new()
	_wall.size = Vector2(data.thickness, data.width)
	_wall.max_hp = data.hp
	_wall.team = caster.team
	_wall.shove_knockback = data.placement_knockback
	_wall.art = Visuals.move(caster.element, slot)
	_wall.position = caster.position + caster.facing * float(data.distance)
	_wall.rotation = caster.facing.angle()
	_wall.broken.connect(cancel)  # ends the move early -> cooldown starts
	caster.get_parent().add_child(_wall)
	caster.hurtbox.block_check = _blocks


func _on_finish() -> void:
	if is_instance_valid(_wall):
		_wall.crumble()
	caster.hurtbox.block_check = Callable()


## Hurtbox block check: true if the attack had to pass through the wall to reach us.
func _blocks(info: DamageInfo) -> bool:
	if not is_instance_valid(_wall) or not _wall.is_standing():
		return false
	var seg := _wall.segment()
	return Geometry2D.segment_intersects_segment(info.origin, caster.global_position,
			seg[0], seg[1]) != null
