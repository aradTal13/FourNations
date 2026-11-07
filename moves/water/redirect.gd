extends FrontalGuard
## Water / Defense: Redirect. A short parry window in front of the player.
## Enemy projectiles that touch it are sent back at whoever fired them (stronger);
## melee hits from the front are turned aside and the attacker is pushed away.
## A successful parry heals the player, once per activation. Hits from behind go through.
## Sheet logic is shared (moves/shared/frontal_guard.gd); numbers in data/moves.gd.

const COLOR := Color(0.3, 0.65, 1.0, 0.7)
const HEAL_COLOR := Color(0.4, 1.0, 0.5)

var _healed: bool = false


func _sheet_color() -> Color:
	return COLOR


func _on_guard_start() -> void:
	_healed = false


func _on_projectile(projectile: Projectile) -> void:
	var shooter := projectile.source
	projectile.reflect(caster.team, caster, shooter, data.reflect_damage_mult)
	projectile.element = caster.element
	_on_parry()


func _on_front_projectile_hit(_info: DamageInfo) -> void:
	_on_parry()


func _on_front_melee(info: DamageInfo) -> void:
	hit_back(info.source as Actor, 0, data.parry_knockback)
	_on_parry()


func _on_parry() -> void:
	if _healed:
		return
	_healed = true
	caster.health.heal(data.heal)
	DamageNumber.spawn_text(caster, "+%d" % int(data.heal), HEAL_COLOR)
	VfxSprite.spawn(caster, Visuals.FX.heal, Vector2(0, Visuals.FEET_Y))
