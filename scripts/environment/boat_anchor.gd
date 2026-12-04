class_name BoatAnchor
extends Node3D
## Anchor windlass on the bow (prefabs/environment/anchor_windlass.tscn).
## Walk up and press E to drop the anchor, E again to raise it. The anchor
## (a node on the boat) is let down on its chain; once it's at the bottom it
## holds the boat where it was: the boat keeps rocking, heaving and turning
## a little with the sea, but the wind and sails can't move it away. Raising
## the anchor frees the boat at once.

signal dropped
signal raised

@export var boat: RigidBody3D
## The anchor, at its stowed spot hanging from the bow (lowered from there).
@export var anchor_node: Node3D
## Unit-length chain (centred mesh, along Y), stretched from the stowed spot
## down to the anchor.
@export var chain: Node3D
@export var drop_depth: float = 7.0
@export var drop_speed: float = 2.5
@export var raise_speed: float = 1.4

@export_group("Hold")
## How hard the anchor pulls the boat back to where it was dropped (per
## second squared), how much it damps drifting (per second), and the most
## it can pull (m/s^2, enough to beat full sails in a storm).
@export var hold_stiffness: float = 3.0
@export var hold_damping: float = 3.5
@export var max_hold_accel: float = 45.0
## Damps the boat turning round its anchor (per second).
@export var yaw_damping: float = 1.2

@export_group("Prompt")
@export var drop_text: String = "E - drop anchor"
@export var raise_text: String = "E - raise anchor"

@onready var prompt: Label3D = $Prompt

var is_down: bool = false
## Holding the boat (anchor all the way down).
var holding: bool = false
var _depth: float = 0.0
var _hold_at: Vector3
var _anchor_rest: Vector3
var _nearby: Player


func _ready() -> void:
	if anchor_node:
		_anchor_rest = anchor_node.position
	_apply_depth()


func _unhandled_input(event: InputEvent) -> void:
	if _nearby and event.is_action_pressed("interact") and not _nearby.is_seated():
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	is_down = not is_down
	if is_down:
		dropped.emit()
	else:
		holding = false
		raised.emit()


func _physics_process(delta: float) -> void:
	var target := drop_depth if is_down else 0.0
	_depth = move_toward(_depth, target, (drop_speed if is_down else raise_speed) * delta)
	_apply_depth()
	if is_down and not holding and _depth >= drop_depth - 0.001:
		holding = true
		_hold_at = boat.global_position
	if not holding or boat == null:
		return
	var off := _hold_at - boat.global_position
	off.y = 0.0
	var v := boat.linear_velocity
	v.y = 0.0
	var accel := (off * hold_stiffness - v * hold_damping).limit_length(max_hold_accel)
	boat.apply_central_force(accel * boat.mass)
	boat.apply_torque(Vector3.UP * -boat.angular_velocity.y * yaw_damping * boat.mass * 10.0)


func _process(_delta: float) -> void:
	prompt.visible = _nearby != null and not _nearby.is_seated()
	prompt.text = raise_text if is_down else drop_text


func _apply_depth() -> void:
	if anchor_node:
		anchor_node.position = _anchor_rest + Vector3.DOWN * _depth
	if chain:
		chain.visible = _depth > 0.05
		chain.position = _anchor_rest + Vector3.DOWN * (_depth * 0.5)
		chain.scale = Vector3(1.0, maxf(_depth, 0.01), 1.0)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_nearby = body


func _on_body_exited(body: Node3D) -> void:
	if body == _nearby:
		_nearby = null
