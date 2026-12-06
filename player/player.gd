class_name Player
extends RigidBody2D

signal health_changed(new_health: int, max_health: int, stage_name: String)
signal died

const WALK_ACCEL = 1000.0
const WALK_DEACCEL = 1000.0
const WALK_MAX_VELOCITY = 200.0
const AIR_ACCEL = 250.0
const AIR_DEACCEL = 250.0
const JUMP_VELOCITY = 380.0
const STOP_JUMP_FORCE = 450.0
const MAX_SHOOT_POSE_TIME = 0.3
const MAX_FLOOR_AIRBORNE_TIME = 0.15
const SHOOT_COOLDOWN = 0.35

const MAX_HEALTH: int = 100
const START_HEALTH: int = 20
const INVULN_DURATION: float = 1.2

const BULLET_SCENE = preload("res://player/bullet.tscn")
const ENEMY_SCENE = preload("res://enemy/enemy.tscn")

const STAGE_FRAMES: Array[Dictionary] = [
	{
		"idle": preload("res://assets/sprites/alex/s1_idle.png"),
		"run1": preload("res://assets/sprites/alex/s1_run1.png"),
		"run2": preload("res://assets/sprites/alex/s1_run2.png"),
		"jump": preload("res://assets/sprites/alex/s1_jump.png"),
	},
	{
		"idle": preload("res://assets/sprites/alex/s2_idle.png"),
		"run1": preload("res://assets/sprites/alex/s2_run1.png"),
		"run2": preload("res://assets/sprites/alex/s2_run2.png"),
		"jump": preload("res://assets/sprites/alex/s2_jump.png"),
	},
	{
		"idle": preload("res://assets/sprites/alex/s3_idle.png"),
		"run1": preload("res://assets/sprites/alex/s3_run1.png"),
		"run2": preload("res://assets/sprites/alex/s3_run2.png"),
		"jump": preload("res://assets/sprites/alex/s3_jump.png"),
	},
	{
		"idle": preload("res://assets/sprites/alex/s4_idle.png"),
		"run1": preload("res://assets/sprites/alex/s4_run1.png"),
		"run2": preload("res://assets/sprites/alex/s4_run2.png"),
		"jump": preload("res://assets/sprites/alex/s4_jump.png"),
	},
]

const BASE_SPRITE_SCALE := Vector2(0.7, 0.7)

var anim: String = ""
var siding_left: bool = false
var jumping: bool = false
var stopping_jump: bool = false
var shooting: bool = false

var floor_h_velocity: float = 0.0

var airborne_time: float = 1e20
var shoot_time: float = 1e20
var shoot_cooldown_timer: float = 0.0
var walk_anim_time: float = 0.0

var health: int = START_HEALTH
var current_stage: int = 0
var is_invulnerable: bool = false
var is_dead: bool = false
var pending_stomp_bounce: bool = false
var pending_knockback: Vector2 = Vector2.ZERO

@onready var sound_jump := $SoundJump as AudioStreamPlayer2D
@onready var sound_shoot := $SoundShoot as AudioStreamPlayer2D
@onready var sprite := $Sprite2D as Sprite2D
@onready var sprite_smoke := sprite.get_node(^"Smoke") as CPUParticles2D
@onready var bullet_shoot := $BulletShoot as Marker2D
@onready var camera := $Camera2D as Camera2D


func _ready() -> void:
	_update_body_stage()
	health_changed.emit(health, MAX_HEALTH, get_stage_name())


func _process(delta: float) -> void:
	if shoot_cooldown_timer > 0.0:
		shoot_cooldown_timer = maxf(0.0, shoot_cooldown_timer - delta)


func get_stage_name() -> String:
	match current_stage:
		0:
			return "Muy Delgado"
		1:
			return "Normal"
		2:
			return "Gordito"
		_:
			return "¡El Arrollador!"


func _compute_stage_index() -> int:
	if health < 25:
		return 0
	elif health < 55:
		return 1
	elif health < 85:
		return 2
	return 3


func _update_body_stage() -> void:
	current_stage = _compute_stage_index()
	if sprite != null:
		_apply_current_pose_texture("idle" if anim == "" else anim)
		var width_boost: float = 1.0 + float(current_stage) * 0.04
		var dir_sign: float = -1.0 if siding_left else 1.0
		sprite.scale = Vector2(BASE_SPRITE_SCALE.x * width_boost * dir_sign, BASE_SPRITE_SCALE.y)
	mass = 1.2 + float(current_stage) * 0.35


func _apply_current_pose_texture(pose_anim: String) -> void:
	if sprite == null:
		return
	var frames: Dictionary = STAGE_FRAMES[current_stage]
	if pose_anim == "run":
		var cycle: Array[String] = ["run1", "idle", "run2", "idle"]
		var frame_idx: int = int(walk_anim_time) % cycle.size()
		sprite.texture = frames[cycle[frame_idx]] as Texture2D
	elif pose_anim == "jumping" or pose_anim == "falling":
		sprite.texture = frames["jump"] as Texture2D
	else:
		sprite.texture = frames["idle"] as Texture2D


func add_health(amount: int) -> void:
	if is_dead:
		return
	var prev_stage: int = current_stage
	health = clampi(health + amount, 0, MAX_HEALTH)
	_update_body_stage()
	health_changed.emit(health, MAX_HEALTH, get_stage_name())
	if sprite != null:
		var tween := create_tween()
		var target_scale: Vector2 = sprite.scale
		sprite.scale = target_scale * Vector2(1.22, 1.22)
		tween.tween_property(sprite, "scale", target_scale, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if current_stage > prev_stage:
		_spawn_stage_popup()


func is_arrollador_charging() -> bool:
	return current_stage == 3 and absf(linear_velocity.x) > 105.0 and not is_dead


func shake_camera(intensity: float = 3.5, duration: float = 0.18) -> void:
	if camera == null:
		return
	var tween := create_tween()
	var steps: int = 5
	var step_dur: float = duration / float(steps)
	for i in range(steps):
		var offset := Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
		tween.tween_property(camera, "offset", offset, step_dur)
	tween.tween_property(camera, "offset", Vector2.ZERO, step_dur)


func _spawn_stage_popup() -> void:
	var label := Label.new()
	if current_stage == 3:
		label.text = "¡MODO ARROLLADOR!"
		label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	else:
		label.text = "¡Subiste a %s!" % get_stage_name()
		label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.05))
	label.add_theme_constant_override("outline_size", 3)
	label.position = global_position + Vector2(-42, -34)
	label.z_index = 25
	get_parent().add_child(label)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 26.0, 1.1)
	tween.tween_property(label, "modulate:a", 0.0, 1.1)
	tween.chain().tween_callback(label.queue_free)


func take_damage(amount: int, from_position: Vector2) -> void:
	if is_invulnerable or is_dead:
		return
	health = clampi(health - amount, 0, MAX_HEALTH)
	_update_body_stage()
	health_changed.emit(health, MAX_HEALTH, get_stage_name())

	var push_dir: float = signf(global_position.x - from_position.x)
	if push_dir == 0.0:
		push_dir = -1.0 if not siding_left else 1.0
	pending_knockback = Vector2(push_dir * 180.0, -220.0)
	shake_camera(4.5, 0.22)

	if health <= 0:
		is_dead = true
		died.emit()
		return

	is_invulnerable = true
	_run_invulnerability_blink()


func _run_invulnerability_blink() -> void:
	var elapsed: float = 0.0
	var step_time: float = 0.1
	while elapsed < INVULN_DURATION and is_inside_tree():
		sprite.modulate.a = 0.35 if int(elapsed / step_time) % 2 == 0 else 1.0
		await get_tree().create_timer(step_time).timeout
		elapsed += step_time
	if is_inside_tree():
		sprite.modulate.a = 1.0
	is_invulnerable = false


func bounce_from_stomp() -> void:
	pending_stomp_bounce = true
	shake_camera(2.5, 0.12)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var velocity := state.get_linear_velocity()
	var step := state.get_step()

	if is_dead:
		velocity.x = 0.0
		velocity += state.get_total_gravity() * step
		state.set_linear_velocity(velocity)
		return

	var new_anim := anim
	var new_siding_left := siding_left

	# Get player input.
	var move_left := Input.is_action_pressed(&"move_left")
	var move_right := Input.is_action_pressed(&"move_right")
	var jump := Input.is_action_pressed(&"jump")
	var shoot := Input.is_action_pressed(&"shoot")
	var spawn := Input.is_action_just_pressed(&"spawn")

	if spawn:
		_spawn_enemy_above.call_deferred()

	# Deapply previous floor velocity.
	velocity.x -= floor_h_velocity
	floor_h_velocity = 0.0

	# Find the floor (a contact with upwards facing collision normal).
	var found_floor: bool = false
	var floor_index := -1

	for contact_index in state.get_contact_count():
		var collision_normal := state.get_contact_local_normal(contact_index)

		if collision_normal.dot(Vector2(0, -1)) > 0.6:
			found_floor = true
			floor_index = contact_index

	if shoot and not shooting and shoot_cooldown_timer <= 0.0:
		shoot_cooldown_timer = SHOOT_COOLDOWN
		_shot_bullet.call_deferred()
	else:
		shoot_time += step

	if found_floor:
		airborne_time = 0.0
	else:
		airborne_time += step

	var on_floor := airborne_time < MAX_FLOOR_AIRBORNE_TIME

	# Apply pending stomp bounce or knockback.
	if pending_stomp_bounce:
		velocity.y = -JUMP_VELOCITY * 0.85
		jumping = true
		stopping_jump = false
		pending_stomp_bounce = false
		sound_jump.play()

	if pending_knockback != Vector2.ZERO:
		velocity = pending_knockback
		pending_knockback = Vector2.ZERO
		jumping = true
		stopping_jump = false

	# Process jump.
	if jumping:
		if velocity.y > 0:
			jumping = false
		elif not jump:
			stopping_jump = true

		if stopping_jump:
			velocity.y += STOP_JUMP_FORCE * step

	if on_floor:
		if move_left and not move_right:
			if velocity.x > -WALK_MAX_VELOCITY:
				velocity.x -= WALK_ACCEL * step
		elif move_right and not move_left:
			if velocity.x < WALK_MAX_VELOCITY:
				velocity.x += WALK_ACCEL * step
		else:
			var xv := absf(velocity.x)
			xv -= WALK_DEACCEL * step
			if xv < 0:
				xv = 0
			velocity.x = signf(velocity.x) * xv

		if not jumping and jump:
			velocity.y = -JUMP_VELOCITY
			jumping = true
			stopping_jump = false
			sound_jump.play()

		if velocity.x < 0 and move_left:
			new_siding_left = true
		elif velocity.x > 0 and move_right:
			new_siding_left = false

		if jumping:
			new_anim = "jumping"
		elif absf(velocity.x) < 0.1:
			new_anim = "idle"
		else:
			new_anim = "run"
	else:
		if move_left and not move_right:
			if velocity.x > -WALK_MAX_VELOCITY:
				velocity.x -= AIR_ACCEL * step
		elif move_right and not move_left:
			if velocity.x < WALK_MAX_VELOCITY:
				velocity.x += AIR_ACCEL * step
		else:
			var xv := absf(velocity.x)
			xv -= AIR_DEACCEL * step

			if xv < 0:
				xv = 0
			velocity.x = signf(velocity.x) * xv

		if velocity.y < 0:
			new_anim = "jumping"
		else:
			new_anim = "falling"

	# Update siding.
	if new_siding_left != siding_left:
		siding_left = new_siding_left
		_update_body_stage()

	# Multi-frame sprite animation.
	if new_anim == "run":
		walk_anim_time += step * 10.0
		sprite.rotation = sin(walk_anim_time * 1.5) * 0.04
		sprite.position.y = -4.0 - absf(sin(walk_anim_time * 1.5)) * 1.5
	elif new_anim == "jumping":
		sprite.rotation = -0.05 if not siding_left else 0.05
		sprite.position.y = -5.0
	elif new_anim == "falling":
		sprite.rotation = 0.05 if not siding_left else -0.05
		sprite.position.y = -4.0
	else:
		walk_anim_time = 0.0
		sprite.rotation = 0.0
		sprite.position.y = -4.0

	anim = new_anim
	_apply_current_pose_texture(anim)
	shooting = shoot

	# Apply floor velocity.
	if found_floor:
		floor_h_velocity = state.get_contact_collider_velocity_at_position(floor_index).x
		velocity.x += floor_h_velocity

	# Apply gravity and set back the linear velocity.
	velocity += state.get_total_gravity() * step
	state.set_linear_velocity(velocity)


func _shot_bullet() -> void:
	shoot_time = 0
	var bullet := BULLET_SCENE.instantiate() as RigidBody2D
	var speed_scale: float = -1.0 if siding_left else 1.0

	bullet.position = position + bullet_shoot.position * Vector2(speed_scale, 1.0)
	get_parent().add_child(bullet)

	bullet.linear_velocity = Vector2(360.0 * speed_scale, -25.0)

	sprite_smoke.restart()
	sound_shoot.play()

	add_collision_exception_with(bullet)


func _spawn_enemy_above() -> void:
	var enemy := ENEMY_SCENE.instantiate() as RigidBody2D
	enemy.position = position + 50 * Vector2.UP
	get_parent().add_child(enemy)
