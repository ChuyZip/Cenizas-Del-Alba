# boss_fsm.gd
# Máquina de estados finita para el boss
extends CharacterBody2D

signal died
signal state_changed(new_state: String)

enum State { IDLE, CHASE, TELEGRAPH, ATTACK, RECOVER, STAGGER }

@export var max_hp: float = 200.0
@export var move_speed: float = 60.0

var hp: float = 200.0
var current_state: State = State.IDLE
var player: Node2D = null
var state_timer: float = 0.0

@onready var visual = $Visual

func _ready() -> void:
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")
	_change_state(State.IDLE)

func _physics_process(delta: float) -> void:
	if hp <= 0 or not player:
		return
	state_timer -= delta
	match current_state:
		State.IDLE:
			_state_idle()
		State.CHASE:
			_state_chase()
		State.TELEGRAPH:
			_state_telegraph()
		State.ATTACK:
			_state_attack()
		State.RECOVER:
			_state_recover()
		State.STAGGER:
			_state_stagger()

func _change_state(new_state: State) -> void:
	current_state = new_state
	state_timer = 0.0
	state_changed.emit(State.keys()[new_state])
	match new_state:
		State.IDLE:
			velocity = Vector2.ZERO
		State.TELEGRAPH:
			state_timer = 0.45
			if visual:
				visual.modulate = Color(1.4, 0.6, 0.4)
		State.ATTACK:
			state_timer = 0.25
		State.RECOVER:
			state_timer = 0.8
			if visual:
				visual.modulate = Color.WHITE
		State.STAGGER:
			state_timer = 0.35

func _state_idle() -> void:
	if player and global_position.distance_to(player.global_position) < 340:
		_change_state(State.CHASE)

func _state_chase() -> void:
	if not player:
		return
	var dist = global_position.distance_to(player.global_position)
	var dir = (player.global_position - global_position).normalized()
	velocity = dir * move_speed
	move_and_slide()
	if dist < 95:
		_change_state(State.TELEGRAPH)
	elif dist > 450:
		_change_state(State.IDLE)

func _state_telegraph() -> void:
	velocity = Vector2.ZERO
	if state_timer <= 0:
		_change_state(State.ATTACK)

func _state_attack() -> void:
	if state_timer <= 0:
		if player and global_position.distance_to(player.global_position) < 110:
			if player.has_method("receive_hit"):
				player.receive_hit(15, global_position, 150)
		_change_state(State.RECOVER)

func _state_recover() -> void:
	velocity = velocity.lerp(Vector2.ZERO, 5 * get_physics_process_delta_time())
	move_and_slide()
	if state_timer <= 0:
		_change_state(State.CHASE)

func _state_stagger() -> void:
	velocity = velocity.lerp(Vector2.ZERO, 8 * get_physics_process_delta_time())
	move_and_slide()
	if state_timer <= 0:
		_change_state(State.RECOVER)

func receive_hit(amount: float, from_pos: Vector2, knockback: float) -> void:
	if current_state == State.STAGGER:
		return
	hp = max(0, hp - amount)
	print("Boss [", State.keys()[current_state], "] HP: ", int(hp))
	velocity = (global_position - from_pos).normalized() * knockback * 0.7
	if visual:
		visual.modulate = Color(2, 0.4, 0.4)
	if hp <= 0:
		died.emit()
		queue_free()
		return
	_change_state(State.STAGGER)
