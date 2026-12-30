extends Node2D

## Sprite de boss con las 8 rotaciones idle de PixelLab.
## Walk y attack reutilizan Idle porque el zip no trae esas animaciones.

@export var rotations_dir: String = PixellabRotations.QUETZALCOATL_IDLE
@export var sprite_scale: float = 3.0

var facing_name: String = "west"
var pose: String = "idle"

@onready var body: Sprite2D = $Body


func _ready() -> void:
	scale = Vector2(sprite_scale, sprite_scale)
	PixellabRotations.apply_nearest(self)
	if body:
		PixellabRotations.apply_nearest(body)
		body.centered = true
	_apply_body()


func set_facing(dir: Vector2) -> void:
	var next := PixellabRotations.direction_name(dir, facing_name)
	if next == facing_name and body and body.texture:
		return
	facing_name = next
	_apply_body()


func set_pose(next_pose: String) -> void:
	pose = next_pose
	_apply_body()


func current_texture_path() -> String:
	return PixellabRotations.texture_path(rotations_dir, facing_name)


func _apply_body() -> void:
	if body == null:
		return
	var tex := PixellabRotations.load_rotation(rotations_dir, facing_name)
	if tex:
		body.texture = tex
