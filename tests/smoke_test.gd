# Headless smoke test for the core game flow.
# Run: godot --headless --path . --script res://tests/smoke_test.gd
extends SceneTree

var main: Node
var gs: Node
var elapsed := 0.0
var phase := 0
var failures := 0
var scrap_before_run := 0

func _initialize() -> void:
	# Isolate the test from the developer's real save file (and vice versa).
	# GameState._ready runs after this and calls load_save, so swapping the
	# path (not just resetting here) is what keeps the real save out.
	gs = root.get_node("GameState")
	gs.save_enabled = false
	gs.save_path = "user://smoke_save.cfg"
	gs.reset_to_defaults()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _check(cond: bool, what: String) -> void:
	if cond:
		print("PASS: " + what)
	else:
		failures += 1
		print("FAIL: " + what)

func _process(delta: float) -> bool:
	elapsed += delta
	match phase:
		0:
			# Boot into camp.
			if elapsed > 1.0:
				_check(main.mode == main.Mode.CAMP, "game boots into camp")
				_check(is_instance_valid(main.player), "player spawned in camp")
				_check(is_instance_valid(main.camp), "camp built")
				_check(gs.data.survivors.size() == 3, "game data registry loaded")
				phase = 1
		1:
			# Upgrade bench math.
			gs.scrap = 100
			var dmg_before: float = main.player.damage
			main._on_upgrade_bought("damage")
			_check(main.player.damage == dmg_before + 2.0, "upgrade raises base damage")
			_check(gs.scrap == 90, "upgrade deducts scrap")
			_check(gs.upgrade_cost("damage") == 15, "upgrade cost scales with level")
			main.ui.hide_camp_menus()
			# Survivor switch.
			main._on_switch_confirmed("scout")
			_check(main.player.move_speed == 380.0, "switching survivor applies its stats")
			_check(main.player.damage == 9.0 + 2.0, "upgrades persist across survivors")
			_check(main.player.weapon.kind == WeaponDef.Kind.MELEE, "scout wields the melee glove")
			scrap_before_run = gs.scrap
			main._start_expedition()
			phase = 2
		2:
			# Expedition started.
			if is_instance_valid(main.room):
				_check(main.mode == main.Mode.EXPEDITION, "expedition mode active")
				_check(main.room.enemies_alive > 0, "enemies spawned")
				phase = 3
		3:
			# Force enough XP for at least one level-up.
			main._on_enemy_killed(100)
			_check(paused, "level-up menu pauses the game")
			_check(main.pending_levels > 0, "levels pending after big xp gain")
			while main.pending_levels > 0:
				main._on_perk_chosen("power")
			_check(not paused, "game resumes after choosing perks")
			_check(gs.scrap == scrap_before_run + 100, "kills earn scrap")
			phase = 4
		4:
			# Melee: the scout's glove strike hits an enemy dragged into range.
			var punchbag: Enemy = null
			for e in main.room.get_children():
				if e is Enemy:
					punchbag = e
					break
			punchbag.max_hp = 100000.0  # Survives the punch (and any perk-boosted damage).
			punchbag.hp = punchbag.max_hp
			punchbag.global_position = main.player.global_position + Vector2(60.0, 0.0)
			var hp_before: float = punchbag.hp
			main.player._melee_strike()
			_check(punchbag.hp < hp_before, "glove strike damages enemy in range")
			# Regression: two hits landing on one enemy in the same frame
			# (multishot volley) must only count as one death.
			var before: int = main.room.enemies_alive
			var victim := punchbag
			victim.take_damage(999999.0)
			victim.take_damage(999999.0)
			_check(main.room.enemies_alive == before - 1, "double-hit kill only counts once")
			# Clear the room and walk through the door.
			for e in main.room.get_children():
				if e is Enemy:
					e.take_damage(999999.0)
			_check(main.room.door_open, "door opens when room cleared")
			main.room.exit_entered.emit()
			phase = 5
		5:
			# Room reload is deferred; check next frame.
			if main.stage == 2 and is_instance_valid(main.room) and main.room.stage == 2:
				_check(main.room.enemies_alive > 0, "stage 2 spawned enemies")
				_check(main.player.position == Room.PLAYER_SPAWN, "player moved to spawn")
				phase = 6
		6:
			# Kill the player.
			main.player.take_damage(999999.0)
			_check(main.player.hp <= 0.0, "player dies from massive damage")
			phase = 7
		7:
			# Game over pause is delayed for the death animation.
			if paused:
				print("PASS: game over pauses the game (after death anim)")
				main._on_restart()
				phase = 8
		8:
			if main.mode == main.Mode.CAMP and not paused:
				_check(is_instance_valid(main.camp), "death returns to camp")
				_check(main.player.hp == main.player.max_hp, "camp restores hp")
				_check(gs.scrap > scrap_before_run, "scrap survives death")
				_check(main.level == 1, "run level resets")
				# Save round-trip against a test-only file.
				gs.save_path = "user://smoke_save.cfg"
				gs.save_enabled = true
				gs.scrap = 777
				gs.save()
				gs.scrap = 0
				gs.load_save()
				_check(gs.scrap == 777, "save round-trips meta state")
				gs.save_enabled = false
				DirAccess.remove_absolute(gs.save_path)
				print("SMOKE TEST DONE — %d failure(s)" % failures)
				return true
		_:
			pass
	if elapsed > 15.0:
		print("SMOKE TEST TIMEOUT at phase %d" % phase)
		failures += 1
		return true
	return false
