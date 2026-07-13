class_name PerkDef
extends Resource
## An in-run level-up perk. `magnitude` is interpreted per effect: a factor
## for *_MULT effects (ATTACK_SPEED_MULT multiplies the attack interval, so
## values below 1 are faster), an additive amount for *_ADD effects, and
## unused for HEAL_FULL.

enum Effect {
	ATTACK_SPEED_MULT,
	DAMAGE_MULT,
	MULTISHOT_ADD,
	PIERCE_ADD,
	MAX_HP_ADD,
	MOVE_SPEED_MULT,
	HEAL_FULL,
}

@export var id: StringName = &""
@export var title := ""
@export var description := ""
@export var effect := Effect.DAMAGE_MULT
@export var magnitude := 1.0
## Only offered to projectile weapons (multishot, pierce).
@export var requires_ranged := false
