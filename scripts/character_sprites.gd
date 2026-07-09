class_name CharacterSprites
extends RefCounted
## Builds a SpriteFrames from the isometric character sheets in assets/character.
## Each sheet is a 14-column x 8-row grid of 128x128 frames; rows are facing
## directions rotating clockwise from East (row 0 = E, 2 = S, 4 = W, 6 = N).

const FRAME_SIZE := 128
const COLUMNS := 14
const DIRECTIONS := 8

const SHEETS := {
	"idle": "res://assets/character/Idle.png",
	"run": "res://assets/character/Run.png",
	"attack": "res://assets/character/Attack1.png",
	"die": "res://assets/character/Die.png",
}
const LOOPING := ["idle", "run"]

static var _frames: SpriteFrames

static func get_frames() -> SpriteFrames:
	if _frames == null:
		_frames = _build()
	return _frames

static func _build() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim_name: String in SHEETS:
		var tex: Texture2D = load(SHEETS[anim_name])
		for dir in DIRECTIONS:
			var full := "%s_%d" % [anim_name, dir]
			frames.add_animation(full)
			frames.set_animation_speed(full, 18.0)
			frames.set_animation_loop(full, anim_name in LOOPING)
			for col in COLUMNS:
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
