extends CanvasLayer

@onready var player_bar: ProgressBar = $PlayerHP
@onready var boss_bar: ProgressBar = $BossHP
@onready var boss_label: Label = $BossLabel

func _ready() -> void:
	boss_bar.visible = false
	boss_label.visible = false

func setup_player(max_hp: float) -> void:
	player_bar.max_value = max_hp
	player_bar.value = max_hp

func update_player(current: float) -> void:
	player_bar.value = current

func setup_boss(name: String, max_hp: float) -> void:
	boss_label.text = name
	boss_bar.max_value = max_hp
	boss_bar.value = max_hp
	boss_bar.visible = true
	boss_label.visible = true

func update_boss(current: float) -> void:
	boss_bar.value = current

func hide_boss() -> void:
	boss_bar.visible = false
	boss_label.visible = false
