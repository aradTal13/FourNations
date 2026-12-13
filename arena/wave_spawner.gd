class_name WaveSpawner
extends Node2D
## Spawns enemy waves (data/waves.gd): the hand-made ones first, then generated ones that
## keep growing. Every wave scales enemy HP and damage. Shows the wave tracker top-right.
## Waves mode calls spawn_wave() itself; Training sets `manual` so F2 spawns the next wave.

signal wave_cleared(wave: int)

const SCENES := {
	&"swordsman": preload("res://enemies/swordsman.tscn"),
	&"archer": preload("res://enemies/archer.tscn"),
}
const LABEL_MARGIN: int = 16
const LABEL_FONT_SIZE: int = 20

## Training: debug_next_wave (F2) spawns the next wave and the label shows the key.
var manual: bool = false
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
	_label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	_label.add_theme_constant_override("outline_size", 5)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	layer.add_child(_label)
	TouchInput.changed.connect(func(_on: bool) -> void: _update_label())
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if manual and event.is_action_pressed("debug_next_wave"):
		spawn_wave(wave_number + 1)


## Enemy ids for wave n (1-based).
static func composition(n: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if n <= WaveData.WAVES.size():
		out.assign(WaveData.WAVES[n - 1])
		return out
	var count := mini(WaveData.BASE_COUNT + int(WaveData.COUNT_PER_WAVE * n), WaveData.MAX_ENEMIES)
	var share := minf(WaveData.ARCHER_SHARE_START + WaveData.ARCHER_SHARE_GROWTH * (n - 1),
			WaveData.ARCHER_SHARE_MAX)
	var archers := roundi(count * share)
	for i in count:
		out.append(&"archer" if i < archers else &"swordsman")
	return out


static func hp_mult(n: int) -> float:
	return 1.0 + WaveData.HP_GROWTH * (n - 1)


static func damage_mult(n: int) -> float:
	return 1.0 + WaveData.DAMAGE_GROWTH * (n - 1)


func spawn_wave(n: int) -> void:
	wave_number = n
	var wave := composition(n)
	alive += wave.size()
	_update_label()
	for kind in wave:
		_spawn_with_marker(kind, _pick_spawn_point(), n)


func _spawn_with_marker(kind: StringName, pos: Vector2, n: int) -> void:
	var marker := VfxSprite.spawn(self, Visuals.FX.spawn_marker, pos)
	await get_tree().create_timer(WaveData.SPAWN_MARKER_TIME, false).timeout
	if is_instance_valid(marker):
		marker.queue_free()
	var enemy: Enemy = SCENES[kind].instantiate()
	enemy.position = pos
	enemy.hp_mult = hp_mult(n)
	enemy.damage_mult = damage_mult(n)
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
	if alive == 0:
		wave_cleared.emit(wave_number)


func _update_label() -> void:
	if manual:
		# Touch players have the on-screen Wave button instead of the F2 key.
		var key := "Wave" if TouchInput.active else CooldownIcon.action_label(&"debug_next_wave")
		if wave_number == 0:
			_label.text = "%s: spawn wave 1" % key
		else:
			_label.text = "Wave %d  ·  %d left  ·  %s: next wave" % [wave_number, alive, key]
	elif wave_number == 0:
		_label.text = "Get ready"
	else:
		_label.text = "Wave %d  ·  %d left" % [wave_number, alive]
	if GameState.best_wave > 0 and not manual:
		_label.text += "\nBest: wave %d" % GameState.best_wave


## Training sets manual after adding; refresh the text.
func refresh() -> void:
	_update_label()
