class_name Player
extends CharacterBody3D
## Player movement, mouse look and fire input.
## Visuals, collision, camera rig and gun are set up in prefabs/player/player.tscn.

@export_group("Movement")
@export var move_speed: float = 7.0
@export var acceleration: float = 12.0
@export var air_control: float = 0.3
@export var jump_velocity: float = 6.5

@export_group("Look")
@export var mouse_sensitivity: float = 0.0025
@export_range(-89.0, 0.0) var min_pitch_deg: float = -75.0
@export_range(0.0, 89.0) var max_pitch_deg: float = 60.0
## Max distance the crosshair ray checks to find what the gun should aim at.
@export var aim_distance: float = 500.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/SpringArm3D/Camera3D
@onready var gun: Gun = $Head/GunMount/Gun

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotation.x = clampf(
			head.rotation.x - event.relative.y * mouse_sensitivity,
			deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	var accel := acceleration * (1.0 if is_on_floor() else air_control)
	var target := dir * move_speed
	velocity.x = lerpf(velocity.x, target.x, clampf(accel * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, target.z, clampf(accel * delta, 0.0, 1.0))
	move_and_slide()

	if Input.is_action_just_pressed("reload"):
		gun.reload()
	if Input.is_action_pressed("fire") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		gun.try_fire(_get_aim_point())


## World point under the screen centre (crosshair), so shots from the
## shoulder-mounted gun land where the player is looking.
func _get_aim_point() -> Vector3:
	var from := camera.global_position
	var to := from - camera.global_basis.z * aim_distance
	var query := PhysicsRayQueryParameters3D.create(from, to, 1) # layer 1 = world
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else to
