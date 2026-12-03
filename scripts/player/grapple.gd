class_name Grapple
extends Node3D
## Web grapple on the right mouse button.
##   Tap   - shoots a web at the surface under the crosshair and keeps you on
##           it, swinging like a pendulum. Space (jump) or another tap lets
##           go; tapping at a new surface re-attaches there.
##   Hold  - after tap_time, reels you in along the web, building speed.
##           Letting go of a hold releases the web and flings you with that
##           momentum.
## The player calls physics_step() every physics frame, before
## move_and_slide(). The web line (Rope) and its look are in the player
## prefab; the blob at the anchor reuses the ink splat prefab, tinted.

signal attached(anchor_point: Vector3)
signal detached

@export_group("Aim")
@export var max_range: float = 45.0
## Only grab points at least this far above the player's feet (no floors).
@export var min_height_above_feet: float = 1.0
@export_flags_3d_physics var grab_mask: int = 1

@export_group("Swing")
## Pressing shorter than this is a tap (swing); longer is a hold (pull).
@export var tap_time: float = 0.2
## On attach the web is this fraction of the distance, so a tap yanks
## you up into a swing instead of leaving a slack line.
@export_range(0.5, 1.0) var attach_tighten: float = 0.85
## The web never gets shorter than this.
@export var min_rope_length: float = 2.0
## How fast the web reels you back when stretched past its length
## (inward speed per metre of stretch).
@export var rope_stiffness: float = 8.0
## Upward kick when a web attaches while you're standing, so a tap from the
## ground lifts you into the swing instead of dragging you along the floor.
@export var ground_attach_hop: float = 5.0
## Speed you gain jumping off a web.
@export var jump_off_velocity: float = 6.0

@export_group("Pull")
## Acceleration towards the anchor while holding.
@export var pull_accel: float = 38.0
## Extra upward speed when you let go of a pull, for a nice arc.
@export var release_lift: float = 3.0
## Reaching this close to the anchor while pulling lets go automatically
## and pops you up, so the speed isn't lost slamming into the wall.
@export var arrive_distance: float = 3.5
## Fraction of your speed turned into upward speed on arrival.
@export_range(0.0, 1.0) var arrive_pop: float = 0.6
@export var max_speed: float = 32.0

@export_group("Look")
## Seconds for the web to shoot out to the anchor.
@export var web_extend_time: float = 0.08
@export var web_color: Color = Color(0.95, 0.96, 1.0)
## Splat left where the web sticks (the ink splat prefab, tinted web_color).
@export var web_splat: PackedScene

@onready var rope: MeshInstance3D = $Rope

var player: Player
var active: bool = false
var anchor: Vector3
var rope_length: float = 0.0
var can_grab: bool = false

var _pressing: bool = false
var _held: float = 0.0
var _pulling: bool = false
var _extend: float = 0.0
var _splat: Node


func _ready() -> void:
	player = owner as Player
	rope.visible = false


func physics_step(delta: float) -> void:
	var hit := _grab_ray()
	if can_grab != not hit.is_empty():
		can_grab = not hit.is_empty()
		GameEvents.grapple_target_changed.emit(can_grab)

	if player.is_stunned() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_pressing = false
		if active:
			release()
		return

	if Input.is_action_just_pressed("grapple"):
		if not hit.is_empty():
			_attach(hit)
			_pressing = true
			_held = 0.0
		elif active:
			release()
	if _pressing:
		_held += delta
		if Input.is_action_just_released("grapple") or not Input.is_action_pressed("grapple"):
			_pressing = false
			if _pulling:
				player.velocity.y += release_lift
				release()

	if not active:
		return
	if Input.is_action_just_pressed("jump"):
		release()
		player.velocity.y = maxf(player.velocity.y, 0.0) + jump_off_velocity
		return

	_pulling = _pressing and _held >= tap_time
	var to_anchor := anchor - _body_point()
	var dist := to_anchor.length()
	if dist < 0.01:
		return
	var dir := to_anchor / dist

	if _pulling:
		if dist <= arrive_distance:
			var speed := player.velocity.length()
			player.velocity.y = maxf(player.velocity.y, speed * arrive_pop) + release_lift
			_pressing = false
			release()
			return
		player.velocity += dir * pull_accel * delta
		rope_length = maxf(minf(rope_length, dist), min_rope_length)

	# The web is a rope, not a rod: it only stops you moving further away,
	# and reels you back in when stretched.
	if dist > rope_length:
		var inward := player.velocity.dot(dir)
		var wanted := (dist - rope_length) * rope_stiffness
		if inward < wanted:
			player.velocity += dir * (wanted - inward)

	if player.velocity.length() > max_speed:
		player.velocity = player.velocity.normalized() * max_speed


func release() -> void:
	if not active:
		return
	active = false
	_pulling = false
	rope.visible = false
	detached.emit()


func is_pulling() -> bool:
	return _pulling


func _attach(hit: Dictionary) -> void:
	anchor = hit.position
	rope_length = maxf(_body_point().distance_to(anchor) * attach_tighten, min_rope_length)
	active = true
	_pulling = false
	if player.is_on_floor():
		player.velocity.y = maxf(player.velocity.y, ground_attach_hop)
	_extend = 0.0
	rope.visible = true
	if web_splat:
		if is_instance_valid(_splat):
			_splat.queue_free()
		var splat: InkSplat = web_splat.instantiate()
		var parent: Node = hit.collider if hit.collider is Node3D else get_tree().current_scene
		parent.add_child(splat)
		splat.place(hit.position, hit.normal, web_color)
		_splat = splat
	attached.emit(anchor)


func _process(delta: float) -> void:
	if not active:
		return
	_extend = minf(_extend + delta / maxf(web_extend_time, 0.001), 1.0)
	var from := player.hands.right_hand.release_point()
	var to := from.lerp(anchor, _extend)
	var span := to - from
	var length := span.length()
	if length < 0.01:
		return
	var b := InkSplat.basis_from_up(span / length)
	rope.global_transform = Transform3D(Basis(b.x, b.y * length, b.z), from + span * 0.5)


## Surface under the crosshair that the web can stick to, or {} if none.
func _grab_ray() -> Dictionary:
	var cam := player.camera
	var from := cam.global_position
	var to := from - cam.global_basis.z * (max_range + 6.0)
	var query := PhysicsRayQueryParameters3D.create(from, to, grab_mask)
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {}
	if hit.position.distance_to(_body_point()) > max_range:
		return {}
	if hit.position.y < player.global_position.y + min_height_above_feet:
		return {}
	return hit


func _body_point() -> Vector3:
	return player.global_position + Vector3.UP * 0.6
