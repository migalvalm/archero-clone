class_name Room
extends Node2D
## An isometric arena: a rectangle with 2:1 diamond-cut corners, iso-tiled
## floor, raised back walls, and cube obstacles. Gameplay coordinates stay in
## plain screen space — only the visuals are isometric.

signal cleared
signal exit_entered
signal enemy_killed(xp_value: int)

const LEFT := 40.0
const RIGHT := 680.0
const TOP := 230.0
const BOTTOM := 1230.0
const WALL := 40.0
const CUT_X := 160.0
const CUT_Y := 80.0
const WALL_HEIGHT := 46.0
const DOOR_HALF := 70.0
const PLAYER_SPAWN := Vector2(360.0, 1100.0)
const CENTER := Vector2(360.0, 730.0)

const FLOOR_COLOR := Color(0.13, 0.14, 0.17)
const WALL_COLOR := Color(0.3, 0.29, 0.36)

var stage := 1
var enemies_alive := 0
var door_open := false

var _bounds: PackedVector2Array
var _obstacle_rects: Array[Rect2] = []
var _door_rect := Rect2(360.0 - DOOR_HALF, TOP - WALL, DOOR_HALF * 2.0, WALL)
var _door_block: StaticBody2D
var _floor: Node2D

func setup(p_stage: int) -> void:
	stage = p_stage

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
	_build_obstacles()
	_build_door()
	_spawn_enemies()

func _build_floor() -> void:
	# The floor is a separate child at y=0 so Y-sorting keeps it under
	# everything that stands on it.
	_floor = Node2D.new()
	_floor.draw.connect(_draw_floor)
	add_child(_floor)
	_floor.queue_redraw()

func _build_walls() -> void:
	var rects := [
		Rect2(LEFT - WALL, TOP - WALL, 360.0 - DOOR_HALF - (LEFT - WALL), WALL),
		Rect2(360.0 + DOOR_HALF, TOP - WALL, RIGHT + WALL - (360.0 + DOOR_HALF), WALL),
		Rect2(LEFT - WALL, BOTTOM, RIGHT - LEFT + WALL * 2.0, WALL),
		Rect2(LEFT - WALL, TOP - WALL, WALL, BOTTOM - TOP + WALL * 2.0),
		Rect2(RIGHT, TOP - WALL, WALL, BOTTOM - TOP + WALL * 2.0),
	]
	for r in rects:
		_add_static_rect(r)
	# Diamond-cut corners (2:1 slope, matching the iso grid).
	_add_static_triangle([Vector2(LEFT, TOP), Vector2(LEFT + CUT_X, TOP), Vector2(LEFT, TOP + CUT_Y)])
	_add_static_triangle([Vector2(RIGHT, TOP), Vector2(RIGHT - CUT_X, TOP), Vector2(RIGHT, TOP + CUT_Y)])
	_add_static_triangle([Vector2(LEFT, BOTTOM), Vector2(LEFT + CUT_X, BOTTOM), Vector2(LEFT, BOTTOM - CUT_Y)])
	_add_static_triangle([Vector2(RIGHT, BOTTOM), Vector2(RIGHT - CUT_X, BOTTOM), Vector2(RIGHT, BOTTOM - CUT_Y)])

func _build_obstacles() -> void:
	var count := randi_range(2, 4)
	var attempts := 0
	while _obstacle_rects.size() < count and attempts < 60:
		attempts += 1
		# Snap obstacles to iso tile centers so they sit on the floor grid.
		var i := randi_range(-7, 7)
		var j := randi_range(-7, 7)
		var pos := CENTER + Vector2((i - j) * Iso.TILE_W * 0.5, (i + j) * Iso.TILE_H * 0.5)
		var half_w := 40.0 if randf() < 0.5 else 60.0
		if pos.y < TOP + 140.0 or pos.y > BOTTOM - 280.0:
			continue
		if pos.distance_to(PLAYER_SPAWN) < 240.0:
			continue
		var inside := true
		for corner in Iso.diamond(pos, half_w + 20.0):
			if not Geometry2D.is_point_in_polygon(corner, _bounds):
				inside = false
				break
		if not inside:
			continue
		var footprint := Rect2(pos - Vector2(half_w, half_w * 0.5), Vector2(half_w * 2.0, half_w))
		var overlaps := false
		for other in _obstacle_rects:
			if footprint.grow(70.0).intersects(other):
				overlaps = true
				break
		if overlaps:
			continue
		var block := IsoBlock.create(half_w, half_w * 1.1 + randf_range(0.0, 14.0))
		block.position = pos
		add_child(block)
		_obstacle_rects.append(footprint)

func _build_door() -> void:
	_door_block = _add_static_rect(_door_rect)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = _door_rect.size + Vector2(0.0, 30.0)
	shape.shape = rs
	area.add_child(shape)
	area.position = _door_rect.get_center()
	area.body_entered.connect(_on_door_body_entered)
	add_child(area)

func _add_static_rect(rect: Rect2) -> StaticBody2D:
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
	return body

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

func _spawn_enemies() -> void:
	var total := mini(3 + stage, 12)
	var shooters := clampi(roundi(total * 0.3), 1 if stage >= 2 else 0, 6)
	var kinds: Array = []
	for i in total - shooters:
		kinds.append(Enemy.Kind.CHASER)
	for i in shooters:
		kinds.append(Enemy.Kind.SHOOTER)
	if stage % 5 == 0:
		kinds.append(Enemy.Kind.ELITE)
	for k in kinds:
		var e := Enemy.create(k, stage)
		e.position = _find_spawn_pos(e.radius)
		e.died.connect(_on_enemy_died)
		add_child(e)
		enemies_alive += 1

func _find_spawn_pos(enemy_radius: float) -> Vector2:
	for attempt in 50:
		var pos := Vector2(
			randf_range(LEFT + 50.0, RIGHT - 50.0),
			randf_range(TOP + 50.0, BOTTOM - 380.0)
		)
		if not Geometry2D.is_point_in_polygon(pos, _bounds):
			continue
		if pos.distance_to(PLAYER_SPAWN) < 340.0:
			continue
		var inside := false
		for o in _obstacle_rects:
			if o.grow(enemy_radius + 14.0).has_point(pos):
				inside = true
				break
		if not inside:
			return pos
	return Vector2(360.0, TOP + 140.0)

func _on_enemy_died(xp_value: int) -> void:
	enemies_alive -= 1
	enemy_killed.emit(xp_value)
	if enemies_alive <= 0:
		_open_door()

func _open_door() -> void:
	if door_open:
		return
	door_open = true
	_door_block.queue_free()
	_floor.queue_redraw()
	cleared.emit()

func _on_door_body_entered(body: Node) -> void:
	if door_open and body is Player:
		exit_entered.emit()

func _draw_floor() -> void:
	_floor.draw_colored_polygon(_bounds, FLOOR_COLOR)
	# Iso checkerboard, clipped to the arena bounds.
	for i in range(-17, 18):
		for j in range(-17, 18):
			if posmod(i + j, 2) != 0:
				continue
			var c := CENTER + Vector2((i - j) * Iso.TILE_W * 0.5, (i + j) * Iso.TILE_H * 0.5)
			if not Geometry2D.is_point_in_polygon(c, _bounds):
				continue
			_floor.draw_colored_polygon(Iso.diamond(c, Iso.TILE_W * 0.5), Color(1, 1, 1, 0.025))
	# Raised back walls along the upper edges, with a gap for the door.
	var up := Vector2(0.0, -WALL_HEIGHT)
	var back_edges := [
		[Vector2(LEFT, TOP + CUT_Y), Vector2(LEFT + CUT_X, TOP)],
		[Vector2(LEFT + CUT_X, TOP), Vector2(360.0 - DOOR_HALF, TOP)],
		[Vector2(360.0 + DOOR_HALF, TOP), Vector2(RIGHT - CUT_X, TOP)],
		[Vector2(RIGHT - CUT_X, TOP), Vector2(RIGHT, TOP + CUT_Y)],
	]
	for edge in back_edges:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		_floor.draw_colored_polygon(PackedVector2Array([a, b, b + up, a + up]), WALL_COLOR)
		_floor.draw_line(a + up, b + up, WALL_COLOR.lightened(0.25), 3.0)
	# Door panel in the wall gap.
	var da := Vector2(360.0 - DOOR_HALF, TOP)
	var db := Vector2(360.0 + DOOR_HALF, TOP)
	var door_color := Color(0.25, 0.85, 0.4) if door_open else Color(0.5, 0.22, 0.2)
	_floor.draw_colored_polygon(PackedVector2Array([da, db, db + up, da + up]), door_color)
	if door_open:
		_floor.draw_colored_polygon(Iso.diamond(Vector2(360.0, TOP + 22.0), 55.0), Color(0.25, 0.85, 0.4, 0.25))
	# Front rim along the lower edges so the floor reads as a raised platform.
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
	_floor.draw_polyline(_bounds + PackedVector2Array([_bounds[0]]), Color(0.05, 0.05, 0.07), 4.0, true)
