class_name VfxSprite
extends AnimatedSprite2D
## Plays one effect from data/visuals.gd. One-shot effects free themselves at the end;
## looping ones stay until their owner frees them.
## Directional art points right; facing left mirrors it instead of turning it upside
## down, so the top light stays on top.

var entry: Dictionary
## false = a one-shot stops on its last frame instead of freeing itself.
var free_at_end: bool = true


## Adds an effect to parent at a local position, aimed along `angle` (radians).
static func spawn(parent: Node, p_entry: Dictionary, pos: Vector2 = Vector2.ZERO,
		angle: float = 0.0, p_free_at_end: bool = true) -> VfxSprite:
	if p_entry.is_empty() or parent == null:
		return null
	var fx := VfxSprite.new()
	fx.entry = p_entry
	fx.free_at_end = p_free_at_end
	fx.position = pos
	fx.aim(angle)
	parent.add_child(fx)
	return fx


func _init() -> void:
	centered = true


func _ready() -> void:
	sprite_frames = SheetFrames.single(entry)
	offset = SheetFrames.offset_for(entry)
	if not entry.get("loop", false) and free_at_end:
		animation_finished.connect(queue_free)
	play(&"default")


## Points the art along `angle`. Upright art ignores it (but still stays upright when
## its parent is rotated).
func aim(angle: float) -> void:
	if entry.get("upright", false):
		rotation = 0.0
		return
	rotation = angle
	flip_v = cos(angle) < -0.01


## Stretches the animation so its first `frame_count` frames take `seconds`.
func fit_frames_to(frame_count: int, seconds: float) -> void:
	if seconds <= 0.0:
		return
	var fps := float(entry.get("fps", 10.0))
	speed_scale = (frame_count / seconds) / fps


func _process(_delta: float) -> void:
	if entry.get("upright", false):
		global_rotation = 0.0
