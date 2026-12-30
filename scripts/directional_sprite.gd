extends Node2D

## Boss PixelLab. Idle usa las 8 rotaciones. Walk y attack usan los frames
## generados; si falta una diagonal, toma la cardinal más cercana.

@export var asset_root: String = PixellabRotations.QUETZALCOATL_ROOT
@export var sprite_scale: float = 3.0

var facing_name: String = "west"
var pose: String = "idle"

@onready var body: AnimatedSprite2D = $Body


func _ready() -> void:
	scale = Vector2(sprite_scale, sprite_scale)
	PixellabRotations.apply_nearest(self)
	if body:
		PixellabRotations.apply_nearest(body)
		body.centered = true
		body.sprite_frames = _build_frames()
	_play_current()


func set_facing(dir: Vector2) -> void:
	var next := PixellabRotations.direction_name(dir, facing_name)
	if next == facing_name and body and body.sprite_frames:
		return
	facing_name = next
	_play_current()


func set_pose(next_pose: String) -> void:
	if next_pose == pose and body and body.is_playing():
		return
	pose = next_pose
	_play_current()


func current_animation_name() -> String:
	return "%s_%s" % [pose, facing_name]


func current_texture_path() -> String:
	if pose == "idle":
		return PixellabRotations.texture_path("%s/rotations" % asset_root.rstrip("/"), facing_name)
	var direction := PixellabRotations.resolve_animation_direction(asset_root, pose, facing_name)
	var frames := PixellabRotations.list_animation_frames(asset_root, pose, direction)
	if frames.is_empty():
		return PixellabRotations.texture_path("%s/rotations" % asset_root.rstrip("/"), facing_name)
	return frames[0]


func is_attack_playing() -> bool:
	return pose == "attack" and body != null and body.is_playing()


func _build_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for direction in PixellabRotations.DIRECTIONS:
		_add_idle(frames, direction)
		_add_pose(frames, "walk", direction, true, 10.0)
		_add_pose(frames, "attack", direction, false, 16.0)
	return frames


func _add_idle(frames: SpriteFrames, direction: String) -> void:
	var anim := "idle_%s" % direction
	frames.add_animation(anim)
	frames.set_animation_loop(anim, true)
	frames.set_animation_speed(anim, 1.0)
	var tex := PixellabRotations.load_rotation("%s/rotations" % asset_root.rstrip("/"), direction)
	if tex:
		frames.add_frame(anim, tex)


func _add_pose(frames: SpriteFrames, pose_name: String, direction: String, loop: bool, speed: float) -> void:
	var anim := "%s_%s" % [pose_name, direction]
	frames.add_animation(anim)
	frames.set_animation_loop(anim, loop)
	frames.set_animation_speed(anim, speed)
	var resolved := PixellabRotations.resolve_animation_direction(asset_root, pose_name, direction)
	var paths := PixellabRotations.list_animation_frames(asset_root, pose_name, resolved)
	if paths.is_empty():
		var tex := PixellabRotations.load_rotation("%s/rotations" % asset_root.rstrip("/"), direction)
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
