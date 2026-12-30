extends CanvasLayer

@onready var ash_bar: ProgressBar = $AshBar

func update_ash(current: float, maximum: float) -> void:
	ash_bar.max_value = maximum
	ash_bar.value = current
