class_name Player
extends CharacterBody2D

signal died

var survivor: SurvivorClass
var weapon: WeaponDef
var move_speed := 320.0
var max_hp := 100.0
var hp := 100.0
var damage := 12.0
var attack_interval := 0.25
var multishot := 1
var pierce := 0

var _attack_cd := 0.0
var _invuln := 0.0
var _aim_dir := Vector2.UP
var _lunge_vel := Vector2.ZERO
var _punch_left := false
var _sprite: AnimatedSprite2D

func _init(p_survivor: SurvivorClass) -> void:
	survivor = p_survivor
	weapon = p_survivor.weapon
	add_to_group("player")
	collision_layer = 1
	collision_mask = 2 | 16
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 20.0
	shape.shape = circle
	add_child(shape)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = CharacterSprites.get_frames(survivor.id)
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
	_lunge_vel = _lunge_vel.move_toward(Vector2.ZERO, weapon.lunge_decel * delta)
	velocity = input_dir * move_speed + _lunge_vel
	move_and_slide()
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	if input_dir != Vector2.ZERO:
		_aim_dir = input_dir.normalized()
	elif _attack_cd == 0.0:
		if weapon.kind == WeaponDef.Kind.MELEE:
			_melee_strike()
		else:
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
		var spread := (i - (multishot - 1) * 0.5) * weapon.spread_step
		var dir := _aim_dir.rotated(spread)
		var arrow := Projectile.create(true, damage, dir * weapon.projectile_speed, pierce)
		arrow.position = global_position + dir * weapon.muzzle_offset
		get_parent().add_child(arrow)

func _melee_strike() -> void:
	# Glove behavior: no swinging at air — only attack once something is in reach.
	var target := _nearest_enemy()
	if target == null:
		return
	var to_target := target.global_position - global_position
	if to_target.length() > weapon.trigger_range:
		return
	_aim_dir = to_target.normalized()
	_attack_cd = attack_interval
	_sprite.stop()
	# Alternate the two punch sheets for a jab/cross combo feel.
	_punch_left = not _punch_left
	var punch_anim := "attack2" if _punch_left else "attack3"
	_sprite.play("%s_%d" % [punch_anim, CharacterSprites.dir_index(_aim_dir)])
	_lunge_vel = _aim_dir * weapon.lunge_speed
	var arc_cos := cos(weapon.arc * 0.5)
	for e in get_tree().get_nodes_in_group("enemies"):
		var to_e: Vector2 = e.global_position - global_position
		var dist := to_e.length()
		if dist <= weapon.hit_range and (dist < 1.0 or to_e.normalized().dot(_aim_dir) >= arc_cos):
			e.take_damage(damage)
	add_child(MeleeSlash.create(_aim_dir, weapon.hit_range, weapon.arc))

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

## Called on room/camp transitions so a mid-punch lunge doesn't carry over.
func reset_motion() -> void:
	velocity = Vector2.ZERO
	_lunge_vel = Vector2.ZERO

func apply_perk(perk: PerkDef) -> void:
	match perk.effect:
		PerkDef.Effect.ATTACK_SPEED_MULT:
			attack_interval *= perk.magnitude
		PerkDef.Effect.DAMAGE_MULT:
			damage *= perk.magnitude
		PerkDef.Effect.MULTISHOT_ADD:
			multishot += int(perk.magnitude)
		PerkDef.Effect.PIERCE_ADD:
			pierce += int(perk.magnitude)
		PerkDef.Effect.MAX_HP_ADD:
			max_hp += perk.magnitude
			hp += perk.magnitude
		PerkDef.Effect.MOVE_SPEED_MULT:
			move_speed *= perk.magnitude
		PerkDef.Effect.HEAL_FULL:
			hp = max_hp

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
