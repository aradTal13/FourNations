class_name TrainingMode
extends GameMode
## Training: dummies to practise on (two of them attack), F2 spawns waves, F3 switches
## element, and the player gets back up after dropping to 0 HP.

const DUMMY_SCENE := preload("res://arena/training_dummy.tscn")


func _ready() -> void:
	var dummies := Node2D.new()
	dummies.name = "Dummies"
	dummies.y_sort_enabled = true
	arena.add_child(dummies)
	for d: Dictionary in ModeData.TRAINING_DUMMIES:
		var dummy: TrainingDummy = DUMMY_SCENE.instantiate()
		dummy.position = d.position
		dummy.attack = d.attack
		dummies.add_child(dummy)
	var spawner := WaveSpawner.new()
	spawner.manual = true
	arena.add_child(spawner)
	spawner.refresh()
	arena.select.allow_hotkey = true
	player().died.connect(_on_player_died)


func _on_player_died() -> void:
	await wait(ModeData.TRAINING_REVIVE_TIME)
	player().health.reset()
