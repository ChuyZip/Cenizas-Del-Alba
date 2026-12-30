# hitbox.gd
# Hitbox optimizada - usa monitoring solo cuando está activa
extends Area2D

signal hit(target: Node)

@export var damage: float = 15.0
@export var active_time: float = 0.1
@export var knockback_force: float = 160.0

var is_active: bool = false
var owner_node: Node = null
var _already_hit: Array[Node] = []

func _ready() -> void:
	monitoring = false
	monitorable = false
	collision_layer = 0
	collision_mask = 4
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)

func activate() -> void:
	if is_active:
		return
	is_active = true
	_already_hit.clear()
	monitoring = true
	collision_layer = 2
	# Si ya hay solape al activar, area_entered puede no dispararse.
	await get_tree().physics_frame
	if not is_active:
		return
	for area in get_overlapping_areas():
		_on_area_entered(area)
	for body in get_overlapping_bodies():
		_on_body_entered(body)
	await get_tree().create_timer(active_time).timeout
	deactivate()

func deactivate() -> void:
	is_active = false
	monitoring = false
	collision_layer = 0
	_already_hit.clear()

func _on_area_entered(area: Area2D) -> void:
	_process_hit(area.get_parent())

func _on_body_entered(body: Node2D) -> void:
	_process_hit(body)

func _process_hit(target: Node) -> void:
	if not is_active or target == null or target == owner_node:
		return
	if target in _already_hit:
		return
	if not target.has_method("receive_hit"):
		return
	_already_hit.append(target)
	target.receive_hit(damage, global_position, knockback_force)
	hit.emit(target)
