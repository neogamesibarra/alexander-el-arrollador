class_name Coin
extends Area2D

signal collected(food_type: String, health_value: int)

const FOOD_DATA: Dictionary = {
	"Helado de Paila": {
		"texture": preload("res://assets/sprites/foods/helado_paila.png"),
		"health": 10,
	},
	"Nogada": {
		"texture": preload("res://assets/sprites/foods/nogada.png"),
		"health": 10,
	},
	"Arrope de Mora": {
		"texture": preload("res://assets/sprites/foods/arrope_mora.png"),
		"health": 10,
	},
	"Empanada de Morocho": {
		"texture": preload("res://assets/sprites/foods/empanada_morocho.png"),
		"health": 15,
	},
	"Hornado Ibarreño": {
		"texture": preload("res://assets/sprites/foods/hornado.png"),
		"health": 25,
	},
}

@export_enum("Helado de Paila", "Nogada", "Arrope de Mora", "Empanada de Morocho", "Hornado Ibarreño")
var food_type: String = "Helado de Paila":
	set(value):
		food_type = value
		_apply_food_visuals()

@export var health_value: int = 0

var taken: bool = false
var _bob_time: float = 0.0

@onready var sprite := $Sprite2D as Sprite2D


func _ready() -> void:
	add_to_group(&"ibarra_foods")
	_bob_time = randf() * TAU
	_apply_food_visuals()


func _process(delta: float) -> void:
	if taken:
		return
	_bob_time += delta * 3.2
	sprite.position.y = sin(_bob_time) * 2.5


func _apply_food_visuals() -> void:
	var data: Dictionary = FOOD_DATA.get(food_type, FOOD_DATA["Helado de Paila"])
	if sprite != null:
		sprite.texture = data["texture"] as Texture2D
	if health_value <= 0:
		health_value = int(data["health"])


func _on_body_enter(body: Node2D) -> void:
	if not taken and body is Player:
		taken = true
		var player := body as Player
		player.add_health(health_value)
		collected.emit(food_type, health_value)
		_spawn_floating_text()
		($AnimationPlayer as AnimationPlayer).play(&"taken")


func _spawn_floating_text() -> void:
	var label := Label.new()
	label.text = "+%d %s" % [health_value, food_type]
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
	label.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.05))
	label.add_theme_constant_override("outline_size", 3)
	label.position = global_position + Vector2(-28, -18)
	label.z_index = 20
	get_parent().add_child(label)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 22.0, 0.85)
	tween.tween_property(label, "modulate:a", 0.0, 0.85)
	tween.chain().tween_callback(label.queue_free)
