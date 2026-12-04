class_name Player
extends CharacterBody3D
## Player movement, mouse look, fire input, damage and stun.
## Visuals, collision, camera rig, throwing hands, Health and the
## LocomotionAnimator (legs/arm swing) are set up in
## prefabs/player/player.tscn (the Health signals are wired there too).

## Left the ground with a jump (the Rig may roll).
signal jumped

## Team group the player joins (bots of the other team hunt it).
@export var team: StringName = &"team_blue"

@export_group("Movement")
@export var move_speed: float = 7.0
@export var acceleration: float = 12.0
@export var air_control: float = 0.3
## Steering acceleration while swinging or flying after a web, without
## braking the momentum you built up.
@export var swing_steer_accel: float = 10.0
## Slows flying momentum a little each second (0 = keeps it forever).
@export var air_momentum_drag: float = 0.15
## Take-off speed; with gravity_scale 2 this clears about 1.1 m.
@export var jump_velocity: float = 6.6
## Multiplies the project's default gravity (9.8). The character is small,
## so 2x makes jumps and falls feel as heavy as a real person's (lower =
## floatier).
@export var gravity_scale: float = 2.0

@export_group("Look")
## Base sensitivity; the in-game Settings slider multiplies this.
@export var mouse_sensitivity: float = 0.0025
@export_range(-89.0, 0.0) var min_pitch_deg: float = -75.0
@export_range(0.0, 89.0) var max_pitch_deg: float = 60.0
## Max distance the crosshair ray checks to find what the hands should throw at.
@export var aim_distance: float = 500.0
## Layers the crosshair ray can hit (1 world + 4 enemies).
@export_flags_3d_physics var aim_mask: int = 1 | 8

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/SpringArm3D/Camera3D
@onready var hands: InkHands = $Head/InkHands
@onready var grapple: Grapple = $Grapple
@onready var health: Health = $Health
## Takes over movement in the sea (missing on characters that can't swim).
@onready var swim: Swim = get_node_or_null(^"Swim") as Swim

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _stun_left: float = 0.0
var _spawn_transform: Transform3D
## True after letting go of a web until you land: air movement keeps speed.
var _air_momentum: bool = false
## Set while steering something (e.g. a RaftHelm): no walking, looking or
## firing; whoever seated the player moves them.
var _seated: bool = false
## While seated: keep the shoulder camera and mouse look.
var _seated_view: bool = false


func _ready() -> void:
	_spawn_transform = global_transform
	add_to_group(team)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_emit_health.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
			and (not _seated or _seated_view):
		var sens := mouse_sensitivity * Settings.mouse_sensitivity
		rotate_y(-event.relative.x * sens)
		head.rotation.x = clampf(
			head.rotation.x - event.relative.y * sens,
			deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
	elif event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# e.g. after alt-tabbing out: click to grab the mouse again.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if _seated:
		return
	var stunned := is_stunned()
	if stunned:
		_stun_left = maxf(_stun_left - delta, 0.0)
		if _stun_left == 0.0:
			GameEvents.player_stun_ended.emit()

	if swim and not stunned and swim.physics_step(delta):
		return

	if not is_on_floor():
		velocity.y -= _gravity * gravity_scale * delta
	elif Input.is_action_just_pressed("jump") and not stunned:
		velocity.y = jump_velocity
		jumped.emit()

	var input := Vector2.ZERO if stunned \
		else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	if not is_on_floor() and (grapple.active or _air_momentum):
		# Swinging / flying: steer, but don't brake towards walking speed.
		velocity.x += dir.x * swing_steer_accel * delta
		velocity.z += dir.z * swing_steer_accel * delta
		var damp := 1.0 - air_momentum_drag * delta
		velocity.x *= damp
		velocity.z *= damp
	else:
		var accel := acceleration * (1.0 if is_on_floor() else air_control)
		var target := dir * move_speed
		velocity.x = lerpf(velocity.x, target.x, clampf(accel * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, target.z, clampf(accel * delta, 0.0, 1.0))
	grapple.physics_step(delta)
	move_and_slide()
	if is_on_floor() and not grapple.active:
		_air_momentum = false

	if stunned:
		return
	if Input.is_action_pressed("fire") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		hands.try_fire(_get_aim_point())


## Hands control to something the player operates (a BoatStation): walking
## and firing stop until stand_up(). With keep_view the shoulder camera and
## mouse look stay on; otherwise the camera is switched off (the station
## shows its own).
func sit(keep_view: bool = false) -> void:
	_seated = true
	_seated_view = keep_view
	grapple.release()
	velocity = Vector3.ZERO
	camera.current = keep_view


## Back to walking, with the shoulder camera.
func stand_up() -> void:
	_seated = false
	velocity = Vector3.ZERO
	camera.current = true


func is_seated() -> bool:
	return _seated


func is_stunned() -> bool:
	return _stun_left > 0.0


## Called by melee enemies. Blocks movement, jumping and firing for
## `duration` seconds and shoves the player along `knockback`.
func stun(duration: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if health.is_dead:
		return
	_stun_left = maxf(_stun_left, duration)
	velocity += knockback
	GameEvents.player_stunned.emit(duration)


func _on_grapple_detached() -> void:
	_air_momentum = true


func _on_health_damaged(_amount: float, _current: float) -> void:
	_emit_health()
	GameEvents.player_damaged.emit()


func _on_health_died() -> void:
	GameEvents.player_died.emit()
	GameEvents.fighter_died.emit(team)
	respawn()


## Back to the starting spot with full health.
func respawn() -> void:
	grapple.release()
	_air_momentum = false
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	_stun_left = 0.0
	GameEvents.player_stun_ended.emit()
	health.reset()
	_emit_health()


func _emit_health() -> void:
	GameEvents.player_health_changed.emit(health.current, health.max_health)


## World point under the screen centre (crosshair), so blobs thrown from
## the hands land where the player is looking.
func _get_aim_point() -> Vector3:
	var from := camera.global_position
	var to := from - camera.global_basis.z * aim_distance
	var query := PhysicsRayQueryParameters3D.create(from, to, aim_mask)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else to
