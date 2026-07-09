class_name Enemy
extends CharacterBody2D

enum Kind { CHASER, SHOOTER, ELITE }

signal died(xp_value: int)

var kind := Kind.CHASER
var max_hp := 26.0
var hp := 26.0
var speed := 140.0
var contact_damage := 10.0
var xp_value := 3
var radius := 18.0
var color := Color(0.9, 0.35, 0.3)

var _touch_cd := 0.0
var _shoot_cd := 2.0

static func create(p_kind: Kind, stage: int) -> Enemy:
	var e := Enemy.new()
	e.kind = p_kind
	var scale_f := 1.0 + 0.18 * (stage - 1)
	match p_kind:
		Kind.CHASER:
			e.max_hp = 26.0 * scale_f
			e.speed = randf_range(120.0, 165.0)
			e.contact_damage = 10.0 + 2.0 * (stage - 1)
			e.xp_value = 3
			e.radius = 18.0
			e.color = Color(0.9, 0.35, 0.3)
		Kind.SHOOTER:
			e.max_hp = 20.0 * scale_f
			e.speed = 105.0
			e.contact_damage = 9.0 + 2.0 * (stage - 1)
			e.xp_value = 4
			e.radius = 16.0
			e.color = Color(0.75, 0.4, 0.9)
		Kind.ELITE:
			e.max_hp = 130.0 * scale_f
			e.speed = 90.0
			e.contact_damage = 22.0 + 3.0 * (stage - 1)
			e.xp_value = 15
			e.radius = 30.0
			e.color = Color(0.65, 0.13, 0.13)
	e.hp = e.max_hp
	return e

func _init() -> void:
	add_to_group("enemies")
	collision_layer = 2
	collision_mask = 1 | 2 | 16

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)
	_shoot_cd = randf_range(1.2, 2.2)

func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.hp <= 0.0:
		return
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	var dir := to_player.normalized()
	match kind:
		Kind.CHASER, Kind.ELITE:
			velocity = dir * speed
		Kind.SHOOTER:
			if dist > 330.0:
				velocity = dir * speed
			elif dist < 230.0:
				velocity = -dir * speed
			else:
				velocity = dir.orthogonal() * speed * 0.4
			_shoot_cd -= delta
			if _shoot_cd <= 0.0:
				_shoot_cd = randf_range(1.4, 2.1)
				var bullet := Projectile.create(false, contact_damage, dir * 370.0, 0)
				bullet.position = global_position + dir * (radius + 10.0)
				get_parent().add_child(bullet)
	move_and_slide()
	_touch_cd = maxf(_touch_cd - delta, 0.0)
	if _touch_cd == 0.0 and dist < radius + 26.0:
		player.take_damage(contact_damage)
		_touch_cd = 0.9

func take_damage(amount: float) -> void:
	if hp <= 0.0:
		return  # Already dead; a second projectile can still hit in the same frame.
	hp -= amount
	modulate = Color(3.0, 3.0, 3.0)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)
	queue_redraw()
	if hp <= 0.0:
		died.emit(xp_value)
		queue_free()

func _draw() -> void:
	var ground := Vector2(0.0, radius * 0.6)
	Iso.draw_shadow(self, ground, radius * 1.15)
	var top_y := 0.0
	match kind:
		Kind.CHASER, Kind.ELITE:
			var height := radius * 1.5
			Iso.draw_cube(self, ground, radius, height, color)
			top_y = ground.y - height - radius * 0.5
			draw_circle(Vector2(-radius * 0.32, -radius * 0.25), radius * 0.16, Color.WHITE)
			draw_circle(Vector2(radius * 0.32, -radius * 0.25), radius * 0.16, Color.WHITE)
		Kind.SHOOTER:
			var body_c := Vector2(0.0, -radius * 0.35)
			draw_circle(body_c, radius, color)
			draw_arc(body_c, radius, 0.0, TAU, 24, color.darkened(0.4), 3.0)
			draw_circle(body_c + Vector2(-radius * 0.3, -radius * 0.3), radius * 0.35, color.lightened(0.25))
			draw_circle(body_c + Vector2(0.0, radius * 0.15), 5.0, Color.WHITE)
			top_y = body_c.y - radius
	if hp < max_hp:
		var w := radius * 2.0
		var y := top_y - 12.0
		draw_rect(Rect2(-radius, y, w, 6.0), Color(0.1, 0.1, 0.1, 0.8))
		draw_rect(Rect2(-radius, y, w * clampf(hp / max_hp, 0.0, 1.0), 6.0), Color(0.35, 0.9, 0.35))
