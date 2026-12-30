extends CanvasLayer

@onready var player_bar: ProgressBar = $PlayerHP
@onready var boss_bar: ProgressBar = $BossHP
@onready var boss_label: Label = $BossLabel
@onready var player_label: Label = get_node_or_null("PlayerLabel")
@onready var ash_bar: ProgressBar = get_node_or_null("AshBar")
@onready var ash_label: Label = get_node_or_null("AshLabel")

var _boss_name: String = "Boss"

func _ready() -> void:
	# Ambas vidas visibles desde el inicio de la partida.
	boss_bar.visible = true
	boss_label.visible = true
	_bind_combatants()

func setup_player(max_hp: float) -> void:
	player_bar.max_value = max_hp
	player_bar.value = max_hp
	_set_player_label(max_hp, max_hp)

func update_player(current: float) -> void:
	player_bar.value = current
	_set_player_label(current, player_bar.max_value)

func setup_boss(boss_name: String, max_hp: float) -> void:
	_boss_name = boss_name
	boss_label.text = boss_name
	boss_bar.max_value = max_hp
	boss_bar.value = max_hp
	boss_bar.visible = true
	boss_label.visible = true

func update_boss(current: float) -> void:
	boss_bar.value = current
	if boss_bar.max_value > 0.0:
		boss_label.text = "%s  %d / %d" % [_boss_name, int(current), int(boss_bar.max_value)]

func hide_boss() -> void:
	boss_bar.visible = false
	boss_label.visible = false

func update_ash(current: float, maximum: float) -> void:
	if ash_bar == null:
		return
	ash_bar.max_value = maximum
	ash_bar.value = current
	ash_bar.visible = true
	if ash_label:
		ash_label.visible = true
		ash_label.text = "Ceniza  %d / %d" % [int(current), int(maximum)]

func _bind_combatants() -> void:
	var player := get_tree().get_first_node_in_group("player")
	var boss := get_tree().get_first_node_in_group("boss")
	if boss == null and get_parent():
		boss = get_parent().get_node_or_null("Boss")

	if player:
		var player_max := float(player.get("max_hp")) if "max_hp" in player else 100.0
		var player_hp := float(player.get("hp")) if "hp" in player else player_max
		setup_player(player_max)
		update_player(player_hp)
		if player.has_signal("hp_changed") and not player.hp_changed.is_connected(_on_player_hp_changed):
			player.hp_changed.connect(_on_player_hp_changed)
		if player.has_signal("ash_changed") and not player.ash_changed.is_connected(update_ash):
			player.ash_changed.connect(update_ash)
		var ash: Node = player.get_node_or_null("AshBar")
		if ash:
			var ash_max := float(ash.get("max_ash")) if "max_ash" in ash else 100.0
			var ash_current := float(ash.get("current")) if "current" in ash else 0.0
			update_ash(ash_current, ash_max)

	if boss:
		var boss_max := float(boss.get("max_hp")) if "max_hp" in boss else 150.0
		var boss_hp := float(boss.get("hp")) if "hp" in boss else boss_max
		var boss_name := str(boss.get("display_name")) if "display_name" in boss else "Boss"
		setup_boss(boss_name, boss_max)
		update_boss(boss_hp)
		if boss.has_signal("hp_changed") and not boss.hp_changed.is_connected(_on_boss_hp_changed):
			boss.hp_changed.connect(_on_boss_hp_changed)
		if boss.has_signal("died") and not boss.died.is_connected(hide_boss):
			boss.died.connect(hide_boss)

func _on_player_hp_changed(current: float, maximum: float) -> void:
	player_bar.max_value = maximum
	update_player(current)

func _on_boss_hp_changed(current: float, maximum: float) -> void:
	boss_bar.max_value = maximum
	update_boss(current)

func _set_player_label(current: float, maximum: float) -> void:
	if player_label:
		player_label.text = "Jugador  %d / %d" % [int(current), int(maximum)]
