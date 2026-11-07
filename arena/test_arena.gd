class_name TestArena
extends Node2D
## Test arena: a walled rectangle that fits the 1280x720 screen.
## Walls are built in code so no editor work is needed.

const ARENA_RECT := Rect2(40, 40, 1200, 640)
const WALL_THICKNESS: float = 40.0
const FLOOR_COLOR := Color(0.18, 0.2, 0.22)
const GRID_COLOR := Color(0.24, 0.26, 0.29)
const WALL_COLOR := Color(0.35, 0.33, 0.3)
const GRID_STEP: float = 40.0
## Test arena only: the player gets back up this long after dropping to 0 HP.
const PLAYER_REVIVE_TIME: float = 1.5


func _ready() -> void:
	var r := ARENA_RECT
	var t := WALL_THICKNESS
	_add_wall(Rect2(r.position.x - t, r.position.y - t, r.size.x + 2.0 * t, t))  # top
	_add_wall(Rect2(r.position.x - t, r.end.y, r.size.x + 2.0 * t, t))           # bottom
	_add_wall(Rect2(r.position.x - t, r.position.y, t, r.size.y))                # left
	_add_wall(Rect2(r.end.x, r.position.y, t, r.size.y))                         # right
	var player := get_node_or_null("Player") as Player
	if player != null:
		player.died.connect(_on_player_died.bind(player))


func _on_player_died(player: Player) -> void:
	await get_tree().create_timer(PLAYER_REVIVE_TIME, false).timeout
	player.health.reset()


func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _draw() -> void:
	var r := ARENA_RECT
	var t := WALL_THICKNESS
	draw_rect(r.grow(t), WALL_COLOR)
	draw_rect(r, FLOOR_COLOR)
	var x := r.position.x + GRID_STEP
	while x < r.end.x:
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), GRID_COLOR)
		x += GRID_STEP
	var y := r.position.y + GRID_STEP
	while y < r.end.y:
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), GRID_COLOR)
		y += GRID_STEP
