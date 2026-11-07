class_name SpikeLine
extends Node2D
## A line of rock spikes that erupts outward along +x (rotate the node to aim it).
## Its hitbox grows with the eruption and hits each target once, so it pierces.
## Fixed in the world where it was cast. Frees itself after erupt_time + linger.
## Art: "spike" and "spike_crumble" in data/visuals.gd (one upright sprite per spike,
## popping up as the line reaches it). Without art the spikes are drawn as triangles.

const COLOR := Color(0.58, 0.44, 0.28)
const TIP_COLOR := Color(0.78, 0.66, 0.5)
const SPIKE_STEP: float = 18.0
const FADE_TIME: float = 0.15

var length: float = 280.0
var width: float = 30.0
var erupt_time: float = 0.3
var linger: float = 0.25
## Set by the caster before adding: a Hitbox whose first shape is a RectangleShape2D.
var hitbox: Hitbox
## Optional art table (Visuals.move(&"earth", &"ranged")).
var art: Dictionary = {}

var _spikes: Array[AnimatedSprite2D] = []
var _next_spike_x: float = SPIKE_STEP / 2.0

var _shape: RectangleShape2D
var _t: float = 0.0
var _current: float = 0.0
var _fading: bool = false


func _ready() -> void:
	_shape = (hitbox.get_child(0) as CollisionShape2D).shape as RectangleShape2D
	hitbox.lifetime = 0.0
	add_child(hitbox)
	_grow_to(1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t <= erupt_time:
		_grow_to(maxf(length * _t / erupt_time, 1.0))
	elif is_instance_valid(hitbox):
		_grow_to(length)
		hitbox.queue_free()  # damage only while erupting
	if _t >= erupt_time + linger and not _fading:
		_fading = true
		var tween := create_tween()
		if not _spikes.is_empty():
			for s in _spikes:
				s.play(&"crumble")
			tween.tween_interval(_crumble_time())
		tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
		tween.tween_callback(queue_free)


func _grow_to(new_length: float) -> void:
	_current = minf(new_length, length)
	if is_instance_valid(hitbox):
		_shape.size = Vector2(_current, width)
		hitbox.position = Vector2(_current / 2.0, 0.0)
		hitbox.queue_redraw()  # keeps the F1 hitbox view in sync
	if art.has("spike"):
		while _next_spike_x <= _current:
			_add_spike(_next_spike_x, _spikes.size())
			_next_spike_x += SPIKE_STEP
	queue_redraw()


## One spike sprite at distance x along the line, alternating sides like the drawing.
func _add_spike(x: float, i: int) -> void:
	var side := 1.0 if i % 2 == 0 else -1.0
	var s := AnimatedSprite2D.new()
	s.sprite_frames = SheetFrames.multi({&"erupt": art.spike, &"crumble": art.spike_crumble})
	s.offset = SheetFrames.offset_for(art.spike)
	s.position = Vector2(x, side * width * 0.25)
	add_child(s)
	s.global_rotation = 0.0  # spikes stand upright whatever way the line points
	s.play(&"erupt")
	_spikes.append(s)


func _crumble_time() -> float:
	return float(art.spike_crumble.frames) / float(art.spike_crumble.fps)


func _draw() -> void:
	if art.has("spike"):
		return
	var half := width / 2.0
	var x := SPIKE_STEP / 2.0
	var i := 0
	while x <= _current:
		var side := 1.0 if i % 2 == 0 else -1.0
		var base_y := side * half * 0.25
		var spike := PackedVector2Array([
			Vector2(x - 7.0, base_y + half * 0.5),
			Vector2(x + 7.0, base_y + half * 0.5),
			Vector2(x + 1.0, base_y - half * 0.7),
		])
		draw_colored_polygon(spike, COLOR)
		draw_circle(Vector2(x + 1.0, base_y - half * 0.7), 2.0, TIP_COLOR)
		x += SPIKE_STEP
		i += 1
