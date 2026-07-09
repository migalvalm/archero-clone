class_name IsoBlock
extends StaticBody2D
## An isometric cube obstacle. Origin is the center of its base diamond,
## which is also its collision footprint (entities can stand "behind" it
## visually thanks to Y-sorting).

var half_w := 60.0
var height := 66.0
var color := Color(0.38, 0.36, 0.44)

static func create(p_half_w: float, p_height: float) -> IsoBlock:
	var b := IsoBlock.new()
	b.half_w = p_half_w
	b.height = p_height
	return b

func _init() -> void:
	collision_layer = 16
	collision_mask = 0

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var poly := ConvexPolygonShape2D.new()
	poly.points = Iso.diamond(Vector2.ZERO, half_w)
	shape.shape = poly
	add_child(shape)

func _draw() -> void:
	Iso.draw_cube(self, Vector2.ZERO, half_w, height, color)
