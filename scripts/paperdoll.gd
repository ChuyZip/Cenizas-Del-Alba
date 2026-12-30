extends Node2D

## Paperdoll del protagonista.
## Cuerpo PixelLab debajo; las capas de equipo van encima y se rellenan después.
## Solo existe Idle: walk y attack reutilizan esas mismas rotaciones.

@export var body_rotations_dir: String = PixellabRotations.PROTAGONIST_IDLE
@export var sprite_scale: float = 3.0

var facing_name: String = "south"
var pose: String = "idle"

@onready var body: Sprite2D = $Body
@onready var layers: Node2D = $Layers


func _ready() -> void:
	scale = Vector2(sprite_scale, sprite_scale)
	PixellabRotations.apply_nearest(self)
	if body:
		PixellabRotations.apply_nearest(body)
		body.centered = true
	_prepare_equipment_layers()
	_apply_body()


func set_facing(dir: Vector2) -> void:
	var next := PixellabRotations.direction_name(dir, facing_name)
	if next == facing_name and body and body.texture:
		return
	facing_name = next
	_apply_body()
	_sync_equipment_layers()


func set_pose(next_pose: String) -> void:
	# El zip solo trae Idle. No se inventan frames de walk ni attack.
	pose = next_pose
	_apply_body()
	_sync_equipment_layers()


func current_texture_path() -> String:
	return PixellabRotations.texture_path(body_rotations_dir, facing_name)


func _prepare_equipment_layers() -> void:
	if layers == null:
		return
	for child in layers.get_children():
		if child is Sprite2D:
			var layer := child as Sprite2D
			PixellabRotations.apply_nearest(layer)
			layer.centered = true
			layer.z_index = 1


func _apply_body() -> void:
	if body == null:
		return
	var tex := PixellabRotations.load_rotation(body_rotations_dir, facing_name)
	if tex:
		body.texture = tex


func _sync_equipment_layers() -> void:
	if layers == null:
		return
	for child in layers.get_children():
		if not (child is Sprite2D):
			continue
		var layer := child as Sprite2D
		if not layer.has_meta("rotations_dir"):
			continue
		var folder := str(layer.get_meta("rotations_dir"))
		if folder.is_empty():
			continue
		var tex := PixellabRotations.load_rotation(folder, facing_name)
		if tex:
			layer.texture = tex
