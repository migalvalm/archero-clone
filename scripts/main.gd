extends Node2D

enum Mode { CAMP, EXPEDITION }

const PERKS := [
	{"id": "rapid", "title": "Rapid Fire", "desc": "Attack speed +25%"},
	{"id": "power", "title": "Power Shot", "desc": "Damage +30%"},
	{"id": "multi", "title": "Multishot", "desc": "+1 arrow per volley"},
	{"id": "pierce", "title": "Piercing", "desc": "Arrows pierce +1 enemy"},
	{"id": "vital", "title": "Vitality", "desc": "Max HP +25"},
	{"id": "swift", "title": "Swift Boots", "desc": "Move speed +12%"},
	{"id": "heal", "title": "Mend", "desc": "Restore all HP"},
]

# Scout and brute fight with gloves (melee): strikes only trigger in close
# range, hit everything in a frontal arc, and arrow perks don't apply to them.
const SURVIVORS := [
	{"id": "soldier", "name": "Soldier", "desc": "Balanced all-rounder", "weapon": "bow",
		"damage": 12.0, "hp": 100.0, "interval": 0.5, "speed": 320.0},
	{"id": "scout", "name": "Scout", "desc": "Fast and frail, quick jabs", "weapon": "glove",
		"damage": 9.0, "hp": 80.0, "interval": 0.38, "speed": 380.0},
	{"id": "brute", "name": "Brute", "desc": "Slow, tough, crushing blows", "weapon": "glove",
		"damage": 18.0, "hp": 140.0, "interval": 0.7, "speed": 270.0},
]

const BOW_ONLY_PERKS := ["multi", "pierce"]

const UPGRADE_DEFS := [
	{"id": "damage", "title": "Damage", "bonus": "+2"},
	{"id": "hp", "title": "Max HP", "bonus": "+10"},
	{"id": "rate", "title": "Fire rate", "bonus": "+5%"},
	{"id": "speed", "title": "Move speed", "bonus": "+3%"},
]

# Meta state — survives across expeditions.
var mode := Mode.CAMP
var scrap := 40
var upgrades := {"damage": 0, "hp": 0, "rate": 0, "speed": 0}
var survivor_id := "soldier"

# Run state — reset per expedition.
var stage := 1
var level := 1
var xp := 0
var xp_needed := 8
var pending_levels := 0
var perk_counts := {}

var player: Player
var room: Room
var camp: Camp
var ui: GameUI

func _ready() -> void:
	randomize()
	# Merged with the room's own Y-sort so the player, enemies, projectiles,
	# and obstacle cubes all overlap correctly by screen depth.
	y_sort_enabled = true
	# Keeps the arena centered when the window is wider than the design
	# resolution (the stretch mode expands the viewport into the extra space).
	var cam := Camera2D.new()
	cam.position = Vector2(360.0, 640.0)
	add_child(cam)
	cam.make_current()
	ui = GameUI.new()
	add_child(ui)
	ui.perk_chosen.connect(_on_perk_chosen)
	ui.restart_requested.connect(_on_restart)
	ui.upgrade_bought.connect(_on_upgrade_bought)
	ui.switch_confirmed.connect(_on_switch_confirmed)
	ui.camp_menu_closed.connect(_on_camp_menu_closed)
	_enter_camp()
	_setup_dev_screenshot()

func survivor_def(id: String) -> Dictionary:
	for s in SURVIVORS:
		if s["id"] == id:
			return s
	return SURVIVORS[0]

func upgrade_cost(id: String) -> int:
	return 10 + upgrades[id] * 5

func _reset_run_state() -> void:
	stage = 1
	level = 1
	xp = 0
	xp_needed = 8
	pending_levels = 0
	perk_counts = {}

func _create_player() -> void:
	if is_instance_valid(player):
		player.remove_from_group("player")
		player.queue_free()
	player = Player.new(survivor_id)
	player.died.connect(_on_player_died)
	add_child(player)
	_apply_base_stats()

func _apply_base_stats() -> void:
	var s := survivor_def(survivor_id)
	player.weapon = s["weapon"]
	player.damage = s["damage"] + 2.0 * upgrades["damage"]
	player.max_hp = s["hp"] + 10.0 * upgrades["hp"]
	player.hp = player.max_hp
	player.attack_interval = s["interval"] * pow(0.95, upgrades["rate"])
	player.move_speed = s["speed"] * pow(1.03, upgrades["speed"])

func _clear_area() -> void:
	if is_instance_valid(room):
		room.free()
	room = null
	if is_instance_valid(camp):
		camp.free()
	camp = null
	for p in get_tree().get_nodes_in_group("projectiles"):
		p.queue_free()

func _enter_camp() -> void:
	mode = Mode.CAMP
	_reset_run_state()
	_clear_area()
	_create_player()
	camp = Camp.new()
	var npcs: Array = []
	for s in SURVIVORS:
		if s["id"] != survivor_id:
			npcs.append(s)
	camp.setup(npcs)
	camp.exit_entered.connect(_on_camp_exit)
	camp.upgrade_requested.connect(_on_upgrade_requested)
	camp.switch_requested.connect(_on_switch_requested)
	add_child(camp)
	move_child(camp, 0)
	player.position = Camp.PLAYER_SPAWN
	player.reset_motion()
	player.face(Vector2.DOWN)
	ui.hide_overlays()
	_refresh_side_panels()
	get_tree().paused = false

func _on_camp_exit() -> void:
	# Deferred: freeing the camp's physics bodies mid-collision-callback is unsafe.
	_start_expedition.call_deferred()

func _start_expedition() -> void:
	mode = Mode.EXPEDITION
	_reset_run_state()
	_clear_area()
	_create_player()
	_load_room()
	ui.hide_overlays()
	_refresh_side_panels()
	get_tree().paused = false

func _load_room() -> void:
	if is_instance_valid(room):
		room.free()
	for p in get_tree().get_nodes_in_group("projectiles"):
		p.queue_free()
	room = Room.new()
	room.setup(stage)
	room.cleared.connect(ui.show_hint)
	room.exit_entered.connect(_on_room_exit)
	room.enemy_killed.connect(_on_enemy_killed)
	add_child(room)
	move_child(room, 0)
	player.position = Room.PLAYER_SPAWN
	player.reset_motion()
	ui.hide_hint()

func _on_room_exit() -> void:
	stage += 1
	# Deferred: freeing the room's physics bodies mid-collision-callback is unsafe.
	_load_room.call_deferred()

func _on_enemy_killed(xp_value: int) -> void:
	scrap += xp_value
	xp += xp_value
	while xp >= xp_needed:
		xp -= xp_needed
		level += 1
		xp_needed = int(xp_needed * 1.3) + 2
		pending_levels += 1
	if pending_levels > 0:
		_show_perk_menu()

func _show_perk_menu() -> void:
	get_tree().paused = true
	var pool: Array = []
	for perk in PERKS:
		if player.weapon != "bow" and perk["id"] in BOW_ONLY_PERKS:
			continue
		pool.append(perk)
	pool.shuffle()
	ui.show_level_menu(level - pending_levels + 1, pool.slice(0, 3))

func _on_perk_chosen(id: String) -> void:
	_apply_perk(id)
	pending_levels -= 1
	if pending_levels > 0:
		_show_perk_menu()
	else:
		ui.hide_level_menu()
		get_tree().paused = false

func _apply_perk(id: String) -> void:
	perk_counts[id] = perk_counts.get(id, 0) + 1
	match id:
		"rapid":
			player.attack_interval *= 0.78
		"power":
			player.damage *= 1.3
		"multi":
			player.multishot += 1
		"pierce":
			player.pierce += 1
		"vital":
			player.max_hp += 25.0
			player.hp += 25.0
		"swift":
			player.move_speed *= 1.12
		"heal":
			player.hp = player.max_hp
	_refresh_side_panels()

func _refresh_side_panels() -> void:
	var stats := [
		["Weapon", "Glove" if player.weapon == "glove" else "Bow"],
		["Damage", str(roundi(player.damage))],
		["Attack rate", "%.1f/s" % (1.0 / player.attack_interval)],
	]
	if player.weapon == "bow":
		stats.append(["Arrows", str(player.multishot)])
		stats.append(["Pierce", str(player.pierce)])
	stats.append(["Move speed", str(roundi(player.move_speed))])
	stats.append(["Max HP", str(roundi(player.max_hp))])
	var perks := []
	for perk in PERKS:
		var count: int = perk_counts.get(perk["id"], 0)
		if count > 0:
			perks.append([perk["title"], "x%d" % count])
	ui.set_side_info(stats, perks)

# --- Camp interactions ---

func _on_upgrade_requested() -> void:
	get_tree().paused = true
	_show_upgrade_menu()

func _show_upgrade_menu() -> void:
	var entries: Array = []
	for def in UPGRADE_DEFS:
		var cost := upgrade_cost(def["id"])
		entries.append({
			"id": def["id"],
			"label": "%s %s  (Lv %d)  —  %d scrap" % [def["title"], def["bonus"], upgrades[def["id"]], cost],
			"affordable": scrap >= cost,
		})
	ui.show_upgrade_menu(entries, scrap)

func _on_upgrade_bought(id: String) -> void:
	var cost := upgrade_cost(id)
	if scrap < cost:
		return
	scrap -= cost
	upgrades[id] += 1
	_apply_base_stats()
	_refresh_side_panels()
	_show_upgrade_menu()

func _on_switch_requested(id: String) -> void:
	get_tree().paused = true
	ui.show_switch_menu(survivor_def(id))

func _on_switch_confirmed(id: String) -> void:
	survivor_id = id
	ui.hide_camp_menus()
	_enter_camp()

func _on_camp_menu_closed() -> void:
	ui.hide_camp_menus()
	get_tree().paused = false

# --- Death and process ---

func _on_player_died() -> void:
	ui.hide_hint()
	# Let the death animation play out before freezing the game.
	await get_tree().create_timer(0.9).timeout
	get_tree().paused = true
	ui.show_game_over(stage)

func _on_restart() -> void:
	_enter_camp()

func _process(_delta: float) -> void:
	if is_instance_valid(player):
		var location := "Camp" if mode == Mode.CAMP else "Stage %d" % stage
		ui.update_hud(player.hp, player.max_hp, xp, xp_needed, location, level, scrap)

func _setup_dev_screenshot() -> void:
	# Dev helper: ARCHERO_SCREENSHOT=/path/out.png godot --path . -> captures a frame and quits.
	var path := OS.get_environment("ARCHERO_SCREENSHOT")
	if path.is_empty():
		return
	get_tree().create_timer(2.0).timeout.connect(func () -> void:
		get_viewport().get_texture().get_image().save_png(path)
		get_tree().quit())
