class_name MeleeSlash
extends Node2D
## Short-lived arc flash shown where a glove strike lands. Added as a child of
## the player so it rides along with the punch lunge.

const LIFETIME := 0.18

var _dir := Vector2.RIGHT
var _reach := 185.0
var _arc := PI * 0.62

## Call between instantiate() and add_child(); only stores data.
func configure(dir: Vector2, reach: float, arc: float) -> void:
	_dir = dir
	_reach = reach
	_arc = arc

func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, LIFETIME)
	tween.tween_callback(queue_free)

func _draw() -> void:
	var start := _dir.angle() - _arc * 0.5
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 13:
		points.append(Vector2.from_angle(start + _arc * i / 12.0) * _reach)
	draw_colored_polygon(points, Color(1.0, 0.9, 0.5, 0.3))
	draw_arc(Vector2.ZERO, _reach * 0.94, start, start + _arc, 20, Color(1.0, 0.95, 0.7, 0.8), 5.0)
