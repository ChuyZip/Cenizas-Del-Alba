extends Node2D

@onready var player = $Player
@onready var ui = $UI

func _ready() -> void:
	print("=== Cenizas del Alba ===")
	print("WASD mover | Click atacar | Espacio esquivar")
	if player:
		player.hit_landed.connect(_on_player_hit)
		player.dodged.connect(_on_player_dodge)
		player.ash_changed.connect(_on_ash_changed)

func _on_player_hit() -> void:
	$Audio.play_hit()

func _on_player_dodge() -> void:
	$Audio.play_dodge()

func _on_ash_changed(current: float, maximum: float) -> void:
	if ui:
		ui.update_ash(current, maximum)
