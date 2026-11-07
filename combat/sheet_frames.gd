class_name SheetFrames
## Builds SpriteFrames from the sprite-sheet entries in data/visuals.gd and caches them,
## so every fireball shares one SpriteFrames resource.

static var _cache: Dictionary = {}


## One animation called "default" from one entry.
static func single(entry: Dictionary) -> SpriteFrames:
	return multi({&"default": entry})


## Several named animations: {name: entry}.
static func multi(anims: Dictionary) -> SpriteFrames:
	var key := str(anims)
	if _cache.has(key):
		return _cache[key]
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for anim_name: StringName in anims:
		add(sf, anim_name, anims[anim_name])
	_cache[key] = sf
	return sf


static func add(sf: SpriteFrames, anim_name: StringName, entry: Dictionary) -> void:
	var texture: Texture2D = load(entry.sheet)
	var size: Vector2i = entry.size
	var row: int = entry.get("row", 0)
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, maxf(float(entry.get("fps", 10.0)), 0.001))
	sf.set_animation_loop(anim_name, entry.get("loop", false))
	for i in int(entry.frames):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(i * size.x, row * size.y, size.x, size.y)
		sf.add_frame(anim_name, atlas)


## AnimatedSprite2D offset that puts an entry's pivot on the node's origin.
static func offset_for(entry: Dictionary) -> Vector2:
	var size := Vector2(entry.size)
	var pivot: Vector2 = entry.get("pivot", size / 2.0)
	return size / 2.0 - pivot
