class_name RaftHelm
extends Node3D
## Steering spot on a raft (prefabs/environment/raft_helm.tscn, placed in
## prefabs/environment/raft.tscn). Walk up to it and press interact (E) to
## take the helm: the player stands at `Seat`, the view switches to the
## helm's chase camera, W/S push the raft forward/back and A/D turn it, and
## the mouse swings the camera around the raft. Interact again to let go and
## go back to the player's shoulder view.
## The chase camera follows the raft's position and heading only (not its
## pitch and roll), so the view doesn't spin as it rides the waves.

## The raft this helm drives (the prefab's parent).
@export var raft: RigidBody3D

@export_group("Driving")
## Forward push, as acceleration in m/s^2 (the water's drag balances it out
## at a top speed of a few m/s).
@export var thrust: float = 6.0
## Backwards push as a fraction of thrust.
@export_range(0.0, 1.0) var reverse_fraction: float = 0.5
## Turning strength (torque per kg of raft).
@export var turn_strength: float = 4.0
## No push while the raft's middle is this far clear of the water (in the
## air off a wave).
@export var max_height_above_water: float = 0.4

@export_group("Camera")
## Camera position behind the raft: (sideways, up, back) in metres.
@export var camera_offset: Vector3 = Vector3(0.0, 4.5, 10.0)
## Point the camera looks at, relative to the raft (up, ahead).
@export var look_height: float = 1.0
@export var look_ahead: float = 4.0
## How quickly the camera catches up (higher = stiffer).
@export var follow_speed: float = 6.0
@export var mouse_sensitivity: float = 0.004
## Seconds before the camera drifts back behind the raft after the mouse
## swung it around (0 = stays where you leave it).
@export var recenter_delay: float = 2.5

@onready var seat: Marker3D = $Seat
@onready var camera: Camera3D = $DriveCamera
@onready var prompt: Label3D = $Prompt

var driver: Player

var _nearby: Player
var _orbit: float = 0.0
var _since_mouse: float = 0.0
var _heading: float = 0.0


func _ready() -> void:
	prompt.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if driver:
			_release()
			get_viewport().set_input_as_handled()
		elif _nearby and not _nearby.is_seated():
			_take(_nearby)
			get_viewport().set_input_as_handled()
	elif driver and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_orbit = wrapf(_orbit - event.relative.x * mouse_sensitivity, -PI, PI)
		_since_mouse = 0.0


func _physics_process(_delta: float) -> void:
	if driver == null or raft == null:
		return
	driver.global_position = seat.global_position
	driver.global_rotation = Vector3(0.0, _raft_heading(), 0.0)
	if raft.global_position.y - _water_height() > max_height_above_water:
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := _flat_forward()
	var push := -input.y
	if push < 0.0:
		push *= reverse_fraction
	raft.apply_central_force(forward * push * thrust * raft.mass)
	raft.apply_torque(Vector3.UP * -input.x * turn_strength * raft.mass)


func _process(delta: float) -> void:
	prompt.visible = driver == null and _nearby != null
	if driver == null:
		return
	_since_mouse += delta
	if recenter_delay > 0.0 and _since_mouse > recenter_delay:
		_orbit = lerp_angle(_orbit, 0.0, 1.0 - exp(-1.5 * delta))
	_heading = lerp_angle(_heading, _raft_heading(), 1.0 - exp(-follow_speed * delta))
	var yaw := Basis(Vector3.UP, _heading + _orbit)
	var center := raft.global_position
	var target := center + yaw * camera_offset
	camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-follow_speed * delta))
	var look := center + Vector3.UP * look_height + yaw * Vector3(0.0, 0.0, -look_ahead)
	camera.look_at(look, Vector3.UP)


func _take(player: Player) -> void:
	driver = player
	player.sit()
	_orbit = 0.0
	_since_mouse = 0.0
	_heading = _raft_heading()
	var yaw := Basis(Vector3.UP, _heading)
	camera.global_position = raft.global_position + yaw * camera_offset
	camera.make_current()


func _release() -> void:
	var player := driver
	driver = null
	camera.current = false
	player.global_position = seat.global_position + Vector3.UP * 0.1
	player.global_rotation = Vector3(0.0, _raft_heading(), 0.0)
	player.head.rotation.x = deg_to_rad(-10.0)
	player.stand_up()


## Raft's facing (-Z) flattened onto the water.
func _flat_forward() -> Vector3:
	var f := -raft.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.FORWARD


## Yaw angle of the raft's facing.
func _raft_heading() -> float:
	var f := _flat_forward()
	return atan2(-f.x, -f.z)


func _water_height() -> float:
	var ocean := raft.get(&"ocean") as Ocean
	return ocean.height_at(raft.global_position) if ocean else -INF


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_nearby = body


func _on_body_exited(body: Node3D) -> void:
	if body == _nearby:
		_nearby = null
