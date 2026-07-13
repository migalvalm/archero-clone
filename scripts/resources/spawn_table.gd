class_name SpawnTable
extends Resource
## Derives the enemy mix for an arena stage.

@export var base_count := 3
@export var max_count := 12
@export var shooter_fraction := 0.3
@export var shooter_min_stage := 2  # No shooters before this stage.
@export var max_shooters := 6
@export var elite_interval := 5  # An elite joins every Nth stage.
@export var chaser: EnemyDef
@export var shooter: EnemyDef
@export var elite: EnemyDef

func defs_for_stage(stage: int) -> Array[EnemyDef]:
	var total := mini(base_count + stage, max_count)
	var shooters := clampi(roundi(total * shooter_fraction),
		1 if stage >= shooter_min_stage else 0, max_shooters)
	var defs: Array[EnemyDef] = []
	for i in total - shooters:
		defs.append(chaser)
	for i in shooters:
		defs.append(shooter)
	if stage % elite_interval == 0:
		defs.append(elite)
	return defs
