extends CanvasLayer

const VICTORY_TEXTURE: Texture2D = preload("res://Alexander.jpg")
const GAME_OVER_TEXTURE: Texture2D = preload("res://assets/sprites/game_over_caught.png")
const SAVE_PATH: String = "user://save.cfg"

@onready var root := $Root as Control
@onready var title_label := $Root/Center/Panel/VBox/TitleLabel as Label
@onready var portrait := $Root/Center/Panel/VBox/Portrait as TextureRect
@onready var speech_bubble := $Root/Center/Panel/VBox/SpeechBubble as PanelContainer
@onready var time_record_label := $Root/Center/Panel/VBox/TimeRecordLabel as Label
@onready var detail_label := $Root/Center/Panel/VBox/DetailLabel as Label
@onready var retry_button := $Root/Center/Panel/VBox/Buttons/RetryButton as Button


func _ready() -> void:
	root.visible = false
	speech_bubble.visible = false
	time_record_label.visible = false


func show_victory(foods_collected: int, total_foods: int, health: int, stage_name: String, elapsed_time: float) -> void:
	title_label.text = "¡VICTORIA! ALEXANDER EL ARROLLADOR"
	title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
	portrait.texture = VICTORY_TEXTURE
	portrait.custom_minimum_size = Vector2(120, 120)
	speech_bubble.visible = false

	var mins: int = int(elapsed_time) / 60
	var secs: float = fmod(elapsed_time, 60.0)
	var time_str: String = "%02d:%05.2f" % [mins, secs]

	var best_time: float = _update_best_time(elapsed_time)
	var b_mins: int = int(best_time) / 60
	var b_secs: float = fmod(best_time, 60.0)
	var best_str: String = "%02d:%05.2f" % [b_mins, b_secs]
	var record_note: String = " ¡NUEVO RÉCORD!" if is_equal_approx(best_time, elapsed_time) else ""

	time_record_label.text = "Tiempo final: %s%s\nMejor tiempo: %s" % [time_str, record_note, best_str]
	time_record_label.visible = true
	detail_label.text = "¡Probaste todas las comidas típicas de Ibarra (%d/%d)!\nSalud final: %d/100 (%s)" % [foods_collected, total_foods, health, stage_name]
	_open()


func _update_best_time(new_time: float) -> float:
	var cfg := ConfigFile.new()
	var err: int = cfg.load(SAVE_PATH)
	var prev_best: float = -1.0
	if err == OK:
		prev_best = float(cfg.get_value("records", "best_time", -1.0))
	if prev_best < 0.0 or new_time < prev_best:
		cfg.set_value("records", "best_time", new_time)
		cfg.save(SAVE_PATH)
		return new_time
	return prev_best


func show_game_over(foods_collected: int, total_foods: int) -> void:
	title_label.text = "¡TE ATRAPARON LAS FANS!"
	title_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.55))
	portrait.texture = GAME_OVER_TEXTURE
	portrait.custom_minimum_size = Vector2(310, 174)
	speech_bubble.visible = true
	time_record_label.visible = false
	detail_label.text = "Comidas recolectadas: %d / %d" % [foods_collected, total_foods]
	_open()


func _open() -> void:
	root.visible = true
	get_tree().paused = true
	retry_button.grab_focus()


func _on_retry_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/title_screen.tscn")
