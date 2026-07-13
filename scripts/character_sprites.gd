class_name CharacterSprites
extends RefCounted
## Builds a SpriteFrames per animation-sheet folder: survivor classes from
## assets/character/<class> (folder names match the survivor ids in main.gd)
## and zombies from assets/enemies/<folder>. Each sheet is a grid of square
## frames — 8 rows of facing directions rotating clockwise from East
## (row 0 = E, 2 = S, 4 = W, 6 = N); the frame size is the sheet height / 8
## (128 for most sheets, 192 for the big zombies) and the column count varies
## per sheet so it is derived from the width.

const DIRECTIONS := 8

const CHARACTER_SHEETS := {
	"idle": "Idle.png",
	"run": "Run.png",
	"attack": "Attack1.png",  # Bow shot.
	"attack2": "Attack2.png",  # Glove punches — strikes alternate between these two.
	"attack3": "Attack3.png",
	"die": "Die.png",
}
const ENEMY_SHEETS := {
	"idle": "Idle.png",
	"run": "Run.png",
	"attack": "Attack1.png",
	"die": "Die.png",
}
const LOOPING := ["idle", "run"]

static var _frames_by_dir := {}

static func get_frames(character_class: String) -> SpriteFrames:
	return _get_cached("res://assets/character/" + character_class, CHARACTER_SHEETS)

static func get_enemy_frames(folder: String) -> SpriteFrames:
	return _get_cached("res://assets/enemies/" + folder, ENEMY_SHEETS)

static func _get_cached(base_dir: String, sheets: Dictionary) -> SpriteFrames:
	if base_dir not in _frames_by_dir:
		_frames_by_dir[base_dir] = _build(base_dir, sheets)
	return _frames_by_dir[base_dir]

static func _build(base_dir: String, sheets: Dictionary) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim_name: String in sheets:
		var tex: Texture2D = load("%s/%s" % [base_dir, sheets[anim_name]])
		var frame_size := tex.get_height() / DIRECTIONS
		var columns := tex.get_width() / frame_size
		for dir in DIRECTIONS:
			var full := "%s_%d" % [anim_name, dir]
			frames.add_animation(full)
			frames.set_animation_speed(full, 18.0)
			frames.set_animation_loop(full, anim_name in LOOPING)
			for col in columns:
				var frame := AtlasTexture.new()
				frame.atlas = tex
				frame.region = Rect2(col * frame_size, dir * frame_size, frame_size, frame_size)
				frames.add_frame(full, frame)
	return frames

## Maps a screen-space vector to a direction row (0-7).
## Vector2.angle() is measured from +X toward +Y (down), matching the
## clockwise-from-East row order of the sheets.
static func dir_index(v: Vector2) -> int:
	return wrapi(roundi(v.angle() / (PI / 4.0)), 0, DIRECTIONS)
