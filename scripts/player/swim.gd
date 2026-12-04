class_name Swim
extends Node
## Swimming for the player (the "Swim" child in prefabs/player/player.tscn).
## Takes over from walking once the chest goes under the Ocean surface
## (never inside a boat's hull, see Ocean.is_dry()):
##  - at the surface the chest floats just under the water and rides the
##    waves; W/S/A/D swim where you're facing, flat on the water. Look well
##    down and press W to dive;
##  - under water you swim straight where you're looking (up, down or
##    level), Space swims up, and you drift slowly up when idle;
##  - next to a BoardingLadder, Space climbs it and puts you on the deck.
## The Player calls physics_step() each physics frame; SwingArms reads the
## state to pose the body (front crawl at the surface, breaststroke under
## water, climbing on a ladder).

signal entered_water
signal left_water

@export var player: Player
## Shows while the camera is under water (a full-screen tint).
@export var underwater_tint: CanvasItem
## Height of the chest above the feet; it's what floats at the surface.
@export var chest_height: float = 0.95
## Swimming starts when the chest is this far under the surface (and the
## feet aren't on a floor).
@export var enter_depth: float = 0.15
## Walking into the sea (feet on the seabed or a beach), swimming starts once
## the chest is this deep; it stops again when the feet touch bottom with the
## chest less than `wade_exit` under, so you can wade ashore.
@export var wade_depth: float = 0.35
@export var wade_exit: float = 0.1
## Chest within this of the surface counts as swimming on the surface.
@export var surface_band: float = 0.4
## Where the chest rests at the surface (metres under the water).
@export var surface_rest: float = 0.12
## Swimming along the surface the body lies flat, so it floats this much
## higher (the chest's height above the body's middle) to keep the back at
## the water line.
@export var crawl_lift: float = 0.3

@export_group("Speed")
@export var surface_speed: float = 2.6
@export var dive_speed: float = 2.2
## How fast the swimmer gets up to speed / slows down (per second).
@export var acceleration: float = 2.5
## Look further down than this (degrees) and press forward to dive from the
## surface.
@export var dive_pitch_deg: float = 25.0
## Space under water swims up this fast.
@export var swim_up_speed: float = 2.0
## Drifts up this fast under water when not swimming.
@export var float_rise: float = 0.5
## Pulls the chest back to its rest depth at the surface (per second).
@export var surface_spring: float = 5.0

@export_group("Ladder")
## Climbing speed along a BoardingLadder (m/s).
@export var climb_speed: float = 1.3

var _swimming: bool = false
var _at_surface: bool = true
var _ocean: Ocean
var _ladder: BoardingLadder
var _climb_path: PackedVector3Array = []
var _climb_s: float = 0.0


func is_swimming() -> bool:
	return _swimming


func is_at_surface() -> bool:
	return _at_surface


func is_climbing() -> bool:
	return _ladder != null


## 0..1: how fast the swimmer is moving compared with full speed.
func move_amount() -> float:
	if player == null:
		return 0.0
	var top := surface_speed if _at_surface else dive_speed
	return clampf(player.velocity.length() / maxf(top, 0.01), 0.0, 1.0)


## Called by the Player each physics frame. Returns true while it moved the
## player itself (swimming or climbing), so the Player skips walking.
func physics_step(delta: float) -> bool:
	if _ladder:
		_climb(delta)
		return true
	if _ocean == null:
		_ocean = get_tree().get_first_node_in_group(&"ocean") as Ocean
		if _ocean == null:
			return false
	var feet := player.global_position
	var chest := feet + Vector3.UP * chest_height
	var depth := _ocean.height_at(feet) - chest.y
	var dry := _ocean.is_dry(chest)
	if not _swimming:
		var deep := depth > (wade_depth if player.is_on_floor() else enter_depth)
		if dry or not deep:
			return false
		_start()
	elif dry or depth < -0.6 or (player.is_on_floor() and depth < wade_exit):
		_stop()
		return false

	_at_surface = depth < surface_band
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var pitch := player.head.rotation.x
	var look := -(player.global_basis * Basis(Vector3.RIGHT, pitch)).z
	var dir := look * -input.y + player.global_basis.x * input.x
	var diving := pitch < -deg_to_rad(dive_pitch_deg) and input.y < 0.0
	if _at_surface and not diving:
		dir.y = 0.0
	elif _at_surface and dir.y > 0.0:
		dir.y = 0.0
	var want := dir.limit_length(1.0) * (surface_speed if _at_surface else dive_speed)
	if _at_surface and not diving:
		# Float: keep the chest just under the water and ride the waves.
		var rest := surface_rest - crawl_lift * smoothstep(0.15, 0.5, move_amount())
		want.y = clampf((depth - rest) * surface_spring, -2.5, 2.5) \
			+ _ocean.vertical_speed_at(feet)
	elif not _at_surface:
		if input == Vector2.ZERO:
			want.y += float_rise
		if Input.is_action_pressed("jump"):
			want.y = maxf(want.y, swim_up_speed)
	var k := 1.0 - exp(-acceleration * delta)
	var vk := 1.0 - exp(-acceleration * 2.0 * delta) if _at_surface else k
	player.velocity.x = lerpf(player.velocity.x, want.x, k)
	player.velocity.z = lerpf(player.velocity.z, want.z, k)
	player.velocity.y = lerpf(player.velocity.y, want.y, vk)
	player.move_and_slide()

	if Input.is_action_just_pressed("jump"):
		var ladder := _find_ladder(player.global_position)
		if ladder:
			_grab(ladder)
	return true


func _process(_delta: float) -> void:
	if underwater_tint == null:
		return
	var under := false
	var cam := get_viewport().get_camera_3d()
	if _ocean and cam:
		under = cam.global_position.y < _ocean.height_at(cam.global_position) - 0.05 \
			and not _ocean.is_dry(cam.global_position)
	underwater_tint.visible = under


func _start() -> void:
	_swimming = true
	_at_surface = true
	player.grapple.release()
	# The splash eats most of a fall.
	player.velocity *= Vector3(0.6, 0.35, 0.6)
	entered_water.emit()


func _stop() -> void:
	_swimming = false
	left_water.emit()


func _find_ladder(pos: Vector3) -> BoardingLadder:
	for node in get_tree().get_nodes_in_group(&"boarding_ladder"):
		var ladder := node as BoardingLadder
		if ladder and ladder.can_grab(pos):
			return ladder
	return null


func _grab(ladder: BoardingLadder) -> void:
	_ladder = ladder
	_climb_path = ladder.climb_path(player.global_position)
	_climb_s = 0.0
	player.velocity = Vector3.ZERO
	player.global_rotation = Vector3(0.0, ladder.facing_yaw(), 0.0)


func _climb(delta: float) -> void:
	_climb_s += climb_speed * delta
	var s := _climb_s
	var pos := _ladder.to_global(_climb_path[_climb_path.size() - 1])
	var done := true
	for i in _climb_path.size() - 1:
		var a := _ladder.to_global(_climb_path[i])
		var b := _ladder.to_global(_climb_path[i + 1])
		var seg := a.distance_to(b)
		if s <= seg:
			pos = a.lerp(b, s / maxf(seg, 0.001))
			done = false
			break
		s -= seg
	player.global_position = pos
	player.velocity = Vector3.ZERO
	if done:
		_ladder = null
		if _swimming:
			_stop()


## Climbing speed in m/s right now (0 when not climbing), for the arms.
func climb_rate() -> float:
	return climb_speed if _ladder else 0.0
