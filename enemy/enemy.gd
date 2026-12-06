class_name Enemy
extends RigidBody2D

const WALK_SPEED: float = 50.0
const DISTRACT_DURATION: float = 2.5
const DAMAGE_TO_PLAYER: int = 15

const FAN_WALK_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/fan/walk1.png"),
	preload("res://assets/sprites/fan/walk2.png"),
	preload("res://assets/sprites/fan/walk3.png"),
	preload("res://assets/sprites/fan/walk2.png"),
]
const FAN_JUMP_FRAME: Texture2D = preload("res://assets/sprites/fan/jump.png")

enum State {
	WALKING,
	DISTRACTED,
	DYING,
}

var _state: State = State.WALKING
var direction: int = -1
var _walk_bob_time: float = 0.0
var _distract_timer: float = 0.0
var _walk_speed: float = WALK_SPEED
var _can_hop: bool = false
var _hop_timer: float = 2.5

@onready var rc_left := $RaycastLeft as RayCast2D
@onready var rc_right := $RaycastRight as RayCast2D
@onready var sprite := $Sprite2D as Sprite2D
@onready var heart_emote := $HeartEmote as Sprite2D


func _ready() -> void:
	if heart_emote != null:
		heart_emote.visible = false
	var variant: int = abs(int(position.x)) % 3
	_walk_speed = WALK_SPEED + float(variant) * 10.0
	_can_hop = (abs(int(position.x)) % 2 == 0)
	_hop_timer = 1.5 + float(variant) * 0.8
	_update_sprite_facing()


func _process(delta: float) -> void:
	if _state == State.DISTRACTED:
		_distract_timer -= delta
		_walk_bob_time += delta * 6.0
		sprite.texture = FAN_JUMP_FRAME if int(_walk_bob_time) % 2 == 0 else FAN_WALK_FRAMES[1]
		if heart_emote != null:
			heart_emote.position.y = -24.0 + sin(Time.get_ticks_msec() * 0.01) * 3.0
		if _distract_timer <= 0.0:
			_state = State.WALKING
			if heart_emote != null:
				heart_emote.visible = false
	elif _state == State.WALKING:
		_walk_bob_time += delta * 7.5
		if absf(linear_velocity.y) > 35.0:
			sprite.texture = FAN_JUMP_FRAME
		else:
			sprite.texture = FAN_WALK_FRAMES[int(_walk_bob_time) % FAN_WALK_FRAMES.size()]
		sprite.rotation = sin(_walk_bob_time * 1.2) * 0.04


func _update_sprite_facing() -> void:
	if sprite != null:
		# fan_girl.png faces left by default.
		sprite.scale.x = 0.72 * (-direction)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var velocity := state.get_linear_velocity()

	if _state == State.DYING:
		velocity.x = 0.0
		state.set_linear_velocity(velocity)
		return

	if _state == State.DISTRACTED:
		velocity.x = 0.0
		for collider_index in state.get_contact_count():
			var collider := state.get_contact_collider_object(collider_index)
			if collider is Player:
				var player := collider as Player
				if player.global_position.y < global_position.y - 6.0 and player.linear_velocity.y >= -15.0:
					_stomp_defeat.call_deferred(player)
					break
		state.set_linear_velocity(velocity)
		return

	# State.WALKING
	var wall_side := 0.0

	for collider_index in state.get_contact_count():
		var collider := state.get_contact_collider_object(collider_index)
		var collision_normal := state.get_contact_local_normal(collider_index)

		if collider is Bullet and not (collider as Bullet).disabled:
			_distract_by_heart.call_deferred(collider as Bullet)
			break

		if collider is Player:
			var player := collider as Player
			if player.is_arrollador_charging():
				_arrollar_defeat.call_deferred(player)
				break
			elif player.global_position.y < global_position.y - 6.0 and player.linear_velocity.y >= -15.0:
				_stomp_defeat.call_deferred(player)
				break
			else:
				player.take_damage.call_deferred(DAMAGE_TO_PLAYER, global_position)

		if collision_normal.x > 0.9:
			wall_side = 1.0
		elif collision_normal.x < -0.9:
			wall_side = -1.0

	if wall_side != 0 and wall_side != direction:
		direction = -direction
		_update_sprite_facing()
	if direction < 0 and not rc_left.is_colliding() and rc_right.is_colliding():
		direction = -direction
		_update_sprite_facing()
	elif direction > 0 and not rc_right.is_colliding() and rc_left.is_colliding():
		direction = -direction
		_update_sprite_facing()

	velocity.x = direction * _walk_speed
	if _can_hop and absf(velocity.y) < 5.0:
		_hop_timer -= state.get_step()
		if _hop_timer <= 0.0:
			velocity.y = -185.0
			_hop_timer = 2.8
	state.set_linear_velocity(velocity)


func _die() -> void:
	queue_free()


func _pre_explode() -> void:
	$Shape1.queue_free()
	$Shape2.queue_free()
	$Shape3.queue_free()
	($SoundExplode as AudioStreamPlayer2D).play()


func _distract_by_heart(collider: Bullet) -> void:
	if _state == State.DYING:
		return
	_state = State.DISTRACTED
	_distract_timer = DISTRACT_DURATION
	collider.disable()
	if heart_emote != null:
		heart_emote.visible = true
	($SoundHit as AudioStreamPlayer2D).play()


func _stomp_defeat(player: Player) -> void:
	if _state == State.DYING:
		return
	_state = State.DYING
	if heart_emote != null:
		heart_emote.visible = false
	player.bounce_from_stomp()
	($SoundHit as AudioStreamPlayer2D).play()
	($AnimationPlayer as AnimationPlayer).play(&"explode")


func _arrollar_defeat(player: Player) -> void:
	if _state == State.DYING:
		return
	_state = State.DYING
	if heart_emote != null:
		heart_emote.visible = false
	player.shake_camera(3.5, 0.16)
	var away_dir: float = signf(global_position.x - player.global_position.x)
	if away_dir == 0.0:
		away_dir = 1.0
	linear_velocity = Vector2(away_dir * 180.0, -140.0)
	($SoundHit as AudioStreamPlayer2D).play()
	($AnimationPlayer as AnimationPlayer).play(&"explode")
