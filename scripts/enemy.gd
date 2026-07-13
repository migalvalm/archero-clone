class_name Enemy
extends CharacterBody2D

signal died(xp_value: int)

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HIT_SPLASH_SCENE := preload("res://scenes/hit_splash.tscn")

const SPRITE_SCALE := 1.4  # Matches the player; the sheets share one pixel scale.
const FEET_BELOW_CENTER := 0.24  # Feet sit ~24% of a frame below its center.
const HEAD_ABOVE_GROUND := 0.35  # Head tops out ~35% of a frame above the feet.

var def: EnemyDef
var max_hp := 26.0
var hp := 26.0
var speed := 140.0
var contact_damage := 10.0
var xp_value := 3
var radius := 18.0

var _touch_cd := 0.0
var _shoot_cd := 2.0
var _sprite: AnimatedSprite2D
var _sprite_folder := ""
var _frame_size := 128
var _facing := Vector2.DOWN
var _dying := false

## Call between instantiate() and add_child(); only stores data.
func configure(p_def: EnemyDef, stage: int) -> void:
	def = p_def
	max_hp = p_def.base_hp * (1.0 + p_def.hp_scale_per_stage * (stage - 1))
	hp = max_hp
	speed = randf_range(p_def.speed_min, p_def.speed_max)
	contact_damage = p_def.contact_damage_base + p_def.contact_damage_per_stage * (stage - 1)
	xp_value = p_def.xp_value
	radius = p_def.radius
	_sprite_folder = p_def.sprite_folders[randi() % p_def.sprite_folders.size()]

func _ready() -> void:
	# The scene's shape is local-to-scene, so this doesn't touch other enemies.
	($CollisionShape2D.shape as CircleShape2D).radius = radius
	_shoot_cd = randf_range(1.2, 2.2)
	_sprite = $Sprite
	_sprite.sprite_frames = CharacterSprites.get_enemy_frames(_sprite_folder)
	_frame_size = _sprite.sprite_frames.get_frame_texture("idle_0", 0).get_height()
	_sprite.scale = Vector2.ONE * SPRITE_SCALE
	# Anchor the feet on the ground point the shadow is drawn at.
	_sprite.offset = Vector2(
		0.0, radius * 0.6 / SPRITE_SCALE - _frame_size * FEET_BELOW_CENTER
	)
	_sprite.play("idle_%d" % CharacterSprites.dir_index(_facing))

func _physics_process(delta: float) -> void:
	if _dying:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.hp <= 0.0:
		velocity = Vector2.ZERO
		_play_if_new("idle_%d" % CharacterSprites.dir_index(_facing))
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
			_facing = dir
			_sprite.stop()
			_sprite.play("attack_%d" % CharacterSprites.dir_index(dir))
	move_and_slide()
	_facing = velocity if velocity != Vector2.ZERO else dir
	_update_animation()
	_touch_cd = maxf(_touch_cd - delta, 0.0)
	if _touch_cd == 0.0 and dist < radius + 26.0:
		player.take_damage(contact_damage)
		_touch_cd = 0.9

func _update_animation() -> void:
	if _sprite.animation.begins_with("attack") and _sprite.is_playing():
		return  # Let the spit animation finish.
	if velocity != Vector2.ZERO:
		_play_if_new("run_%d" % CharacterSprites.dir_index(velocity))
	else:
		_play_if_new("idle_%d" % CharacterSprites.dir_index(_facing))

func _play_if_new(anim: String) -> void:
	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)

func take_damage(amount: float) -> void:
	if hp <= 0.0:
		return  # Already dead; a second projectile can still hit in the same frame.
	hp -= amount
	_spawn_splash()
	modulate = Color(3.0, 3.0, 3.0)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)
	queue_redraw()
	if hp <= 0.0:
		_die()

## Bursts blood (acid for the radioactive shooter) at the enemy's feet; the
## splash lingers as a ground stain until the room is torn down.
func _spawn_splash() -> void:
	var splash: HitSplash = HIT_SPLASH_SCENE.instantiate()
	splash.configure(def.hit_splash, SPRITE_SCALE * radius / 18.0)
	splash.position = global_position + Vector2(
		randf_range(-radius * 0.4, radius * 0.4),
		radius * 0.6 + randf_range(-radius * 0.2, radius * 0.2)
	)
	get_parent().add_child(splash)

func _die() -> void:
	_dying = true
	died.emit(xp_value)
	# The corpse lingers for the death animation but is out of play: no
	# collisions, no contact damage, and the player stops targeting it.
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	queue_redraw()  # Drop the health bar.
	_sprite.stop()
	_sprite.play("die_%d" % CharacterSprites.dir_index(_facing))
	# die_* doesn't loop, so the sprite freezes on the last frame; the corpse
	# stays on the floor until the room is torn down.

func _draw() -> void:
	var ground := Vector2(0.0, radius * 0.6)
	Iso.draw_shadow(self, ground, radius * 1.15)
	if _dying or hp >= max_hp:
		return
	var w := radius * 2.0
	var y := ground.y - _frame_size * HEAD_ABOVE_GROUND * SPRITE_SCALE - 12.0
	draw_rect(Rect2(-radius, y, w, 6.0), Color(0.1, 0.1, 0.1, 0.8))
	draw_rect(Rect2(-radius, y, w * clampf(hp / max_hp, 0.0, 1.0), 6.0), Color(0.35, 0.9, 0.35))
