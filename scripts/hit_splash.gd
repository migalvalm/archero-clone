class_name HitSplash
extends AnimatedSprite2D
## Splash burst where an enemy takes a hit; plays a random variant sheet from
## assets/enemies/<folder> (Blood1-5.png etc., single 128px row of frames) and
## then lingers on its last frame — a stain on the ground — until the room is
## torn down.

const FRAME_SIZE := 128
const VARIANTS := 5

static var _frames_by_folder := {}

var _folder := "Blood"
var _splash_scale := 1.4

## Call between instantiate() and add_child(); only stores data.
func configure(folder: String, p_scale: float) -> void:
	_folder = folder
	_splash_scale = p_scale

func _ready() -> void:
	sprite_frames = _get_frames(_folder)
	scale = Vector2.ONE * _splash_scale
	play("splash_%d" % (randi() % VARIANTS))

static func _get_frames(folder: String) -> SpriteFrames:
	if folder not in _frames_by_folder:
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		for variant in VARIANTS:
			var tex: Texture2D = load(
				"res://assets/enemies/%s/%s%d.png" % [folder, folder, variant + 1]
			)
			var anim := "splash_%d" % variant
			frames.add_animation(anim)
			frames.set_animation_speed(anim, 18.0)
			frames.set_animation_loop(anim, false)
			for col in tex.get_width() / FRAME_SIZE:
				var frame := AtlasTexture.new()
				frame.atlas = tex
				frame.region = Rect2(col * FRAME_SIZE, 0, FRAME_SIZE, FRAME_SIZE)
				frames.add_frame(anim, frame)
		_frames_by_folder[folder] = frames
	return _frames_by_folder[folder]
