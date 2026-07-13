class_name GameData
extends Resource
## Registry of all designer data. main.gd preloads the single
## resources/game_data.tres — an explicit registry instead of res:// directory
## scans, which are unreliable in exported PCKs.

@export var survivors: Array[SurvivorClass] = []
@export var perks: Array[PerkDef] = []
@export var upgrades: Array[UpgradeDef] = []
@export var spawn_table: SpawnTable

func get_survivor(id: StringName) -> SurvivorClass:
	for s in survivors:
		if s.id == id:
			return s
	return survivors[0]

func get_perk(id: StringName) -> PerkDef:
	for p in perks:
		if p.id == id:
			return p
	return null

func get_upgrade(id: StringName) -> UpgradeDef:
	for u in upgrades:
		if u.id == id:
			return u
	return null
