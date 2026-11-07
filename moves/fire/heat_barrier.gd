extends FrontalGuard
## Fire / Defense: Heat Barrier. A sheet of fire in front of the player for a short time.
## Destroys enemy projectiles that touch it, blocks hits from the front only, and
## burns melee attackers it blocks. Hits from behind go through.
## Sheet logic is shared (moves/shared/frontal_guard.gd); numbers in data/moves.gd.

const COLOR := Color(1.0, 0.35, 0.1, 0.75)


func _sheet_color() -> Color:
	return COLOR


func _on_projectile(projectile: Projectile) -> void:
	projectile.destroy()


func _on_front_melee(info: DamageInfo) -> void:
	hit_back(info.source as Actor, data.attacker_burn_damage, 0.0)
