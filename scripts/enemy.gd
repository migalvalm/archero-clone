class_name Enemy
extends CharacterBody2D

signal died(xp_value: int)

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")

var def: EnemyDef
var max_hp := 26.0
var hp := 26.0
var speed := 140.0
var contact_damage := 10.0
var xp_value := 3
var radius := 18.0

var _touch_cd := 0.0
var _shoot_cd := 2.0

## Call between instantiate() and add_child(); only stores data.
func configure(p_def: EnemyDef, stage: int) -> void:
	def = p_def
	max_hp = p_def.base_hp * (1.0 + p_def.hp_scale_per_stage * (stage - 1))
	hp = max_hp
	speed = randf_range(p_def.speed_min, p_def.speed_max)
	contact_damage = p_def.contact_damage_base + p_def.contact_damage_per_stage * (stage - 1)
	xp_value = p_def.xp_value
	radius = p_def.radius

func _ready() -> void:
	# The scene's shape is local-to-scene, so this doesn't touch other enemies.
	($CollisionShape2D.shape as CircleShape2D).radius = radius
	_shoot_cd = randf_range(1.2, 2.2)

func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.hp <= 0.0:
		return
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	var dir := to_player.normalized()
	if def.kites:
		if dist > 330.0:
			velocity = dir * speed
		elif dist < 230.0:
			velocity = -dir * speed
		else:
			velocity = dir.orthogonal() * speed * 0.4
	else:
		velocity = dir * speed
	if def.shoots:
		_shoot_cd -= delta
		if _shoot_cd <= 0.0:
			_shoot_cd = randf_range(def.shot_interval_min, def.shot_interval_max)
			var bullet: Projectile = PROJECTILE_SCENE.instantiate()
			bullet.configure(false, contact_damage, dir * def.shot_speed, 0)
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
	var color := def.color
	var top_y := 0.0
	match def.shape:
		EnemyDef.Shape.CUBE:
			var height := radius * 1.5
			Iso.draw_cube(self, ground, radius, height, color)
			top_y = ground.y - height - radius * 0.5
			draw_circle(Vector2(-radius * 0.32, -radius * 0.25), radius * 0.16, Color.WHITE)
			draw_circle(Vector2(radius * 0.32, -radius * 0.25), radius * 0.16, Color.WHITE)
		EnemyDef.Shape.ORB:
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
