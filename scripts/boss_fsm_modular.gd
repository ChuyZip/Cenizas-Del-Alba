# boss_fsm_modular.gd
# FSM modular con estados como objetos
extends CharacterBody2D

signal died

@export var max_hp: float = 200.0
@export var move_speed: float = 62.0

var hp: float = 200.0
var player: Node2D = null
var states: Dictionary = {}
var current_state: FSMState = null
var current_state_name: String = ""

var allowed_transitions = {
	"idle": ["chase"],
	"chase": ["telegraph", "idle", "phase2"],
	"telegraph": ["attack"],
	"attack": ["recover"],
	"recover": ["chase", "phase2"],
	"phase2": ["phase2"]
}

@onready var visual = $Visual

func _ready() -> void:
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")
	_setup_states()
	change_state("idle")

func _setup_states() -> void:
	states["idle"] = load("res://scripts/boss_state_idle.gd").new()
	states["chase"] = load("res://scripts/boss_state_chase.gd").new()
	states["telegraph"] = load("res://scripts/boss_state_telegraph.gd").new()
	states["attack"] = load("res://scripts/boss_state_attack.gd").new()
	states["phase2"] = load("res://scripts/boss_state_phase2.gd").new()
	for s in states.values():
		s.fsm = self
		s.owner = self

func change_state(name: String) -> void:
	if current_state:
		current_state.exit()
	current_state = states.get(name)
	if current_state:
		current_state.enter()
		print("Boss → ", name)

func _physics_process(delta: float) -> void:
	if current_state and hp > 0:
		current_state.physics_update(delta)

func receive_hit(amount: float, from_pos: Vector2, knockback: float) -> void:
	hp = max(0, hp - amount)
	velocity = (global_position - from_pos).normalized() * knockback * 0.6
	if visual:
		visual.modulate = Color(2, 0.45, 0.45)
		await get_tree().create_timer(0.08).timeout
		if visual:
			visual.modulate = Color.WHITE
	print("Boss HP: ", int(hp))
	if hp <= 0:
		died.emit()
		queue_free()
		return
	if hp <= max_hp * 0.5 and current_state != states.get("phase2"):
		change_state("phase2")
