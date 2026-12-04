class_name Sail
extends Node3D
## The boat's sails (on the mast in prefabs/environment/sailboat.tscn).
## `hoist` (0 = down, 1 = fully up) is set by the winch, `angle` (the boom's
## swing, degrees, + = to starboard) by the sheet handle (SailControl).
##
## Push: the wind across the sail, against the boat's own motion (apparent
## wind), presses on the sail along its normal. It is strongest when the
## sail is square to the wind and zero when the sail lines up with it. The
## boat's keel (Buoyancy.keel_drag) stops most of the sideways part, so the
## rest drives the boat forward. Applied above the deck, so the boat heels.

## The boat to push.
@export var boat: RigidBody3D
## Turns around the mast with the boom and the mainsail.
@export var boom_pivot: Node3D
## Turns the jib (front sail), part way, the same side as the boom.
@export var jib_pivot: Node3D
@export_range(0.0, 1.0) var jib_follow: float = 0.45
## Nodes scaled up/down as the sails go up and down (their meshes sit
## above their origin).
@export var hoist_nodes: Array[Node3D] = []
## Flag on the mast top that points downwind.
@export var wind_vane: Node3D

@export_group("Sail")
@export_range(0.0, 1.0) var hoist: float = 0.0
@export_range(-90.0, 90.0) var angle: float = 0.0
@export var max_angle: float = 85.0
## Push in m/s^2 with the sail fully up and square to a `reference_wind`
## m/s apparent wind (grows with the wind speed squared).
@export var sail_accel: float = 20.0
@export var reference_wind: float = 10.0
## Cap on (apparent wind / reference)^2, so storm gusts don't fling the boat.
@export var max_wind_factor: float = 1.8
## Height above the boat's centre where the push acts (higher = more heel).
@export var push_height: float = 0.5
## The sail scale never drops below this (a furled bundle on the boom).
@export var furled_scale: float = 0.06

var _wind: Wind
## Last push, for the HUD/test panel.
var push: Vector3 = Vector3.ZERO


func _ready() -> void:
	_wind = get_tree().get_first_node_in_group(&"wind") as Wind


func _physics_process(_delta: float) -> void:
	angle = clampf(angle, -max_angle, max_angle)
	hoist = clampf(hoist, 0.0, 1.0)
	_apply_pose()
	push = Vector3.ZERO
	if boat == null or _wind == null or hoist <= 0.0:
		return
	var apparent := _wind.velocity() - boat.linear_velocity
	apparent.y = 0.0
	var wind_speed := apparent.length()
	if wind_speed < 0.01:
		return
	var normal := sail_normal()
	var factor := minf(pow(wind_speed / reference_wind, 2.0), max_wind_factor)
	# A heeled sail catches less wind (it spills off the top), which keeps
	# gusts from laying the boat flat.
	var upright := clampf(boat.global_basis.y.dot(Vector3.UP), 0.0, 1.0)
	factor *= upright * upright
	# Square to the wind: |dot| = 1; along it: 0.
	push = normal * normal.dot(apparent / wind_speed) * sail_accel * boat.mass * hoist * factor
	boat.apply_force(push, boat.global_basis.y * push_height)


## Horizontal unit normal of the mainsail.
func sail_normal() -> Vector3:
	var n := boom_pivot.global_basis.x
	n.y = 0.0
	return n.normalized() if n.length_squared() > 0.0001 else Vector3.RIGHT


## How square the sail is to the wind (0 = along it, 1 = square).
func square_to_wind() -> float:
	if _wind == null:
		return 0.0
	var apparent := _wind.velocity() - (boat.linear_velocity if boat else Vector3.ZERO)
	apparent.y = 0.0
	return absf(sail_normal().dot(apparent.normalized())) if apparent.length() > 0.01 else 0.0


func wind() -> Wind:
	return _wind


func _process(_delta: float) -> void:
	_apply_pose()
	if wind_vane and _wind:
		var d := _wind.direction()
		wind_vane.global_rotation = Vector3(0.0, atan2(-d.x, -d.z), 0.0)


func _apply_pose() -> void:
	if boom_pivot:
		boom_pivot.rotation.y = deg_to_rad(angle)
	if jib_pivot:
		jib_pivot.rotation.y = deg_to_rad(-angle * jib_follow)
	var s := maxf(hoist, furled_scale)
	for n in hoist_nodes:
		n.scale = Vector3(1.0, s, 1.0)
