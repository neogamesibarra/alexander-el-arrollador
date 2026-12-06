extends CanvasLayer

@onready var root := $Root as Control
@onready var resume_button := $Root/Center/Panel/VBox/ResumeButton as Button


func _ready() -> void:
	root.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_M:
				var stage := get_parent()
				if stage != null and stage.has_method(&"toggle_music"):
					stage.call(&"toggle_music")
				get_viewport().set_input_as_handled()
				return
			if key_event.keycode == KEY_ESCAPE or key_event.keycode == KEY_P:
				# Don't override end screen pause if already shown.
				var end_root := get_parent().get_node_or_null("EndScreen/Root") as Control
				if end_root != null and end_root.visible:
					return
				_toggle_pause()
				get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	var next_paused: bool = not get_tree().paused
	get_tree().paused = next_paused
	root.visible = next_paused
	if next_paused:
		resume_button.grab_focus()


func _on_resume_button_pressed() -> void:
	_toggle_pause()


func _on_restart_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/title_screen.tscn")
