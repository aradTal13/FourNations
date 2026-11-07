class_name Health
extends Node
## Hit points for one actor.

signal changed(hp: int, max_hp: int)
signal died

var max_hp: int = 1
var hp: int = 1


func setup(max_value: int) -> void:
	max_hp = max_value
	reset()


func reset() -> void:
	hp = max_hp
	changed.emit(hp, max_hp)


func is_dead() -> bool:
	return hp <= 0


func take_damage(amount: int) -> void:
	if is_dead() or amount <= 0:
		return
	hp = maxi(hp - amount, 0)
	changed.emit(hp, max_hp)
	if hp == 0:
		died.emit()


func heal(amount: int) -> void:
	if is_dead() or amount <= 0:
		return
	hp = mini(hp + amount, max_hp)
	changed.emit(hp, max_hp)
