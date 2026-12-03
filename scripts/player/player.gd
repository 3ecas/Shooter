class_name Player
extends CharacterBody3D
## Player movement, mouse look, fire input, damage and stun.
## Visuals, collision, camera rig, throwing hands and Health are set up in
## prefabs/player/player.tscn (the Health signals are wired there too).

@export_group("Movement")
@export var move_speed: float = 7.0
@export var acceleration: float = 12.0
@export var air_control: float = 0.3
@export var jump_velocity: float = 5.0
## Multiplies the project's default gravity (lower = floatier jumps).
@export var gravity_scale: float = 1.0

@export_group("Look")
## Base sensitivity; the in-game Settings slider multiplies this.
@export var mouse_sensitivity: float = 0.0025
@export_range(-89.0, 0.0) var min_pitch_deg: float = -75.0
@export_range(0.0, 89.0) var max_pitch_deg: float = 60.0
## Max distance the crosshair ray checks to find what the hands should throw at.
@export var aim_distance: float = 500.0
## Layers the crosshair ray can hit (1 world + 4 enemies).
@export_flags_3d_physics var aim_mask: int = 1 | 8

@export_group("Animation")
## Horizontal speed at which the "run" animation plays at normal speed.
@export var run_anim_reference_speed: float = 7.0
## Below this horizontal speed the player counts as standing still.
@export var run_threshold: float = 0.6
## Cross-fade time between locomotion animations.
@export var anim_blend: float = 0.15

@onready var head: Node3D = $Head
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var camera: Camera3D = $Head/SpringArm3D/Camera3D
@onready var hands: InkHands = $Head/InkHands
@onready var health: Health = $Health

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _stun_left: float = 0.0
var _spawn_transform: Transform3D
var _anim_state: StringName = &"idle"
var _was_on_floor: bool = true
var _land_left: float = 0.0


func _ready() -> void:
	_spawn_transform = global_transform
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_emit_health.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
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
	var stunned := is_stunned()
	if stunned:
		_stun_left = maxf(_stun_left - delta, 0.0)
		if _stun_left == 0.0:
			GameEvents.player_stun_ended.emit()

	if not is_on_floor():
		velocity.y -= _gravity * gravity_scale * delta
	elif Input.is_action_just_pressed("jump") and not stunned:
		velocity.y = jump_velocity

	var input := Vector2.ZERO if stunned \
		else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	var accel := acceleration * (1.0 if is_on_floor() else air_control)
	var target := dir * move_speed
	velocity.x = lerpf(velocity.x, target.x, clampf(accel * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, target.z, clampf(accel * delta, 0.0, 1.0))
	move_and_slide()
	_update_animation(delta)

	if stunned:
		return
	if Input.is_action_pressed("fire") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		hands.try_fire(_get_aim_point())


## Picks the locomotion animation (idle / run / jump / fall / land) from the
## body's movement. The animations themselves live in the prefab's
## AnimationPlayer and also swing the hands via their "Sway" nodes.
func _update_animation(delta: float) -> void:
	var on_floor := is_on_floor()
	var just_landed := on_floor and not _was_on_floor
	_was_on_floor = on_floor
	_land_left = maxf(_land_left - delta, 0.0)
	var h_speed := Vector2(velocity.x, velocity.z).length()
	var next: StringName = &"idle"
	var speed := 1.0

	if not on_floor:
		next = &"jump" if velocity.y > 0.0 else &"fall"
	elif just_landed:
		next = &"land"
		_land_left = anim.get_animation(&"land").length
	elif _land_left > 0.0:
		next = &"land"
	elif h_speed > run_threshold:
		next = &"run"
		speed = clampf(h_speed / run_anim_reference_speed, 0.5, 1.6)

	anim.speed_scale = speed
	if next == _anim_state and not just_landed:
		return
	_anim_state = next
	anim.play(next, 0.05 if next == &"land" else anim_blend)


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


func _on_health_damaged(_amount: float, _current: float) -> void:
	_emit_health()
	GameEvents.player_damaged.emit()


func _on_health_died() -> void:
	GameEvents.player_died.emit()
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
