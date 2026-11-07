extends Move
## Fire / Close: Flame Jab. Quick straight jab; every 3rd hit in a combo is a
## stronger finisher (more damage, wider, more knockback).

const COLOR := Color(1.0, 0.55, 0.15, 0.9)
const FINISHER_COLOR := Color(1.0, 0.85, 0.35, 0.95)
const FX_TIME: float = 0.12

## Which hit of the combo the last jab was (1..combo_hits). Readable by the HUD later.
var combo_step: int = 0
var _last_jab_time: float = -1000.0


func _perform() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var hits: int = data.combo_hits
	if now - _last_jab_time > float(data.combo_window) or combo_step >= hits:
		combo_step = 0
	combo_step += 1
	_last_jab_time = now

	var finisher := combo_step == hits
	var reach: float = data.reach
	var width: float = data.finisher_width if finisher else data.width
	var damage: int = roundi(float(data.damage) * (float(data.finisher_damage_mult) if finisher else 1.0))
	var knockback: float = data.finisher_knockback if finisher else data.knockback
	var dir := caster.facing

	# Hitbox: a rectangle from the player's centre out to `reach`, rotated to face.
	var shape := RectangleShape2D.new()
	shape.size = Vector2(reach, width)
	var hb := make_hitbox(shape, damage, knockback, dir)
	hb.lifetime = data.active_time
	hb.position = dir * reach / 2.0
	hb.rotation = dir.angle()
	caster.add_child(hb)

	var art := Visuals.move(caster.element, slot)
	var fx_key := "fx_finisher" if finisher else "fx"
	if art.has(fx_key):
		VfxSprite.spawn(caster, art[fx_key], Vector2.ZERO, dir.angle())
		return
	# Fallback placeholder: a tapered flame tongue.
	var half := width / 2.0
	var flame := PackedVector2Array([
		Vector2(caster.body_radius * 0.5, -half * 0.6),
		Vector2(reach * 0.65, -half),
		Vector2(reach, 0.0),
		Vector2(reach * 0.65, half),
		Vector2(caster.body_radius * 0.5, half * 0.6),
	])
	FadingShape.spawn(caster, flame, FINISHER_COLOR if finisher else COLOR, FX_TIME,
			Vector2.ZERO, dir.angle())
