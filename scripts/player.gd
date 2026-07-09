class_name Player
extends CharacterBody2D

signal died

var move_speed := 320.0
var max_hp := 100.0
var hp := 100.0
var damage := 12.0
var attack_interval := 0.25
var multishot := 1
var pierce := 0
var arrow_speed := 620.0

var _attack_cd := 0.0
var _invuln := 0.0
var _aim_dir := Vector2.UP
var _sprite: AnimatedSprite2D

func _init() -> void:
	add_to_group("player")
	collision_layer = 1
	collision_mask = 2 | 16
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 20.0
	shape.shape = circle
	add_child(shape)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = CharacterSprites.get_frames()
	_sprite.scale = Vector2(1.4, 1.4)
	_sprite.offset = Vector2(0, -12)
	add_child(_sprite)

func _ready() -> void:
	_sprite.play("idle_%d" % CharacterSprites.dir_index(_aim_dir))

func _physics_process(delta: float) -> void:
	if hp <= 0.0:
		velocity = Vector2.ZERO
		return
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_dir * move_speed
	move_and_slide()
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	if input_dir != Vector2.ZERO:
		_aim_dir = input_dir.normalized()
	elif _attack_cd == 0.0:
		_shoot_nearest()
	_update_animation(input_dir)

func _update_animation(input_dir: Vector2) -> void:
	if input_dir != Vector2.ZERO:
		_play_if_new("run_%d" % CharacterSprites.dir_index(velocity))
	elif _sprite.animation.begins_with("attack") and _sprite.is_playing():
		pass  # Let the attack volley animation finish.
	else:
		_play_if_new("idle_%d" % CharacterSprites.dir_index(_aim_dir))

func _play_if_new(anim: String) -> void:
	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)

func _shoot_nearest() -> void:
	var target := _nearest_enemy()
	if target == null:
		return
	_aim_dir = (target.global_position - global_position).normalized()
	_attack_cd = attack_interval
	_sprite.stop()
	_sprite.play("attack_%d" % CharacterSprites.dir_index(_aim_dir))
	for i in multishot:
		var spread := (i - (multishot - 1) * 0.5) * 0.16
		var dir := _aim_dir.rotated(spread)
		var arrow := Projectile.create(true, damage, dir * arrow_speed, pierce)
		arrow.position = global_position + dir * 50.0
		get_parent().add_child(arrow)

func _nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_dist := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: float = global_position.distance_squared_to(e.global_position)
		if d < best_dist:
			best_dist = d
			best = e
	return best

func face(dir: Vector2) -> void:
	_aim_dir = dir.normalized()

func set_tint(color: Color) -> void:
	# Tint the sprite, not the body: the damage flash animates body modulate.
	_sprite.modulate = color

func take_damage(amount: float) -> void:
	if _invuln > 0.0 or hp <= 0.0:
		return
	_invuln = 0.5
	hp = maxf(hp - amount, 0.0)
	modulate = Color(1.0, 0.35, 0.35)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.25)
	if hp <= 0.0:
		_sprite.stop()
		_sprite.play("die_%d" % CharacterSprites.dir_index(_aim_dir))
		died.emit()
