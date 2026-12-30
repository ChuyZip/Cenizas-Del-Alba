extends Node2D

## Paperdoll limpio del protagonista.
## El cuerpo base no lleva armadura ni equipo. Cape, Armor y Weapon quedan vacías
## para capas futuras. Idle y walk usan las 8 direcciones del movimiento.

@export var body_root: String = PixellabRotations.PROTAGONIST_ROOT
@export var sprite_scale: float = 3.0

const SLOT_ORDER: PackedStringArray = ["cape", "armor", "weapon"]

var facing_name: String = "south"
var pose: String = "idle"
var equipped: Dictionary = {"cape": "", "armor": "", "weapon": ""}

@onready var body: AnimatedSprite2D = $Body
@onready var cape: AnimatedSprite2D = $Cape
@onready var layers: Node2D = $Layers


func _ready() -> void:
	scale = Vector2(sprite_scale, sprite_scale)
	PixellabRotations.apply_nearest(self)
	_prepare_sprite(body)
	_prepare_sprite(cape)
	if cape:
		cape.z_index = -1
	_prepare_equipment_layers()
	_rebuild_body()
	_play_current()


func set_facing(dir: Vector2) -> void:
	var next := PixellabRotations.direction_name(dir, facing_name)
	if next == facing_name and body and body.sprite_frames:
		return
	facing_name = next
	_play_current()
	_sync_equipment_layers()


func set_pose(next_pose: String) -> void:
	if next_pose == pose and body and body.is_playing():
		return
	pose = next_pose
	_play_current()
	_sync_equipment_layers()


func equip_slot(slot: String, frames_root: String) -> void:
	## Deja una capa lista para arte futuro. Vacío = sin equipo.
	if not equipped.has(slot):
		push_warning("Paperdoll slot desconocido: %s" % slot)
		return
	equipped[slot] = frames_root
	_sync_equipment_layers()


func current_animation_name() -> String:
	return "%s_%s" % [pose, facing_name]


func current_texture_path() -> String:
	if pose == "idle":
		return PixellabRotations.texture_path("%s/rotations" % body_root.rstrip("/"), facing_name)
	var direction := PixellabRotations.resolve_animation_direction(body_root, pose, facing_name)
	var frames := PixellabRotations.list_animation_frames(body_root, pose, direction)
	if frames.is_empty():
		return PixellabRotations.texture_path("%s/rotations" % body_root.rstrip("/"), facing_name)
	return frames[0]


func is_attack_playing() -> bool:
	return pose == "attack" and body != null and body.is_playing()


func _prepare_sprite(sprite: AnimatedSprite2D) -> void:
	if sprite == null:
		return
	PixellabRotations.apply_nearest(sprite)
	sprite.centered = true


func _prepare_equipment_layers() -> void:
	if layers == null:
		return
	for child in layers.get_children():
		if child is AnimatedSprite2D:
			var layer := child as AnimatedSprite2D
			_prepare_sprite(layer)
			layer.z_index = 1
			layer.visible = false


func _rebuild_body() -> void:
	if body == null:
		return
	body.sprite_frames = _build_frames(body_root)
	body.centered = true


func _build_frames(root: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for direction in PixellabRotations.DIRECTIONS:
		_add_idle(frames, root, direction)
		_add_pose(frames, root, "walk", direction, true, 10.0)
		_add_pose(frames, root, "attack", direction, false, 22.0)
	return frames


func _add_idle(frames: SpriteFrames, root: String, direction: String) -> void:
	var anim := "idle_%s" % direction
	frames.add_animation(anim)
	frames.set_animation_loop(anim, true)
	frames.set_animation_speed(anim, 1.0)
	var tex := PixellabRotations.load_rotation("%s/rotations" % root.rstrip("/"), direction)
	if tex:
		frames.add_frame(anim, tex)


func _add_pose(frames: SpriteFrames, root: String, pose_name: String, direction: String, loop: bool, speed: float) -> void:
	var anim := "%s_%s" % [pose_name, direction]
	frames.add_animation(anim)
	frames.set_animation_loop(anim, loop)
	frames.set_animation_speed(anim, speed)
	var resolved := PixellabRotations.resolve_animation_direction(root, pose_name, direction)
	var paths := PixellabRotations.list_animation_frames(root, pose_name, resolved)
	if paths.is_empty():
		var tex := PixellabRotations.load_rotation("%s/rotations" % root.rstrip("/"), direction)
		if tex:
			frames.add_frame(anim, tex)
		return
	for path in paths:
		var tex := load(path) as Texture2D
		if tex:
			frames.add_frame(anim, tex)


func _play_current() -> void:
	if body == null or body.sprite_frames == null:
		return
	var anim := current_animation_name()
	if not body.sprite_frames.has_animation(anim):
		anim = "idle_%s" % facing_name
	if body.animation != anim or not body.is_playing():
		body.play(anim)


func _sync_equipment_layers() -> void:
	_sync_slot(cape, equipped.get("cape", ""))
	if layers == null:
		return
	for child in layers.get_children():
		if not (child is AnimatedSprite2D):
			continue
		var slot := str(child.name).to_lower()
		_sync_slot(child as AnimatedSprite2D, equipped.get(slot, ""))


func _sync_slot(layer: AnimatedSprite2D, frames_root: String) -> void:
	if layer == null:
		return
	if frames_root.is_empty():
		layer.sprite_frames = null
		layer.visible = false
		return
	layer.visible = true
	layer.sprite_frames = _build_frames(frames_root)
	var anim := current_animation_name()
	if layer.sprite_frames.has_animation(anim):
		layer.play(anim)
		layer.frame = body.frame if body else 0
