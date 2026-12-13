class_name TestArena
extends Node2D
## Test arena: a walled rectangle that fits the 1280x720 screen.
## Walls (collision) are built in code so no editor work is needed. The look comes from
## two TileMapLayers, also built in code: a floor layer and a dual-grid wall layer
## (SpriteCook 15-piece layout, see data/visuals.gd ARENA), plus torches and props.
## Collision is unchanged: the 1200x640 floor at ARENA_RECT.
## On start it adds the controller for GameState.mode (modes/), opens the element picker,
## then starts the mode.

const ARENA_RECT := Rect2(40, 40, 1200, 640)
const WALL_THICKNESS: float = 40.0
const MODE_SCRIPTS := {
	ModeData.Mode.TRAINING: preload("res://modes/training_mode.gd"),
	ModeData.Mode.WAVES: preload("res://modes/waves_mode.gd"),
	ModeData.Mode.AGNI_KAI: preload("res://modes/agni_kai_mode.gd"),
}

## Tile grid origin. 640 px of height is exactly 20 tiles from y = 40; the 1200 px width is
## 37.5 tiles, so the drawn floor is 1216 px wide (8 px under each side wall's collision).
const GRID_ORIGIN := Vector2(0, 8)
const FLOOR_COLS := Vector2i(1, 38)   # first and last floor column
const FLOOR_ROWS := Vector2i(1, 20)
## Logical cells to paint. Wider than the 1280x720 view so wide phones (the window
## stretches with aspect "expand") see more stone wall at the sides, never blank space.
const MAP_MIN := Vector2i(-12, -6)
const MAP_MAX := Vector2i(51, 27)
## SpriteCook dual-grid lookup: mask (top-left 1, top-right 2, bottom-left 4,
## bottom-right 8) -> atlas frame in the 4x4 sheet.
const FRAME_BY_MASK: Array[int] = [-1, 15, 8, 9, 0, 11, 14, 7, 13, 4, 1, 10, 3, 2, 5, 6]
const TORCH_XS: Array[float] = [200.0, 440.0, 840.0, 1080.0]


var player: Player
var hud: Hud
var select: ElementSelect
var banner: Banner
var mode: GameMode


func _ready() -> void:
	y_sort_enabled = true  # bodies lower on screen draw in front
	player = $Player
	hud = $HUD
	select = $ElementSelect
	player.position = ModeData.PLAYER_START
	player.move_slots.set_element(GameState.player_element)
	banner = Banner.new()
	add_child(banner)
	add_child(PauseMenu.new())
	add_child(TouchControls.new())
	# Keeps the arena centred when the window is wider or taller than 16:9 (phones).
	var camera := Camera2D.new()
	camera.position = ARENA_RECT.get_center()
	add_child(camera)
	_build_floor()
	_build_walls_art()
	_build_props()
	var r := ARENA_RECT
	var t := WALL_THICKNESS
	_add_wall(Rect2(r.position.x - t, r.position.y - t, r.size.x + 2.0 * t, t))  # top
	_add_wall(Rect2(r.position.x - t, r.end.y, r.size.x + 2.0 * t, t))           # bottom
	_add_wall(Rect2(r.position.x - t, r.position.y, t, r.size.y))                # left
	_add_wall(Rect2(r.end.x, r.position.y, t, r.size.y))                         # right
	mode = MODE_SCRIPTS[GameState.mode].new()
	mode.name = "Mode"
	mode.arena = self
	add_child(mode)
	_begin.call_deferred()


## Element picker first, then the mode starts.
func _begin() -> void:
	select.open()
	await select.chosen
	mode.start()


func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)


# --- Art --------------------------------------------------------------------

func _is_floor(cell: Vector2i) -> bool:
	return cell.x >= FLOOR_COLS.x and cell.x <= FLOOR_COLS.y \
			and cell.y >= FLOOR_ROWS.x and cell.y <= FLOOR_ROWS.y


func _layer(texture_path: String, columns: int, rows: int) -> TileMapLayer:
	var size: int = Visuals.ARENA.tile
	var source := TileSetAtlasSource.new()
	source.texture = load(texture_path)
	source.texture_region_size = Vector2i(size, size)
	for y in rows:
		for x in columns:
			source.create_tile(Vector2i(x, y))
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(size, size)
	tile_set.add_source(source, 0)
	var layer := TileMapLayer.new()
	layer.tile_set = tile_set
	layer.z_index = -2  # always under bodies and effects
	add_child(layer)
	return layer


## Floor everywhere (the walls cover the edges), with a stable pseudo-random variant.
func _build_floor() -> void:
	var floor_layer := _layer(Visuals.ARENA.floor, 4, 1)
	floor_layer.name = "Floor"
	floor_layer.position = GRID_ORIGIN
	for y in range(MAP_MIN.y, MAP_MAX.y + 1):
		for x in range(MAP_MIN.x, MAP_MAX.x + 1):
			var variant := posmod(x * 7 + y * 13 + (x * y) % 5, 4)
			floor_layer.set_cell(Vector2i(x, y), 0, Vector2i(variant, 0))


## Dual grid: display tiles sit half a tile up-left of the logical cells, and each picks
## its art from the 4 logical cells around its corners.
func _build_walls_art() -> void:
	var size: float = Visuals.ARENA.tile
	var walls := _layer(Visuals.ARENA.walls, 4, 4)
	walls.name = "Walls"
	walls.z_index = -1
	walls.position = GRID_ORIGIN - Vector2(size, size) / 2.0
	for y in range(MAP_MIN.y, MAP_MAX.y + 2):
		for x in range(MAP_MIN.x, MAP_MAX.x + 2):
			var mask := 0
			if not _is_floor(Vector2i(x - 1, y - 1)): mask |= 1
			if not _is_floor(Vector2i(x, y - 1)): mask |= 2
			if not _is_floor(Vector2i(x - 1, y)): mask |= 4
			if not _is_floor(Vector2i(x, y)): mask |= 8
			var frame := FRAME_BY_MASK[mask]
			if frame >= 0:
				walls.set_cell(Vector2i(x, y), 0, Vector2i(frame % 4, frame / 4))


## Decoration only, all on the walls, so nothing changes where you can walk.
func _build_props() -> void:
	var glow_tex: Texture2D = load(Visuals.ARENA.torch_glow)
	for x in TORCH_XS:
		var glow := Sprite2D.new()
		glow.texture = glow_tex
		glow.position = Vector2(x, ARENA_RECT.position.y + 14.0)
		glow.z_index = -1
		add_child(glow)
		var torch := VfxSprite.spawn(self, Visuals.ARENA.torch, Vector2(x, ARENA_RECT.position.y - 6.0))
		torch.z_index = -1
	var pillar_tex: Texture2D = load(Visuals.ARENA.pillar)
	for corner: Vector2 in [Vector2(20, 34), Vector2(1260, 34), Vector2(20, 712), Vector2(1260, 712)]:
		var pillar := Sprite2D.new()
		pillar.texture = pillar_tex
		pillar.offset = Vector2(0, -22)  # base of the pillar (16, 50) on its position
		pillar.position = corner
		pillar.z_index = -1
		add_child(pillar)
	var rocks_tex: Texture2D = load(Visuals.ARENA.rocks)
	var rock_spots := [Vector2(640, 700), Vector2(18, 360), Vector2(1262, 300), Vector2(980, 704)]
	for i in rock_spots.size():
		var rock := Sprite2D.new()
		rock.texture = rocks_tex
		rock.hframes = 3
		rock.frame = i % 3
		rock.position = rock_spots[i]
		rock.z_index = -1
		add_child(rock)
