class_name BoatStation
extends Node3D
## A spot on a boat the player operates (the helm, the sail winch, the sheet
## handle). Walk into its InteractZone and press interact (E) to take it:
## the player stands at `Seat` and rides along with the boat while
## _operate() reads the keys; E again lets go. Each prefab has a Seat
## (Marker3D), an InteractZone (Area3D, its body_entered / body_exited
## wired to this script) and a Prompt (Label3D). Subclasses override
## _operate() and optionally _on_taken() / _on_released().

## The boat this station is on (the prefab's parent).
@export var boat: RigidBody3D
## Keep the player's shoulder camera and mouse look while operating (off
## for stations that show their own camera, like the helm).
@export var keep_player_view: bool = true
## Text floating over the station when the player is close.
@export var prompt_text: String = "E - use"

@onready var seat: Marker3D = $Seat
@onready var prompt: Label3D = $Prompt

var operator: Player

var _nearby: Player


func _ready() -> void:
	prompt.visible = false
	prompt.text = prompt_text


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if operator:
		_release()
		get_viewport().set_input_as_handled()
	elif _nearby and not _nearby.is_seated():
		_take(_nearby)
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if operator == null or boat == null:
		return
	operator.global_position = seat.global_position
	if not keep_player_view:
		operator.global_rotation = Vector3(0.0, boat_heading(), 0.0)
	_operate(delta)


func _process(_delta: float) -> void:
	prompt.visible = operator == null and _nearby != null


## Per physics frame while someone operates the station.
func _operate(_delta: float) -> void:
	pass


func _on_taken() -> void:
	pass


func _on_released() -> void:
	pass


## Boat's facing (-Z) flattened onto the water.
func flat_forward() -> Vector3:
	var f := -boat.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.FORWARD


## Yaw angle of the boat's facing.
func boat_heading() -> float:
	var f := flat_forward()
	return atan2(-f.x, -f.z)


func _take(player: Player) -> void:
	operator = player
	player.sit(keep_player_view)
	_on_taken()


func _release() -> void:
	var player := operator
	operator = null
	player.global_position = seat.global_position + Vector3.UP * 0.1
	if not keep_player_view:
		player.global_rotation = Vector3(0.0, boat_heading(), 0.0)
		player.head.rotation.x = deg_to_rad(-10.0)
	_on_released()
	player.stand_up()


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_nearby = body


func _on_body_exited(body: Node3D) -> void:
	if body == _nearby:
		_nearby = null
