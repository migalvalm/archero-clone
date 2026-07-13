extends Node
## Autoload (registered as GameState in project.godot): owns the game data
## registry and the persistent meta progression (scrap, upgrades, selected
## survivor) with its save file. Never touches the scene tree, so it is
## pause-safe by construction. No class_name — that would collide with the
## autoload singleton name.

const SAVE_VERSION := 1
const DEFAULT_SCRAP := 40
const DEFAULT_SURVIVOR := "soldier"

var data: GameData = preload("res://resources/game_data.tres")

var scrap := DEFAULT_SCRAP
var upgrades := {}  # upgrade id (String) -> level
var survivor_id := DEFAULT_SURVIVOR

## Test hooks: the smoke test disables saving and swaps the path.
var save_enabled := true
var save_path := "user://save.cfg"

func _ready() -> void:
	reset_to_defaults()
	load_save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()

func reset_to_defaults() -> void:
	scrap = DEFAULT_SCRAP
	upgrades = {}
	for u in data.upgrades:
		upgrades[String(u.id)] = 0
	survivor_id = DEFAULT_SURVIVOR

func upgrade_cost(id: String) -> int:
	return data.get_upgrade(id).cost(upgrades[id])

func buy_upgrade(id: String) -> bool:
	var cost := upgrade_cost(id)
	if scrap < cost:
		return false
	scrap -= cost
	upgrades[id] += 1
	save()
	return true

func add_scrap(amount: int) -> void:
	scrap += amount

func set_survivor(id: String) -> void:
	survivor_id = id
	save()

func save() -> void:
	if not save_enabled:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SAVE_VERSION)
	cfg.set_value("meta", "scrap", scrap)
	cfg.set_value("meta", "survivor_id", survivor_id)
	for id in upgrades:
		cfg.set_value("upgrades", id, upgrades[id])
	cfg.save(save_path)

## Loads and validates the save; a missing or unreadable file keeps defaults,
## unknown ids fall back to safe values instead of crashing the boot.
func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	scrap = maxi(int(cfg.get_value("meta", "scrap", scrap)), 0)
	var sid := String(cfg.get_value("meta", "survivor_id", survivor_id))
	survivor_id = sid if data.get_survivor(sid).id == StringName(sid) else DEFAULT_SURVIVOR
	for id in upgrades:
		upgrades[id] = maxi(int(cfg.get_value("upgrades", id, upgrades[id])), 0)
