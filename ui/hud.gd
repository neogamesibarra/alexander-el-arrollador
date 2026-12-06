extends CanvasLayer

@onready var health_bar := $Margin/TopBar/HealthPanel/HBox/VBox/HealthBar as ProgressBar
@onready var stage_label := $Margin/TopBar/HealthPanel/HBox/VBox/StageLabel as Label
@onready var food_label := $Margin/TopBar/FoodPanel/VBox/FoodLabel as Label
@onready var time_label := $Margin/TopBar/FoodPanel/VBox/TimeLabel as Label


func update_health(new_health: int, max_health: int, stage_name: String) -> void:
	health_bar.max_value = max_health
	health_bar.value = new_health
	stage_label.text = "Salud: %d/%d — %s" % [new_health, max_health, stage_name]

	var fill_style := health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill_style != null:
		if new_health < 25:
			fill_style.bg_color = Color(0.92, 0.25, 0.28, 1.0)
		elif new_health >= 85:
			fill_style.bg_color = Color(1.0, 0.78, 0.15, 1.0)
		else:
			fill_style.bg_color = Color(0.25, 0.85, 0.42, 1.0)


func update_foods(collected: int, total: int) -> void:
	food_label.text = "Comidas de Ibarra: %d / %d" % [collected, total]


func update_time(seconds: float) -> void:
	var mins: int = int(seconds) / 60
	var secs: float = fmod(seconds, 60.0)
	time_label.text = "Tiempo: %02d:%04.1f" % [mins, secs]
