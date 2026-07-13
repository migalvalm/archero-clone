class_name CharacterSprites
extends RefCounted
## Builds a SpriteFrames per character class from the isometric sheets in
## assets/character/<class> (folder names match the survivor ids in main.gd).
## Each sheet is a grid of 128x128 frames — 8 rows of facing directions
## rotating clockwise from East (row 0 = E, 2 = S, 4 = W, 6 = N); the column
## count varies per sheet (most are 14, some punch sheets are 15) so it is
## derived from the texture width.

const FRAME_SIZE := 128
const DIRECTIONS := 8

const SHEETS := {
	"idle": "Idle.png",
	"run": "Run.png",
	"attack": "Attack1.png",  # Bow shot.
	"attack2": "Attack2.png",  # Glove punches — strikes alternate between these two.
	"attack3": "Attack3.png",
	"die": "Die.png",
}
const LOOPING := ["idle", "run"]

static var _frames_by_class := {}

static func get_frames(character_class: String) -> SpriteFrames:
	if character_class not in _frames_by_class:
		_frames_by_class[character_class] = _build(character_class)
	return _frames_by_class[character_class]

static func _build(character_class: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim_name: String in SHEETS:
		var tex: Texture2D = load("res://assets/character/%s/%s" % [character_class, SHEETS[anim_name]])
		var columns := tex.get_width() / FRAME_SIZE
		for dir in DIRECTIONS:
			var full := "%s_%d" % [anim_name, dir]
			frames.add_animation(full)
			frames.set_animation_speed(full, 18.0)
			frames.set_animation_loop(full, anim_name in LOOPING)
			for col in columns:
				var frame := AtlasTexture.new()
				frame.atlas = tex
				frame.region = Rect2(col * FRAME_SIZE, dir * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
				frames.add_frame(full, frame)
	return frames

## Maps a screen-space vector to a direction row (0-7).
## Vector2.angle() is measured from +X toward +Y (down), matching the
## clockwise-from-East row order of the sheets.
static func dir_index(v: Vector2) -> int:
	return wrapi(roundi(v.angle() / (PI / 4.0)), 0, DIRECTIONS)
