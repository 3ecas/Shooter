class_name Grapple
extends Node3D
## Web grapple on the right mouse button.
##   Tap   - shoots a web at any surface under the crosshair (walls, roofs,
##           the ground) and swings you on it like a pendulum. The web keeps its length: it never stretches
##           and never goes slack while you're in the air. When it touches a
##           corner or edge on the way it bends around it (the swing pivots
##           there, on the shorter rest of the web) and comes off again when
##           you swing back. Space (jump) lets go with a little hop up;
##           tapping at a new surface re-attaches there.
##   Hold  - after tap_time, reels you in along the web, building speed.
##           Letting go of a hold releases the web and flings you with that
##           momentum.
## The player calls physics_step() every physics frame, before
## move_and_slide(). The web line (Rope, one segment per bend) and its look
## are in the player prefab; the blob at the anchor reuses the ink splat
## prefab, tinted.

signal attached(anchor_point: Vector3)
signal detached
## Let go of the web with momentum: jumped off it, or let go of a pull.
signal launched

## Most bends the web can have at once (the Rope multimesh needs one segment
## more than this).
const MAX_BENDS := 10

@export_group("Aim")
@export var max_range: float = 45.0
## Only grab points at least this far above the player's feet. Very
## negative (the default) = anywhere: walls, roofs, the ground below you.
@export var min_height_above_feet: float = -1000.0
@export_flags_3d_physics var grab_mask: int = 1

@export_group("Swing")
## Pressing shorter than this is a tap (swing); longer is a hold (pull).
@export var tap_time: float = 0.2
## On attach the web is this fraction of the distance, so a tap yanks
## you up into a swing instead of leaving a slack line.
@export_range(0.5, 1.0) var attach_tighten: float = 0.85
## The web never gets shorter than this.
@export var min_rope_length: float = 2.0
## How fast the web corrects you back onto its length (speed per metre off).
@export var rope_stiffness: float = 8.0
## Fastest the web corrects you onto its length, in m/s.
@export var max_correction_speed: float = 12.0
## Upward kick when a web attaches while you're standing, so a tap from the
## ground lifts you into the swing instead of dragging you along the floor.
@export var ground_attach_hop: float = 5.0
## Upward speed added when you jump off a web.
@export var jump_off_velocity: float = 6.0

@export_group("Bending")
## Layers the web bends around.
@export_flags_3d_physics var bend_mask: int = 1
## How far a bend point sits off the surface it wraps around.
@export var bend_offset: float = 0.12
## Steps used to find exactly where the web first touched an edge.
@export var bend_search_steps: int = 8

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
## Let go when the mouse is freed (menus, alt-tab). Off only for automated
## tests, where the mouse can't be captured.
@export var needs_captured_mouse: bool = true

@export_group("Look")
## Seconds for the web to shoot out to the anchor.
@export var web_extend_time: float = 0.08
@export var web_color: Color = Color(0.95, 0.96, 1.0)
## Splat left where the web sticks (the ink splat prefab, tinted web_color).
@export var web_splat: PackedScene
## Where the web leaves the body (e.g. the rig's right hand). Empty = the
## first-person throwing hand.
@export var rope_origin: Node3D
## Same for the left hand: webs shot at something on the character's left
## come out of this hand.
@export var rope_origin_left: Node3D

@onready var rope: MultiMeshInstance3D = $Rope

var player: Player
var active: bool = false
var anchor: Vector3
## The anchor pushed a little off its surface: where the web actually pivots.
var anchor_out: Vector3
## Whole web length, from the anchor over every bend to you.
var rope_length: float = 0.0
var can_grab: bool = false
## Points the web bends around, in order from the anchor.
var bends := PackedVector3Array()
## True when the web was shot from the left hand (anchor on the left).
var left_handed: bool = false

# For each bend, the side it wraps on (normal of the plane the web bent in).
var _bend_sides := PackedVector3Array()
var _last_body := Vector3.ZERO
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

	if player.is_stunned() or (needs_captured_mouse and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):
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
				launched.emit()

	if not active:
		return
	if Input.is_action_just_pressed("jump"):
		release()
		player.velocity.y = maxf(player.velocity.y, 0.0) + jump_off_velocity
		launched.emit()
		return

	_update_bends()
	_pulling = _pressing and _held >= tap_time
	var pivot := pivot_point()
	var to_pivot := pivot - _body_point()
	var dist := to_pivot.length()
	if dist < 0.01:
		return
	var dir := to_pivot / dist
	var free := rope_length - bent_length()

	if _pulling:
		if bends.is_empty() and dist <= arrive_distance:
			var speed := player.velocity.length()
			player.velocity.y = maxf(player.velocity.y, speed * arrive_pop) + release_lift
			_pressing = false
			release()
			launched.emit()
			return
		player.velocity += dir * pull_accel * delta
		# Reel in: the web shortens to wherever the pull got you.
		rope_length = bent_length() + maxf(minf(free, dist), min_rope_length)
		free = rope_length - bent_length()
		if dist > free:
			_pull_onto_length(dir, dist - free)
	elif player.is_on_floor() and dist <= free:
		pass # standing under the web: the ground holds you, the web can sag
	elif dir.y < 0.0:
		# Pivot below you (web shot down at the ground or a roof): a rope
		# can pull you towards it but can't hold you up on top of it.
		if dist > free:
			_pull_onto_length(dir, dist - free)
	else:
		# A web of fixed length: no moving along it in either direction,
		# only around the pivot. Any drift off the length is corrected.
		player.velocity -= dir * player.velocity.dot(dir)
		player.velocity += dir * clampf((dist - free) * rope_stiffness,
			-max_correction_speed, max_correction_speed)

	if player.velocity.length() > max_speed:
		player.velocity = player.velocity.normalized() * max_speed
	_last_body = _body_point()


func release() -> void:
	if not active:
		return
	active = false
	_pulling = false
	bends.clear()
	_bend_sides.clear()
	rope.visible = false
	detached.emit()


func is_pulling() -> bool:
	return _pulling


## Point the swing turns around right now: the last bend, or the anchor.
func pivot_point() -> Vector3:
	return bends[bends.size() - 1] if not bends.is_empty() else anchor_out


## Length of web used up between the anchor and the pivot.
func bent_length() -> float:
	var total := 0.0
	var from := anchor_out
	for p in bends:
		total += from.distance_to(p)
		from = p
	return total


## Where the web leaves the body.
func rope_start() -> Vector3:
	if left_handed and rope_origin_left:
		return rope_origin_left.global_position
	if rope_origin:
		return rope_origin.global_position
	return player.hands.right_hand.release_point()


func _pull_onto_length(dir: Vector3, stretch: float) -> void:
	var inward := player.velocity.dot(dir)
	var wanted := minf(stretch * rope_stiffness, max_correction_speed)
	if inward < wanted:
		player.velocity += dir * (wanted - inward)


func _attach(hit: Dictionary) -> void:
	anchor = hit.position
	anchor_out = anchor + (hit.normal as Vector3) * bend_offset
	# Character's right is +X of the player body.
	left_handed = (anchor - player.global_position).dot(player.global_basis.x) < 0.0
	bends.clear()
	_bend_sides.clear()
	# Webs above you start a little short so a tap yanks you into a swing;
	# webs at something below you start at full length (hold to reel down).
	var tighten := attach_tighten if anchor.y > _body_point().y else 1.0
	rope_length = maxf(_body_point().distance_to(anchor_out) * tighten, min_rope_length)
	active = true
	_pulling = false
	_last_body = _body_point()
	if player.is_on_floor() and anchor.y > player.global_position.y + 1.0:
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


# --- Bending around corners ------------------------------------------------

func _update_bends() -> void:
	var body := _body_point()
	# Come off a bend once you've swung back past it and the web would run
	# straight from the point before it.
	while not bends.is_empty():
		var i := bends.size() - 1
		var before := anchor_out if i == 0 else bends[i - 1]
		var side := (bends[i] - before).cross(body - bends[i]).dot(_bend_sides[i])
		if side < 0.0 and _ray(before, body).is_empty():
			bends.remove_at(i)
			_bend_sides.remove_at(i)
		else:
			break
	# Bend around whatever now blocks the line from the pivot to you.
	for _guard in 3:
		if bends.size() >= MAX_BENDS:
			return
		var pivot := pivot_point()
		if _ray(pivot, body).is_empty():
			return
		var edge := _find_edge(pivot, _last_body, body)
		if edge.is_empty():
			return
		var point: Vector3 = edge.position + edge.normal * bend_offset
		var side := (point - pivot).cross(body - point)
		if side.length_squared() < 0.000001 or point.distance_to(pivot) < 0.2:
			return
		bends.append(point)
		_bend_sides.append(side.normalized())


## The web swept from (pivot -> clear) to (pivot -> blocked) this frame;
## finds where along that sweep it first touched something, and returns
## that hit (close to the edge it caught on).
func _find_edge(pivot: Vector3, clear: Vector3, blocked: Vector3) -> Dictionary:
	var lo := 0.0
	var hi := 1.0
	var hit := _ray(pivot, blocked)
	if not _ray(pivot, clear).is_empty():
		return hit # no clear line last frame either: use what blocks it now
	for _i in bend_search_steps:
		var mid := (lo + hi) * 0.5
		var h := _ray(pivot, clear.lerp(blocked, mid))
		if h.is_empty():
			lo = mid
		else:
			hi = mid
			hit = h
	return hit


## Ray between two web points (both sit just off any surface, so it doesn't
## hit the surface the web is stuck to).
func _ray(from: Vector3, to: Vector3) -> Dictionary:
	if from.distance_squared_to(to) < 0.25:
		return {}
	var query := PhysicsRayQueryParameters3D.create(from, to, bend_mask)
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(query)


# --- Drawing ---------------------------------------------------------------
# Drawn after the Rig has posed the arms this frame (process_priority in the
# prefab), so the web always starts in the hand.

func _process(delta: float) -> void:
	if not active:
		return
	_extend = minf(_extend + delta / maxf(web_extend_time, 0.001), 1.0)
	var hand := rope_start()
	# Web points from the hand back to the anchor.
	var points := PackedVector3Array([hand])
	for i in range(bends.size() - 1, -1, -1):
		points.append(bends[i])
	points.append(anchor)
	if _extend < 1.0:
		points = PackedVector3Array([hand, hand.lerp(anchor, _extend)])
	rope.global_transform = Transform3D.IDENTITY
	var mm := rope.multimesh
	var count := mini(points.size() - 1, mm.instance_count)
	mm.visible_instance_count = count
	for i in count:
		var from := points[i]
		var span := points[i + 1] - from
		var length := maxf(span.length(), 0.01)
		var b := InkSplat.basis_from_up(span / length)
		mm.set_instance_transform(i, Transform3D(Basis(b.x, b.y * length, b.z), from + span * 0.5))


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
