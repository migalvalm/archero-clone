class_name Camp
extends Node2D
## The campsite hub: no combat. Walk into the upgrade bench or a survivor to
## open the respective menu; walk through the gate to start an expedition.

signal exit_entered
signal upgrade_requested
signal switch_requested(survivor_id: String)

const LEFT := 100.0
const RIGHT := 620.0
const TOP := 360.0
const BOTTOM := 1100.0
const WALL := 40.0
const CUT_X := 120.0
const CUT_Y := 60.0
const WALL_HEIGHT := 40.0
const GATE_HALF := 70.0
const PLAYER_SPAWN := Vector2(360.0, 960.0)
const FIRE_POS := Vector2(360.0, 740.0)

const FLOOR_COLOR := Color(0.13, 0.16, 0.12)
const WALL_COLOR := Color(0.28, 0.3, 0.26)

const NPC_SPOTS := [Vector2(490.0, 820.0), Vector2(240.0, 680.0)]
const NPC_FACINGS := [3, 1]  # direction rows, so they don't all stand identically

var _npcs: Array[SurvivorClass] = []
var _bounds: PackedVector2Array
var _floor: Node2D
var _fire: Node2D
var _fire_phase := 0.0

func setup(npcs: Array[SurvivorClass]) -> void:
	_npcs = npcs

func _ready() -> void:
	y_sort_enabled = true
	_bounds = PackedVector2Array([
		Vector2(LEFT + CUT_X, TOP),
		Vector2(RIGHT - CUT_X, TOP),
		Vector2(RIGHT, TOP + CUT_Y),
		Vector2(RIGHT, BOTTOM - CUT_Y),
		Vector2(RIGHT - CUT_X, BOTTOM),
		Vector2(LEFT + CUT_X, BOTTOM),
		Vector2(LEFT, BOTTOM - CUT_Y),
		Vector2(LEFT, TOP + CUT_Y),
	])
	_build_floor()
	_build_walls()
	_build_props()
	_build_gate()
	_build_npcs()

func _process(delta: float) -> void:
	_fire_phase += delta
	_fire.queue_redraw()

func _build_floor() -> void:
	_floor = Node2D.new()
	_floor.draw.connect(_draw_floor)
	add_child(_floor)
	_floor.queue_redraw()

func _build_walls() -> void:
	var rects := [
		Rect2(LEFT - WALL, TOP - WALL, 360.0 - GATE_HALF - (LEFT - WALL), WALL),
		Rect2(360.0 + GATE_HALF, TOP - WALL, RIGHT + WALL - (360.0 + GATE_HALF), WALL),
		Rect2(LEFT - WALL, BOTTOM, RIGHT - LEFT + WALL * 2.0, WALL),
		Rect2(LEFT - WALL, TOP - WALL, WALL, BOTTOM - TOP + WALL * 2.0),
		Rect2(RIGHT, TOP - WALL, WALL, BOTTOM - TOP + WALL * 2.0),
	]
	for r in rects:
		_add_static_rect(r)
	_add_static_triangle([Vector2(LEFT, TOP), Vector2(LEFT + CUT_X, TOP), Vector2(LEFT, TOP + CUT_Y)])
	_add_static_triangle([Vector2(RIGHT, TOP), Vector2(RIGHT - CUT_X, TOP), Vector2(RIGHT, TOP + CUT_Y)])
	_add_static_triangle([Vector2(LEFT, BOTTOM), Vector2(LEFT + CUT_X, BOTTOM), Vector2(LEFT, BOTTOM - CUT_Y)])
	_add_static_triangle([Vector2(RIGHT, BOTTOM), Vector2(RIGHT - CUT_X, BOTTOM), Vector2(RIGHT, BOTTOM - CUT_Y)])

func _build_props() -> void:
	# Campfire: flickering flame drawn every frame, small collision so the
	# player walks around it, not through it.
	_fire = Node2D.new()
	_fire.position = FIRE_POS
	_fire.draw.connect(_draw_fire)
	add_child(_fire)
	var fire_body := StaticBody2D.new()
	fire_body.collision_layer = 16
	fire_body.collision_mask = 0
	var fire_shape := CollisionShape2D.new()
	var fire_circle := CircleShape2D.new()
	fire_circle.radius = 30.0
	fire_shape.shape = fire_circle
	fire_body.add_child(fire_shape)
	fire_body.position = FIRE_POS
	add_child(fire_body)
	# Tents.
	var tent_a := IsoBlock.create(70.0, 84.0)
	tent_a.color = Color(0.42, 0.33, 0.24)
	tent_a.position = Vector2(190.0, 540.0)
	add_child(tent_a)
	var tent_b := IsoBlock.create(56.0, 66.0)
	tent_b.color = Color(0.36, 0.31, 0.27)
	tent_b.position = Vector2(540.0, 580.0)
	add_child(tent_b)
	# Upgrade bench.
	var bench := IsoBlock.create(40.0, 36.0)
	bench.color = Color(0.35, 0.4, 0.48)
	bench.position = Vector2(160.0, 880.0)
	add_child(bench)
	_add_world_label("UPGRADES", Vector2(160.0, 820.0))
	_add_trigger(bench.position, 85.0, func(): upgrade_requested.emit())

func _build_gate() -> void:
	_add_world_label("EXPEDITION", Vector2(360.0, TOP - 64.0))
	_add_trigger(Vector2(360.0, TOP - 20.0), 0.0, func(): exit_entered.emit(),
		RectangleShape2D.new())

func _build_npcs() -> void:
	for i in _npcs.size():
		var s := _npcs[i]
		var spot: Vector2 = NPC_SPOTS[i % NPC_SPOTS.size()]
		var holder := Node2D.new()
		holder.position = spot
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = CharacterSprites.get_frames(s.id)
		sprite.scale = Vector2(1.4, 1.4)
		sprite.offset = Vector2(0, -12)
		sprite.play("idle_%d" % NPC_FACINGS[i % NPC_FACINGS.size()])
		holder.add_child(sprite)
		add_child(holder)
		_add_world_label(s.display_name, spot + Vector2(0.0, -104.0))
		_add_trigger(spot, 62.0, func(): switch_requested.emit(String(s.id)))

func _add_world_label(text: String, center: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.75))
	label.position = center - Vector2(90.0, 12.0)
	label.size = Vector2(180.0, 24.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)

func _add_trigger(pos: Vector2, radius: float, on_enter: Callable, rect_shape: RectangleShape2D = null) -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var shape := CollisionShape2D.new()
	if rect_shape != null:
		rect_shape.size = Vector2(GATE_HALF * 2.0, WALL + 30.0)
		shape.shape = rect_shape
	else:
		var circle := CircleShape2D.new()
		circle.radius = radius
		shape.shape = circle
	area.add_child(shape)
	area.position = pos
	area.body_entered.connect(func(body: Node) -> void:
		if body is Player:
			on_enter.call())
	add_child(area)

func _add_static_rect(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 16
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	shape.shape = rs
	body.add_child(shape)
	body.position = rect.get_center()
	add_child(body)

func _add_static_triangle(points: Array) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 16
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var poly := ConvexPolygonShape2D.new()
	poly.points = PackedVector2Array(points)
	shape.shape = poly
	body.add_child(shape)
	add_child(body)

func _draw_floor() -> void:
	_floor.draw_colored_polygon(_bounds, FLOOR_COLOR)
	var center := Vector2(360.0, (TOP + BOTTOM) * 0.5)
	for i in range(-14, 15):
		for j in range(-14, 15):
			if posmod(i + j, 2) != 0:
				continue
			var c := center + Vector2((i - j) * Iso.TILE_W * 0.5, (i + j) * Iso.TILE_H * 0.5)
			if not Geometry2D.is_point_in_polygon(c, _bounds):
				continue
			_floor.draw_colored_polygon(Iso.diamond(c, Iso.TILE_W * 0.5), Color(1, 1, 0.9, 0.03))
	var up := Vector2(0.0, -WALL_HEIGHT)
	var back_edges := [
		[Vector2(LEFT, TOP + CUT_Y), Vector2(LEFT + CUT_X, TOP)],
		[Vector2(LEFT + CUT_X, TOP), Vector2(360.0 - GATE_HALF, TOP)],
		[Vector2(360.0 + GATE_HALF, TOP), Vector2(RIGHT - CUT_X, TOP)],
		[Vector2(RIGHT - CUT_X, TOP), Vector2(RIGHT, TOP + CUT_Y)],
	]
	for edge in back_edges:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		_floor.draw_colored_polygon(PackedVector2Array([a, b, b + up, a + up]), WALL_COLOR)
		_floor.draw_line(a + up, b + up, WALL_COLOR.lightened(0.25), 3.0)
	# The expedition gate is always open.
	var ga := Vector2(360.0 - GATE_HALF, TOP)
	var gb := Vector2(360.0 + GATE_HALF, TOP)
	_floor.draw_colored_polygon(PackedVector2Array([ga, gb, gb + up, ga + up]), Color(0.25, 0.85, 0.4))
	_floor.draw_colored_polygon(Iso.diamond(Vector2(360.0, TOP + 22.0), 55.0), Color(0.25, 0.85, 0.4, 0.2))
	var down := Vector2(0.0, 14.0)
	var front_edges := [
		[Vector2(LEFT, BOTTOM - CUT_Y), Vector2(LEFT + CUT_X, BOTTOM)],
		[Vector2(LEFT + CUT_X, BOTTOM), Vector2(RIGHT - CUT_X, BOTTOM)],
		[Vector2(RIGHT - CUT_X, BOTTOM), Vector2(RIGHT, BOTTOM - CUT_Y)],
	]
	for edge in front_edges:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		_floor.draw_colored_polygon(PackedVector2Array([a, b, b + down, a + down]), FLOOR_COLOR.darkened(0.5))
	_floor.draw_polyline(_bounds + PackedVector2Array([_bounds[0]]), Color(0.05, 0.06, 0.04), 4.0, true)

func _draw_fire() -> void:
	var flicker := 0.85 + 0.15 * sin(_fire_phase * 9.0) + 0.08 * sin(_fire_phase * 23.0)
	_fire.draw_colored_polygon(Iso.ellipse(Vector2.ZERO, 95.0 * flicker, 48.0 * flicker), Color(1.0, 0.55, 0.15, 0.10))
	_fire.draw_colored_polygon(Iso.ellipse(Vector2.ZERO, 30.0, 15.0), Color(0.1, 0.08, 0.06))
	_fire.draw_line(Vector2(-26.0, 8.0), Vector2(22.0, 16.0), Color(0.35, 0.24, 0.15), 9.0)
	_fire.draw_line(Vector2(-22.0, 18.0), Vector2(26.0, 6.0), Color(0.3, 0.2, 0.12), 9.0)
	var h := 48.0 * flicker
	_fire.draw_colored_polygon(PackedVector2Array([
		Vector2(-15.0, 4.0), Vector2(-7.0, -12.0), Vector2(0.0, -h),
		Vector2(7.0, -14.0), Vector2(15.0, 4.0),
	]), Color(1.0, 0.55, 0.15))
	_fire.draw_colored_polygon(PackedVector2Array([
		Vector2(-8.0, 2.0), Vector2(0.0, -h * 0.55), Vector2(8.0, 2.0),
	]), Color(1.0, 0.85, 0.35))
