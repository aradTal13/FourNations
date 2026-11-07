class_name CharacterSprite
extends AnimatedSprite2D
## 4-direction character body built from a sheet in data/visuals.gd.
## Animations are named "<anim>_<dir>" with dir = down, up or side (side faces right,
## left is mirrored). Owners call show_anim() every frame and flash() for hits.

const DIRS: Array[StringName] = [&"down", &"up", &"side"]
const SHADER := preload("res://combat/flash.gdshader")

var _anim: StringName = &""
var _dir: StringName = &"down"
var _base_offset: Vector2


## def = a character table from Visuals (size, pivot, anims); sheet = PNG path.
func setup(def: Dictionary, sheet: String) -> void:
	var anims := {}
	var index := 0
	for a: Dictionary in def.anims:
		for d in DIRS.size():
			var e := a.duplicate()
			e.sheet = sheet
			e.size = def.size
			e.row = index * DIRS.size() + d
			anims[StringName("%s_%s" % [a.name, DIRS[d]])] = e
		index += 1
	sprite_frames = SheetFrames.multi(anims)
	centered = true
	_base_offset = Vector2(def.size) / 2.0 - Vector2(def.pivot)
	offset = _base_offset
	if material == null:
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		material = mat
	_anim = &""
	show_anim(&"idle", Vector2.DOWN)


## Plays anim facing `facing`. Restarts only when the animation or direction changes,
## or when restart is true.
func show_anim(anim: StringName, facing: Vector2, restart: bool = false) -> void:
	var dir := _dir_for(facing)
	var side_left := dir == &"side" and facing.x < 0.0
	flip_h = side_left
	# Mirroring around the pivot keeps the feet in place.
	offset = Vector2(_base_offset.x * (-1.0 if side_left else 1.0), _base_offset.y)
	if anim == _anim and dir == _dir and not restart:
		return
	var same_anim := anim == _anim
	var keep_frame := frame
	var keep_progress := frame_progress
	_anim = anim
	_dir = dir
	play(StringName("%s_%s" % [anim, dir]))
	if same_anim and not restart:
		set_frame_and_progress(keep_frame, keep_progress)  # turning keeps the step


func current_anim() -> StringName:
	return _anim


## True once a one-shot animation has reached its last frame.
func is_finished() -> bool:
	return not is_playing()


func flash(color: Color, amount: float) -> void:
	var mat := material as ShaderMaterial
	mat.set_shader_parameter(&"flash_color", color)
	mat.set_shader_parameter(&"flash", clampf(amount, 0.0, 1.0))


func _dir_for(facing: Vector2) -> StringName:
	if facing == Vector2.ZERO:
		return _dir
	if absf(facing.x) >= absf(facing.y) * 0.9:
		return &"side"
	return &"down" if facing.y > 0.0 else &"up"
