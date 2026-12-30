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

const CARDINALS: PackedStringArray = ["east", "south", "west", "north"]

const PROTAGONIST_IDLE := "res://assets/pixellab/protagonist/Idle/rotations"
const QUETZALCOATL_IDLE := "res://assets/pixellab/bosses/quetzalcoatl/Idle/rotations"
const DAIMYO_IDLE := "res://assets/pixellab/bosses/daimyo/Idle/rotations"

const PROTAGONIST_ROOT := "res://assets/pixellab/protagonist/Idle"
const QUETZALCOATL_ROOT := "res://assets/pixellab/bosses/quetzalcoatl/Idle"
const DAIMYO_ROOT := "res://assets/pixellab/bosses/daimyo/Idle"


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


static func animation_folder(root: String, pose: String, direction: String) -> String:
	return "%s/animations/%s/%s" % [root.rstrip("/"), pose, direction]


static func list_animation_frames(root: String, pose: String, direction: String) -> PackedStringArray:
	var folder := animation_folder(root, pose, direction)
	var frames: PackedStringArray = []
	var index := 0
	while true:
		var path := "%s/frame_%03d.png" % [folder, index]
		if not ResourceLoader.exists(path):
			break
		frames.append(path)
		index += 1
	return frames


static func resolve_animation_direction(root: String, pose: String, direction: String) -> String:
	if pose == "idle":
		return direction
	if list_animation_frames(root, pose, direction).size() > 0:
		return direction
	var best := ""
	var best_dist := 99
	var want := DIRECTIONS.find(direction)
	if want < 0:
		want = DIRECTIONS.find("south")
	for candidate in CARDINALS:
		if list_animation_frames(root, pose, candidate).is_empty():
			continue
		var idx := DIRECTIONS.find(candidate)
		var dist := mini(posmod(idx - want, 8), posmod(want - idx, 8))
		if dist < best_dist:
			best_dist = dist
			best = candidate
	if best.is_empty():
		return direction
	return best


static func apply_nearest(sprite: CanvasItem) -> void:
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
