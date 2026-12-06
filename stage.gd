extends Node2D

const COMMON_FOODS: Array[String] = [
	"Helado de Paila",
	"Nogada",
	"Arrope de Mora",
]

var total_foods: int = 0
var foods_collected: int = 0
var elapsed_time: float = 0.0
var game_finished: bool = false

@onready var player := $Player as Player
@onready var hud := $HUD as CanvasLayer
@onready var end_screen := $EndScreen as CanvasLayer
@onready var music_player := $AudioStreamPlayer as AudioStreamPlayer


func _ready() -> void:
	var foods := get_tree().get_nodes_in_group(&"ibarra_foods")
	total_foods = foods.size()

	for i in range(foods.size()):
		var food := foods[i] as Coin
		if food == null:
			continue
		if i % 11 == 10:
			food.food_type = "Hornado Ibarreño"
			food.health_value = 25
		elif i % 5 == 3:
			food.food_type = "Empanada de Morocho"
			food.health_value = 15
		else:
			food.food_type = COMMON_FOODS[i % COMMON_FOODS.size()]
			food.health_value = 10

		food.collected.connect(_on_food_collected)

	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)

	hud.update_health(player.health, Player.MAX_HEALTH, player.get_stage_name())
	hud.update_foods(foods_collected, total_foods)
	hud.update_time(elapsed_time)


func _process(delta: float) -> void:
	if not game_finished:
		elapsed_time += delta
		hud.update_time(elapsed_time)


func _on_player_health_changed(new_health: int, max_health: int, stage_name: String) -> void:
	hud.update_health(new_health, max_health, stage_name)


func _on_food_collected(_food_type: String, _health_value: int) -> void:
	if game_finished:
		return
	foods_collected += 1
	hud.update_foods(foods_collected, total_foods)
	if foods_collected >= total_foods:
		game_finished = true
		end_screen.show_victory(foods_collected, total_foods, player.health, player.get_stage_name(), elapsed_time)


func toggle_music() -> void:
	if music_player != null:
		music_player.stream_paused = not music_player.stream_paused


func _on_player_died() -> void:
	if game_finished:
		return
	game_finished = true
	end_screen.show_game_over(foods_collected, total_foods)
