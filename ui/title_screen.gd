extends Control

const SAVE_PATH: String = "user://save.cfg"

@onready var play_button := $CenterContainer/Panel/VBox/PlayButton as Button
@onready var record_label := $CenterContainer/Panel/VBox/RecordLabel as Label


func _ready() -> void:
	play_button.grab_focus()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		var best_time: float = float(cfg.get_value("records", "best_time", -1.0))
		if best_time >= 0.0:
			var mins: int = int(best_time) / 60
			var secs: float = fmod(best_time, 60.0)
			record_label.text = "Mejor Tiempo: %02d:%05.2f" % [mins, secs]
			record_label.visible = true


func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file("res://stage.tscn")
