extends RefCounted
class_name PixellabRotations

# PixelLab 8-direction idle rotations. Godot Y grows downward, so +Y is south.
const DIRECTIONS: PackedStringArray = [
	"east",
	"south-east",
	"south",
	"south-west",
	"west",
	"north-west",
	"north",
	"north-east",
]

const PROTAGONIST_IDLE := "res://assets/pixellab/protagonist/Idle/rotations"
const QUETZALCOATL_IDLE := "res://assets/pixellab/bosses/quetzalcoatl/Idle/rotations"
const DAIMYO_IDLE := "res://assets/pixellab/bosses/daimyo/Idle/rotations"


static func direction_name(dir: Vector2, fallback: String = "south") -> String:
	if dir.length_squared() < 0.0001:
		return fallback
	var step := TAU / 8.0
	var idx := int(round(dir.angle() / step))
	idx = posmod(idx, 8)
	return DIRECTIONS[idx]


static func texture_path(folder: String, direction: String) -> String:
	return "%s/%s.png" % [folder.rstrip("/"), direction]


static func load_rotation(folder: String, direction: String) -> Texture2D:
	var path := texture_path(folder, direction)
	if not ResourceLoader.exists(path):
		push_warning("PixelLab rotation missing: %s" % path)
		return null
	return load(path) as Texture2D


static func apply_nearest(sprite: CanvasItem) -> void:
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
