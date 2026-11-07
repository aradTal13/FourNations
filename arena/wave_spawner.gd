class_name WaveSpawner
extends Node2D
## Test arena: spawns the next wave from WaveData.WAVES when debug_next_wave is pressed.
## Shows a small wave counter in the top-right corner.

const SCENES := {
	&"swordsman": preload("res://enemies/swordsman.tscn"),
	&"archer": preload("res://enemies/archer.tscn"),
}
const MARKER_COLOR := Color(1.0, 0.25, 0.2, 0.9)
const LABEL_MARGIN: int = 16

var wave_number: int = 0
var alive: int = 0
var _label: Label


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE,
			LABEL_MARGIN)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(_label)
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_next_wave"):
		spawn_next_wave()


func spawn_next_wave() -> void:
	var wave: Array = WaveData.WAVES[wave_number % WaveData.WAVES.size()]
	wave_number += 1
	alive += wave.size()
	_update_label()
	for kind: StringName in wave:
		_spawn_with_marker(kind, _pick_spawn_point())


func _spawn_with_marker(kind: StringName, pos: Vector2) -> void:
	var marker := RingFx.new()
	marker.color = MARKER_COLOR
	marker.radius = 16.0
	marker.width = 3.0
	marker.position = pos
	add_child(marker)
	marker.fade_out(WaveData.SPAWN_MARKER_TIME)
	await get_tree().create_timer(WaveData.SPAWN_MARKER_TIME, false).timeout
	var enemy: Enemy = SCENES[kind].instantiate()
	enemy.position = pos
	enemy.died.connect(_on_enemy_died)
	get_parent().add_child(enemy)


func _pick_spawn_point() -> Vector2:
	var area := TestArena.ARENA_RECT.grow(-WaveData.SPAWN_EDGE_INSET)
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	var best := area.position
	var best_dist := -1.0
	for i in 20:
		# A random point on the inset rectangle's border.
		var p := Vector2(randf_range(area.position.x, area.end.x),
				randf_range(area.position.y, area.end.y))
		match randi() % 4:
			0: p.y = area.position.y
			1: p.y = area.end.y
			2: p.x = area.position.x
			3: p.x = area.end.x
		var dist := INF if player == null else p.distance_to(player.position)
		if dist >= WaveData.MIN_PLAYER_DISTANCE:
			return p
		if dist > best_dist:
			best = p
			best_dist = dist
	return best


func _on_enemy_died() -> void:
	alive = maxi(alive - 1, 0)
	_update_label()


func _update_label() -> void:
	var key := CooldownIcon.action_label(&"debug_next_wave")
	if wave_number == 0:
		_label.text = "%s: spawn wave 1" % key
	else:
		_label.text = "Wave %d  ·  %d left  ·  %s: next wave" % [wave_number, alive, key]
