class_name Iso
extends RefCounted
## Shared helpers for drawing isometric shapes (2:1 diamond proportions).
## The game world stays in plain screen space; these only affect visuals.

const TILE_W := 80.0
const TILE_H := 40.0

## Diamond (iso "square") centered on `center`, `half_w` wide, 2:1 aspect.
## Points ordered N, E, S, W.
static func diamond(center: Vector2, half_w: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0.0, -half_w * 0.5),
		center + Vector2(half_w, 0.0),
		center + Vector2(0.0, half_w * 0.5),
		center + Vector2(-half_w, 0.0),
	])

static func ellipse(center: Vector2, rx: float, ry: float, steps := 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in steps:
		var t := TAU * float(k) / float(steps)
		pts.append(center + Vector2(cos(t) * rx, sin(t) * ry))
	return pts

static func draw_shadow(ci: CanvasItem, center: Vector2, rx: float) -> void:
	ci.draw_colored_polygon(ellipse(center, rx, rx * 0.5), Color(0.0, 0.0, 0.0, 0.25))

## Cube standing on the ground at `ground` (center of its base diamond).
## Light comes from the upper left: top brightest, SW face mid, SE face darkest.
static func draw_cube(ci: CanvasItem, ground: Vector2, half_w: float, height: float, color: Color) -> void:
	var g := diamond(ground, half_w)
	var t := diamond(ground + Vector2(0.0, -height), half_w)
	ci.draw_colored_polygon(PackedVector2Array([g[3], g[2], t[2], t[3]]), color.darkened(0.2))
	ci.draw_colored_polygon(PackedVector2Array([g[2], g[1], t[1], t[2]]), color.darkened(0.42))
	ci.draw_colored_polygon(t, color.lightened(0.12))
	ci.draw_polyline(PackedVector2Array([t[0], t[1], t[2], t[3], t[0]]), color.darkened(0.55), 2.0, true)
