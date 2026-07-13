class_name EnemyDef
extends Resource
## An enemy archetype. Per-stage scaling: hp is multiplied by
## 1 + hp_scale_per_stage * (stage - 1); contact damage gains
## contact_damage_per_stage * (stage - 1). Speed is rolled per instance
## between speed_min and speed_max.

@export var id: StringName = &""
@export var base_hp := 26.0
@export var hp_scale_per_stage := 0.18
@export var speed_min := 140.0
@export var speed_max := 140.0
@export var contact_damage_base := 10.0
@export var contact_damage_per_stage := 2.0
@export var xp_value := 3
@export var radius := 18.0
## Sprite-sheet folder names under assets/enemies; each spawn picks one at random.
@export var sprite_folders: PackedStringArray = []
## Splash folder under assets/enemies burst on every hit (e.g. "Blood", "Acid").
@export var hit_splash := "Blood"
@export var kites := false  # Keeps its distance from the player instead of chasing.
@export var shoots := false
@export var shot_speed := 370.0
@export var shot_interval_min := 1.4
@export var shot_interval_max := 2.1
