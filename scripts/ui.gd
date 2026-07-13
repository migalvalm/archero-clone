class_name GameUI
extends CanvasLayer

signal perk_chosen(id: String)
signal restart_requested
signal upgrade_bought(id: String)
signal switch_confirmed(id: String)
signal camp_menu_closed

const HP_BAR_WIDTH := 300.0
const XP_BAR_WIDTH := 680.0

@onready var _hp_fill: ColorRect = %HpFill
@onready var _hp_label: Label = %HpLabel
@onready var _xp_fill: ColorRect = %XpFill
@onready var _stage_label: Label = %StageLabel
@onready var _level_label: Label = %LevelLabel
@onready var _hint_label: Label = %HintLabel
@onready var _level_menu: Control = %LevelMenu
@onready var _level_title: Label = %LevelTitle
@onready var _perk_box: VBoxContainer = %PerkBox
@onready var _game_over: Control = %GameOver
@onready var _game_over_stage: Label = %GameOverStage
@onready var _left_panel: PanelContainer = %LeftPanel
@onready var _right_panel: PanelContainer = %RightPanel
@onready var _stats_box: VBoxContainer = %StatsBox
@onready var _perks_box: VBoxContainer = %PerksBox
@onready var _scrap_label: Label = %ScrapLabel
@onready var _upgrade_menu: Control = %UpgradeMenu
@onready var _upgrade_box: VBoxContainer = %UpgradeBox
@onready var _upgrade_title: Label = %UpgradeTitle
@onready var _switch_menu: Control = %SwitchMenu
@onready var _switch_box: VBoxContainer = %SwitchBox

func _ready() -> void:
	%RestartButton.pressed.connect(func () -> void: restart_requested.emit())
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()

## Shows the side panels only when the window is wide enough to have unused
## gutters beside the arena; centers each panel in its gutter.
func _update_layout() -> void:
	var vw := get_viewport().get_visible_rect().size.x
	var gutter := (vw - 720.0) * 0.5
	var panel_w := 280.0
	var visible_panels := gutter >= panel_w + 40.0
	_left_panel.visible = visible_panels
	_right_panel.visible = visible_panels
	if not visible_panels:
		return
	_left_panel.custom_minimum_size = Vector2(panel_w, 0)
	_right_panel.custom_minimum_size = Vector2(panel_w, 0)
	_left_panel.position = Vector2((gutter - panel_w) * 0.5, 220.0)
	_right_panel.position = Vector2(vw - (gutter + panel_w) * 0.5, 220.0)

func set_side_info(stats: Array, perks: Array) -> void:
	_fill_rows(_stats_box, stats)
	_fill_rows(_perks_box, perks if not perks.is_empty() else [["None yet", ""]])

func _fill_rows(box: VBoxContainer, rows: Array) -> void:
	for child in box.get_children():
		if child.get_index() > 0:  # Keep the title label.
			child.queue_free()
	for row in rows:
		var line := HBoxContainer.new()
		var name_label := _make_label(row[0], 20, Color(0.82, 0.82, 0.88))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		line.add_child(_make_label(row[1], 20, Color(1.0, 0.85, 0.4)))
		box.add_child(line)

func show_upgrade_menu(entries: Array, scrap: int) -> void:
	_upgrade_title.text = "UPGRADES  —  Scrap: %d" % scrap
	for child in _upgrade_box.get_children():
		if child != _upgrade_title:
			child.queue_free()
	for entry in entries:
		var btn := Button.new()
		btn.text = entry["label"]
		btn.add_theme_font_size_override("font_size", 22)
		btn.custom_minimum_size = Vector2(0, 64)
		btn.disabled = not entry["affordable"]
		btn.pressed.connect(func () -> void: upgrade_bought.emit(entry["id"]))
		_upgrade_box.add_child(btn)
	var close := Button.new()
	close.text = "Close"
	close.add_theme_font_size_override("font_size", 22)
	close.custom_minimum_size = Vector2(0, 56)
	close.pressed.connect(func () -> void: camp_menu_closed.emit())
	_upgrade_box.add_child(close)
	_upgrade_menu.visible = true

func show_switch_menu(def: SurvivorClass) -> void:
	for child in _switch_box.get_children():
		child.queue_free()
	var title := _make_label("Switch to %s?" % def.display_name, 30, Color(1.0, 0.85, 0.4))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_switch_box.add_child(title)
	var desc := _make_label(def.description, 20, Color(0.85, 0.85, 0.9))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_switch_box.add_child(desc)
	var stats_text := "HP %d   ·   DMG %d   ·   %.1f attacks/s   ·   SPD %d" % [
		def.max_hp, def.damage, 1.0 / def.attack_interval, def.move_speed]
	var stats := _make_label(stats_text, 20, Color(0.85, 0.75, 0.5))
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_switch_box.add_child(stats)
	var switch_btn := Button.new()
	switch_btn.text = "Switch"
	switch_btn.add_theme_font_size_override("font_size", 24)
	switch_btn.custom_minimum_size = Vector2(0, 64)
	switch_btn.pressed.connect(func () -> void: switch_confirmed.emit(String(def.id)))
	_switch_box.add_child(switch_btn)
	var stay := Button.new()
	stay.text = "Stay"
	stay.add_theme_font_size_override("font_size", 24)
	stay.custom_minimum_size = Vector2(0, 56)
	stay.pressed.connect(func () -> void: camp_menu_closed.emit())
	_switch_box.add_child(stay)
	_switch_menu.visible = true

func hide_camp_menus() -> void:
	_upgrade_menu.visible = false
	_switch_menu.visible = false

func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func update_hud(hp: float, max_hp: float, xp: int, xp_needed: int, location: String, level: int, scrap: int) -> void:
	_hp_fill.size.x = (HP_BAR_WIDTH - 4.0) * clampf(hp / max_hp, 0.0, 1.0)
	_hp_label.text = "%d / %d" % [ceili(hp), ceili(max_hp)]
	_xp_fill.size.x = (XP_BAR_WIDTH - 2.0) * clampf(float(xp) / float(xp_needed), 0.0, 1.0)
	_stage_label.text = location
	_level_label.text = "Lv %d" % level
	_scrap_label.text = "Scrap %d" % scrap

func show_level_menu(level: int, perks: Array[PerkDef]) -> void:
	_level_title.text = "Level %d — choose an upgrade" % level
	for child in _perk_box.get_children():
		if child != _level_title:
			child.queue_free()
	for perk in perks:
		var btn := Button.new()
		btn.text = "%s\n%s" % [perk.title, perk.description]
		btn.add_theme_font_size_override("font_size", 24)
		btn.custom_minimum_size = Vector2(0, 92)
		btn.pressed.connect(_on_perk_pressed.bind(String(perk.id)))
		_perk_box.add_child(btn)
	_level_menu.visible = true

func _on_perk_pressed(id: String) -> void:
	perk_chosen.emit(id)

func hide_level_menu() -> void:
	_level_menu.visible = false

func show_game_over(stage: int) -> void:
	_game_over_stage.text = "You reached Stage %d" % stage
	_game_over.visible = true

func hide_overlays() -> void:
	_level_menu.visible = false
	_game_over.visible = false
	_hint_label.visible = false
	hide_camp_menus()

func show_hint() -> void:
	_hint_label.visible = true

func hide_hint() -> void:
	_hint_label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if _game_over.visible and event is InputEventKey and event.pressed and event.keycode == KEY_R:
		restart_requested.emit()
