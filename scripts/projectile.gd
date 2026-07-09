class_name Projectile
extends Area2D

var damage := 10.0
var vel := Vector2.ZERO
var from_player := true
var pierce := 0

var _life := 2.5

static func create(p_from_player: bool, p_damage: float, p_vel: Vector2, p_pierce: int) -> Projectile:
	var p := Projectile.new()
	p.from_player = p_from_player
	p.damage = p_damage
	p.vel = p_vel
	p.pierce = p_pierce
	return p

func _init() -> void:
	add_to_group("projectiles")
	collision_layer = 0
	body_entered.connect(_on_body_entered)

func _ready() -> void:
	collision_mask = (2 if from_player else 1) | 16
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7.0
	shape.shape = circle
	add_child(shape)

func _physics_process(delta: float) -> void:
	position += vel * delta
	_life -= delta
	if _life <= 0.0:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if from_player and body is Enemy:
		body.take_damage(damage)
		pierce -= 1
		if pierce < 0:
			queue_free()
	elif not from_player and body is Player:
		body.take_damage(damage)
		queue_free()
	elif body is StaticBody2D:
		queue_free()

func _draw() -> void:
	var dir := vel.normalized()
	if from_player:
		draw_line(-dir * 10.0, dir * 6.0, Color(1.0, 0.9, 0.4), 4.0)
		draw_circle(dir * 8.0, 4.0, Color(1.0, 0.95, 0.6))
	else:
		draw_circle(Vector2.ZERO, 7.0, Color(1.0, 0.55, 0.2))
		draw_circle(Vector2.ZERO, 4.0, Color(1.0, 0.8, 0.4))
