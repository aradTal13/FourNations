class_name DamageInfo
extends RefCounted
## Everything a hit carries. Created by a Hitbox, read by the target.

var amount: int = 0
## Initial knockback speed in px/s (decays by CombatStats.KNOCKBACK_FRICTION).
var knockback: float = 0.0
## Unit vector the hit pushes along. Defense moves compare it with their facing.
var direction: Vector2 = Vector2.ZERO
var source: Node2D = null
## World position of the hitbox/projectile when it hit.
var origin: Vector2 = Vector2.ZERO
var team: int = Teams.NEUTRAL
## Element of the attacker. &"" = non-bender (swords, arrows, dummies).
var element: StringName = &""
var is_projectile: bool = false
## Extra effects for later steps, e.g. {"type": &"burn", "dps": 3, "duration": 3.0}.
var effects: Array[Dictionary] = []
