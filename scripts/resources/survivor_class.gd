class_name SurvivorClass
extends Resource
## A playable class: base stats plus the weapon it fights with. The id also
## keys the animation sheet folder under assets/character/<id>.

@export var id: StringName = &""
@export var display_name := ""
@export var description := ""
@export var weapon: WeaponDef
@export var damage := 10.0
@export var max_hp := 100.0
@export var attack_interval := 0.5
@export var move_speed := 320.0
