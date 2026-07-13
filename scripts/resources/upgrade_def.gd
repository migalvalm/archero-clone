class_name UpgradeDef
extends Resource
## A permanent camp upgrade for one stat. At a given level the stat becomes
## (base + add_per_level * level) * pow(mult_per_level, level).

enum Stat { DAMAGE, MAX_HP, ATTACK_INTERVAL, MOVE_SPEED }

@export var id: StringName = &""
@export var title := ""
@export var bonus_label := ""  # Shown per level in the upgrade menu, e.g. "+2".
@export var stat := Stat.DAMAGE
@export var add_per_level := 0.0
@export var mult_per_level := 1.0
@export var base_cost := 10
@export var cost_per_level := 5

func cost(level: int) -> int:
	return base_cost + level * cost_per_level

func apply(base: float, level: int) -> float:
	return (base + add_per_level * level) * pow(mult_per_level, level)
