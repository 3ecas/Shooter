class_name BoatHelm
extends BoatStation
## Tiller at the back of the boat (prefabs/environment/boat_helm.tscn).
## Taking it switches to the helm's chase camera; A/D push the tiller to
## turn the boat (the rudder bites harder the faster the boat moves) and
## the mouse swings the camera around the boat. The boat itself is driven
## by the wind on its sail (see Sail). The chase camera follows the boat's
## position and heading only (not its pitch and roll), so the view doesn't
## spin as it rides the waves.

@export_group("Steering")
## Turning strength (torque per kg of boat) at `full_rudder_speed`.
@export var turn_strength: float = 7.0
## Turning strength left when the boat is standing still (a rudder needs
## water flowing past it).
@export_range(0.0, 1.0) var standstill_turn: float = 0.3
## Forward speed (m/s) at which the rudder reaches full strength.
@export var full_rudder_speed: float = 3.0
## Optional small motor: forward push in m/s^2 on W/S (0 = sail only).
@export var motor_thrust: float = 0.0
## Most the tiller swings either way, for the look (degrees).
@export var tiller_angle: float = 35.0

@export_group("Camera")
## Camera position behind the boat: (sideways, up, back) in metres.
@export var camera_offset: Vector3 = Vector3(0.0, 5.5, 13.0)
## Point the camera looks at, relative to the boat (up, ahead).
@export var look_height: float = 2.0
@export var look_ahead: float = 4.0
## How quickly the camera catches up (higher = stiffer).
@export var follow_speed: float = 6.0
@export var mouse_sensitivity: float = 0.004
## Seconds before the camera drifts back behind the boat after the mouse
## swung it around (0 = stays where you leave it).
@export var recenter_delay: float = 2.5

@onready var camera: Camera3D = $DriveCamera
@onready var tiller: Node3D = $Tiller

var _orbit: float = 0.0
var _since_mouse: float = 0.0
var _heading: float = 0.0
var _steer: float = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if operator and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_orbit = wrapf(_orbit - event.relative.x * mouse_sensitivity, -PI, PI)
		_since_mouse = 0.0
	super(event)


func _operate(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	_steer = move_toward(_steer, input.x, delta * 3.0)
	var speed := boat.linear_velocity.dot(flat_forward())
	var bite := clampf(standstill_turn + speed / maxf(full_rudder_speed, 0.01), standstill_turn, 1.0)
	if speed < -0.3:
		bite = -bite # going backwards: the rudder turns the other way
	boat.apply_torque(Vector3.UP * -_steer * turn_strength * boat.mass * bite)
	if motor_thrust > 0.0:
		boat.apply_central_force(flat_forward() * -input.y * motor_thrust * boat.mass)


func _process(delta: float) -> void:
	super(delta)
	if operator == null:
		_steer = move_toward(_steer, 0.0, delta * 2.0)
	tiller.rotation.y = deg_to_rad(tiller_angle) * _steer
	if operator == null:
		return
	_since_mouse += delta
	if recenter_delay > 0.0 and _since_mouse > recenter_delay:
		_orbit = lerp_angle(_orbit, 0.0, 1.0 - exp(-1.5 * delta))
	_heading = lerp_angle(_heading, boat_heading(), 1.0 - exp(-follow_speed * delta))
	var yaw := Basis(Vector3.UP, _heading + _orbit)
	var center := boat.global_position
	var target := center + yaw * camera_offset
	camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-follow_speed * delta))
	camera.look_at(center + Vector3.UP * look_height + yaw * Vector3(0.0, 0.0, -look_ahead), Vector3.UP)


func _on_taken() -> void:
	_orbit = 0.0
	_since_mouse = 0.0
	_heading = boat_heading()
	camera.global_position = boat.global_position + Basis(Vector3.UP, _heading) * camera_offset
	camera.make_current()


func _on_released() -> void:
	camera.current = false
