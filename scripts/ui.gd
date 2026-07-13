class_name GameUI
extends CanvasLayer

signal perk_chosen(id: String)
signal restart_requested
signal upgrade_bought(id: String)
signal switch_confirmed(id: String)
signal camp_menu_closed

var _hp_fill: ColorRect
var _hp_label: Label
var _xp_fill: ColorRect
var _stage_label: Label
var _level_label: Label
var _hint_label: Label
var _level_menu: Control
var _level_title: Label
var _perk_box: VBoxContainer
var _game_over: Control
var _game_over_stage: Label
var _left_panel: PanelContainer
var _right_panel: PanelContainer
var _stats_box: VBoxContainer
var _perks_box: VBoxContainer
var _scrap_label: Label
var _upgrade_menu: Control
var _upgrade_box: VBoxContainer
var _upgrade_title: Label
var _switch_menu: Control
var _switch_box: VBoxContainer

const HP_BAR_WIDTH := 300.0
const XP_BAR_WIDTH := 680.0

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10

func _ready() -> void:
	_build_hud()
	_build_side_panels()
	_build_level_menu()
	_build_game_over()
	_build_camp_menus()
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()

func _build_hud() -> void:
	# The HUD lives in a 720-wide column centered on the arena, so it stays
	# put when the expanded viewport adds space on the sides.
	var root := Control.new()
	root.anchor_left = 0.5
	root.anchor_right = 0.5
	root.anchor_top = 0.0
	root.anchor_bottom = 1.0
	root.offset_left = -360.0
	root.offset_right = 360.0
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_stage_label = _make_label("Stage 1", 32, Color.WHITE)
	_stage_label.position = Vector2(0, 10)
	_stage_label.size = Vector2(720, 40)
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_stage_label)

	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0.15, 0.05, 0.05, 0.9)
	hp_bg.position = Vector2(20, 60)
	hp_bg.size = Vector2(HP_BAR_WIDTH, 28)
	root.add_child(hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.85, 0.25, 0.25)
	_hp_fill.position = Vector2(2, 2)
	_hp_fill.size = Vector2(HP_BAR_WIDTH - 4.0, 24)
	hp_bg.add_child(_hp_fill)

	_hp_label = _make_label("100 / 100", 18, Color.WHITE)
	_hp_label.position = Vector2.ZERO
	_hp_label.size = hp_bg.size
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_bg.add_child(_hp_label)

	_level_label = _make_label("Lv 1", 26, Color(1.0, 0.85, 0.4))
	_level_label.position = Vector2(560, 60)
	_level_label.size = Vector2(140, 28)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_level_label)

	var xp_bg := ColorRect.new()
	xp_bg.color = Color(0.1, 0.1, 0.12, 0.9)
	xp_bg.position = Vector2(20, 100)
	xp_bg.size = Vector2(XP_BAR_WIDTH, 12)
	root.add_child(xp_bg)

	_xp_fill = ColorRect.new()
	_xp_fill.color = Color(1.0, 0.8, 0.25)
	_xp_fill.position = Vector2(1, 1)
	_xp_fill.size = Vector2(0, 10)
	xp_bg.add_child(_xp_fill)

	_scrap_label = _make_label("Scrap 0", 22, Color(0.85, 0.75, 0.5))
	_scrap_label.position = Vector2(20, 24)
	_scrap_label.size = Vector2(220, 26)
	root.add_child(_scrap_label)

	_hint_label = _make_label("Room cleared! Head through the green door", 22, Color(0.5, 1.0, 0.6))
	_hint_label.position = Vector2(0, 128)
	_hint_label.size = Vector2(720, 30)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.visible = false
	root.add_child(_hint_label)

func _build_side_panels() -> void:
	_left_panel = PanelContainer.new()
	_stats_box = _panel_content(_left_panel, "STATS")
	_right_panel = PanelContainer.new()
	_perks_box = _panel_content(_right_panel, "PASSIVES")

func _panel_content(panel: PanelContainer, title: String) -> VBoxContainer:
	panel.visible = false
	add_child(panel)
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	var title_label := _make_label(title, 24, Color(1.0, 0.85, 0.4))
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title_label)
	return box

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

func _build_level_menu() -> void:
	_level_menu = _build_overlay()
	var panel := _add_center_panel(_level_menu)
	_perk_box = VBoxContainer.new()
	_perk_box.add_theme_constant_override("separation", 18)
	_perk_box.custom_minimum_size = Vector2(520, 0)
	panel.add_child(_perk_box)
	_level_title = _make_label("Level up!", 34, Color(1.0, 0.85, 0.4))
	_level_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_perk_box.add_child(_level_title)

func _build_game_over() -> void:
	_game_over = _build_overlay()
	var panel := _add_center_panel(_game_over)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	box.custom_minimum_size = Vector2(480, 0)
	panel.add_child(box)
	var title := _make_label("GAME OVER", 48, Color(1.0, 0.35, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_game_over_stage = _make_label("You reached Stage 1", 26, Color.WHITE)
	_game_over_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_game_over_stage)
	var btn := Button.new()
	btn.text = "Return to Camp (R)"
	btn.add_theme_font_size_override("font_size", 26)
	btn.custom_minimum_size = Vector2(0, 70)
	btn.pressed.connect(func () -> void: restart_requested.emit())
	box.add_child(btn)

func _build_camp_menus() -> void:
	_upgrade_menu = _build_overlay()
	var upgrade_panel := _add_center_panel(_upgrade_menu)
	_upgrade_box = VBoxContainer.new()
	_upgrade_box.add_theme_constant_override("separation", 14)
	_upgrade_box.custom_minimum_size = Vector2(540, 0)
	upgrade_panel.add_child(_upgrade_box)
	_upgrade_title = _make_label("UPGRADES", 32, Color(1.0, 0.85, 0.4))
	_upgrade_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_box.add_child(_upgrade_title)

	_switch_menu = _build_overlay()
	var switch_panel := _add_center_panel(_switch_menu)
	_switch_box = VBoxContainer.new()
	_switch_box.add_theme_constant_override("separation", 14)
	_switch_box.custom_minimum_size = Vector2(480, 0)
	switch_panel.add_child(_switch_box)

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

func _build_overlay() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	return overlay

func _add_center_panel(overlay: Control) -> MarginContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 28)
	panel.add_child(margin)
	return margin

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
