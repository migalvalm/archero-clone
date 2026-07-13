class_name WeaponDef
extends Resource
## Weapon behavior parameters. RANGED weapons fire projectiles; MELEE weapons
## strike everything in a frontal arc and lunge into the hit (Archero glove
## style) — they only swing when an enemy is within trigger_range.

enum Kind { RANGED, MELEE }

@export var id: StringName = &""
@export var display_name := ""
@export var kind := Kind.RANGED

@export_group("Ranged")
@export var projectile_speed := 620.0
@export var spread_step := 0.16  # Radians between arrows in a multishot volley.
@export var muzzle_offset := 50.0

@export_group("Melee")
@export var trigger_range := 160.0  # An enemy must be this close before a swing.
@export var hit_range := 185.0  # Slightly beyond trigger range so the lunge never whiffs.
@export var arc := PI * 0.62  # Frontal arc; every enemy inside it is hit.
@export var lunge_speed := 420.0
@export var lunge_decel := 2600.0
