class_name SwingArms
extends Node3D
## On the player's Rig (prefabs/player/player.tscn); moves the upper body
## on top of the locomotion animations (which move the legs and squash the
## rig):
##  - walking / running / jumping: each arm swings with the opposite leg;
##  - on a web: the arm that shot it (left or right, by which side the web
##    went to) points along the web to where it bends or sticks, the other
##    arm reaches up beside it, and the body leans towards
##    the web, so the character hangs from it as it swings;
## Runs after the AnimationPlayer (process_priority in the prefab) so its
## pose goes on top of the animated one.
##  - free fall: dropping fast with no web, the body tips face down with
##    arms and legs spread like a skydiver;
##  - roll: on a jump or a launch off a web there's a `roll_chance` the
##    character tucks and does a front flip in the air;
##  - swimming (Swim): front crawl flat on the water when moving at the
##    surface, treading water when still; breaststroke and frog kick under
##    water, the body lined up with where you're looking; hand over hand
##    up a boarding ladder.

@export var grapple: Grapple
## Optional; poses the body while swimming / climbing a ladder.
@export var swim: Swim
## Shoulder pivots; each arm hangs down their -Y axis.
@export var right_shoulder: Node3D
@export var left_shoulder: Node3D
## Leg pivots the arms swing against (animated by the AnimationPlayer).
@export var left_leg: Node3D
@export var right_leg: Node3D
## How quickly the arms and body follow (higher = snappier).
@export var follow_speed: float = 14.0

@export_group("Arm swing")
## Arm swing per radian of the opposite leg's swing.
@export var arm_swing: float = 1.2
## Arms spread out a little from the body while in the air (radians).
@export var air_spread: float = 0.35

@export_group("Web")
## How far the body tilts towards the web (0 = stays upright, 1 = lines up
## with it).
@export_range(0.0, 1.0) var lean: float = 0.55
## The free hand reaches this far out to the side of the web (radians).
@export var free_hand_spread: float = 0.35

@export_group("Roll")
## Chance of a flip on each jump / launch off a web.
@export_range(0.0, 1.0) var roll_chance: float = 1.0 / 3.0
## Seconds a full flip takes.
@export var roll_time: float = 0.55
## Height (above the feet) the body flips around.
@export var roll_pivot_height: float = 0.65
## How far forward the arms tuck during the flip (radians).
@export var roll_tuck: float = 1.3

@export_group("Free fall")
## Falling faster than this (m/s, no web) starts the free-fall pose.
@export var fall_speed: float = 9.0
## How fast the pose blends in (per second); it blends out faster.
@export var fall_blend_in: float = 2.5
@export var fall_blend_out: float = 8.0
## How far the body tips forward, face down (degrees).
@export var fall_pitch: float = 80.0
## Arms out to the sides and up (radians from hanging; ~1.9 = skydiver).
@export var fall_arm_angle: float = 1.9
## Legs apart (radians each) and bent back a little.
@export var fall_leg_spread: float = 0.45
@export var fall_leg_bend: float = -0.35

var _right_rest: Basis
var _left_rest: Basis
# Last body tilt and the rig basis written; the animation's own basis is
# kept so the tilt goes on top of it.
var _tilt := Quaternion.IDENTITY
var _written := Basis.IDENTITY
var _anim_basis := Basis.IDENTITY
# Roll progress 0..1, or -1 when not rolling.
var _roll: float = -1.0
# 0..1 blend of the free-fall pose.
var _fall: float = 0.0
# Stroke cycle (radians), advanced faster the faster you swim / climb.
var _stroke: float = 0.0

@export_group("Swimming")
## Stroke cycles per second at full speed (a slow cycle when idle).
@export var stroke_rate: float = 0.9
## Body tilt (degrees) when treading water at the surface.
@export var tread_tilt: float = 12.0


func _ready() -> void:
	_right_rest = right_shoulder.basis
	_left_rest = left_shoulder.basis
	_anim_basis = basis
	_written = basis


## Connected to Player.jumped and Grapple.launched in the prefab.
func on_jump() -> void:
	if _roll < 0.0 and randf() < roll_chance:
		_roll = 0.0


func is_rolling() -> bool:
	return _roll >= 0.0


func _process(delta: float) -> void:
	var t := 1.0 - exp(-follow_speed * delta)
	var webbed := grapple != null and grapple.active
	var body := owner as CharacterBody3D
	if webbed:
		_roll = -1.0
	elif _roll >= 0.0:
		_roll += delta / maxf(roll_time, 0.01)
		if _roll >= 1.0 or (body and body.is_on_floor() and _roll > 0.3):
			_roll = -1.0

	if swim and (swim.is_swimming() or swim.is_climbing()):
		_roll = -1.0
		_fall = 0.0
		_swim_pose(delta, t)
		return

	var falling := body != null and not body.is_on_floor() and not webbed \
		and _roll < 0.0 and body.velocity.y < -fall_speed
	_fall = move_toward(_fall, 1.0 if falling else 0.0,
		delta * (fall_blend_in if falling else fall_blend_out))

	# Body tilt: towards the web, or face down in free fall.
	var want_tilt := Quaternion(Vector3.RIGHT, -deg_to_rad(fall_pitch) * smoothstep(0.0, 1.0, _fall))
	if webbed and not (body and body.is_on_floor()):
		var parent := get_parent_node_3d()
		var local_dir := parent.global_basis.orthonormalized().inverse() \
			* (grapple.pivot_point() - global_position).normalized()
		if local_dir.length_squared() > 0.0001:
			want_tilt = Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, local_dir.normalized()), lean)
	_tilt = _tilt.slerp(want_tilt, t)
	var flip := Quaternion.IDENTITY
	if _roll >= 0.0:
		flip = Quaternion(Vector3.RIGHT, -TAU * smoothstep(0.0, 1.0, _roll))
	_apply_rig(_tilt * flip)

	# Arms.
	if webbed:
		var target := grapple.pivot_point()
		var web_arm := left_shoulder if grapple.left_handed else right_shoulder
		var free_arm := right_shoulder if grapple.left_handed else left_shoulder
		var spread := free_hand_spread if grapple.left_handed else -free_hand_spread
		_aim(web_arm, (target - web_arm.global_position).normalized(), 0.0, t)
		_aim(free_arm, (target - free_arm.global_position).normalized(), spread, t)
		return
	var right_want: Basis
	var left_want: Basis
	if _roll >= 0.0:
		right_want = _right_rest * Basis(Vector3.RIGHT, roll_tuck)
		left_want = _left_rest * Basis(Vector3.RIGHT, roll_tuck)
	else:
		var spread := air_spread if body and not body.is_on_floor() else 0.0
		right_want = _right_rest * Basis(Vector3.FORWARD, -spread) \
			* Basis(Vector3.RIGHT, left_leg.rotation.x * arm_swing)
		left_want = _left_rest * Basis(Vector3.FORWARD, spread) \
			* Basis(Vector3.RIGHT, right_leg.rotation.x * arm_swing)
		if _fall > 0.0:
			var w := smoothstep(0.0, 1.0, _fall)
			right_want = _slerp(right_want, _right_rest * Basis(Vector3.FORWARD, -fall_arm_angle), w)
			left_want = _slerp(left_want, _left_rest * Basis(Vector3.FORWARD, fall_arm_angle), w)
			# Legs: on top of the animated pose (runs after the AnimationPlayer).
			left_leg.rotation = left_leg.rotation.lerp(Vector3(fall_leg_bend, 0.0, -fall_leg_spread), w)
			right_leg.rotation = right_leg.rotation.lerp(Vector3(fall_leg_bend, 0.0, fall_leg_spread), w)
	right_shoulder.basis = _slerp(right_shoulder.basis, right_want, t)
	left_shoulder.basis = _slerp(left_shoulder.basis, left_want, t)


func _swim_pose(delta: float, t: float) -> void:
	var climbing := swim.is_climbing()
	var move := swim.move_amount()
	_stroke += delta * TAU * stroke_rate * (1.6 if climbing else 0.35 + move)
	var p := _stroke
	var tilt := Quaternion.IDENTITY
	var right_want: Basis
	var left_want: Basis
	var left_leg_want: Vector3
	var right_leg_want: Vector3
	if climbing:
		# Hand over hand up the rungs, knees stepping up.
		right_want = _right_rest * Basis(Vector3.RIGHT, 2.5 + 0.45 * sin(p))
		left_want = _left_rest * Basis(Vector3.RIGHT, 2.5 - 0.45 * sin(p))
		right_leg_want = Vector3(0.55 + 0.45 * sin(p + PI * 0.5), 0.0, 0.05)
		left_leg_want = Vector3(0.55 - 0.45 * sin(p + PI * 0.5), 0.0, -0.05)
	elif swim.is_at_surface():
		# Front crawl when moving, treading water when still.
		var crawl := smoothstep(0.15, 0.5, move)
		tilt = Quaternion(Vector3.RIGHT, -deg_to_rad(lerpf(tread_tilt, 85.0, crawl)))
		var tr_right := _right_rest * Basis(Vector3.UP, 0.6 * sin(p)) * Basis(Vector3.FORWARD, -1.25)
		var tr_left := _left_rest * Basis(Vector3.UP, -0.6 * sin(p)) * Basis(Vector3.FORWARD, 1.25)
		# Arms circle: over the back (out of the water) and pull under the body.
		var cr_right := _right_rest * Basis(Vector3.FORWARD, -0.15) * Basis(Vector3.RIGHT, -p)
		var cr_left := _left_rest * Basis(Vector3.FORWARD, 0.15) * Basis(Vector3.RIGHT, -p - PI)
		right_want = _slerp(tr_right, cr_right, crawl)
		left_want = _slerp(tr_left, cr_left, crawl)
		var kick := sin(p * 3.0) * lerpf(0.55, 0.35, crawl)
		right_leg_want = Vector3(kick, 0.0, 0.12 * (1.0 - crawl))
		left_leg_want = Vector3(-kick, 0.0, -0.12 * (1.0 - crawl))
	else:
		# Under water: breaststroke, body along the look direction.
		var look_pitch := clampf((owner as Player).head.rotation.x, -1.3, 1.3) if owner is Player else 0.0
		var level := lerpf(deg_to_rad(40.0), PI * 0.5 - look_pitch, smoothstep(0.1, 0.4, move))
		tilt = Quaternion(Vector3.RIGHT, -level)
		var c := fposmod(p / TAU, 1.0)
		var bend := 0.0
		if c < 0.5:
			# Pull: arms sweep from overhead out round the sides to the hips.
			var k := smoothstep(0.0, 1.0, c / 0.5)
			var a := lerpf(PI - 0.25, 0.3, k)
			right_want = _right_rest * Basis(Vector3.FORWARD, -a)
			left_want = _left_rest * Basis(Vector3.FORWARD, a)
			bend = 1.0 - smoothstep(0.0, 1.0, minf(c / 0.2, 1.0))
		else:
			# Recover: hands come up under the chest and reach forward again.
			var k := smoothstep(0.0, 1.0, (c - 0.5) / 0.5)
			right_want = _right_rest * Basis(Vector3.FORWARD, -0.25 * k) * Basis(Vector3.RIGHT, PI * k)
			left_want = _left_rest * Basis(Vector3.FORWARD, 0.25 * k) * Basis(Vector3.RIGHT, PI * k)
			bend = smoothstep(0.0, 1.0, (c - 0.5) / 0.5)
		# Frog kick: knees draw up and out, then snap together.
		right_leg_want = Vector3(-0.8 * bend, 0.0, 0.45 * bend)
		left_leg_want = Vector3(-0.8 * bend, 0.0, -0.45 * bend)
	_tilt = _tilt.slerp(tilt, t * 0.5)
	_apply_rig(_tilt)
	right_shoulder.basis = _slerp(right_shoulder.basis, right_want, t)
	left_shoulder.basis = _slerp(left_shoulder.basis, left_want, t)
	right_leg.rotation = right_leg.rotation.lerp(right_leg_want, t)
	left_leg.rotation = left_leg.rotation.lerp(left_leg_want, t)


## Puts `extra` rotation on top of whatever the animation set, turning
## around the roll pivot rather than the feet.
func _apply_rig(extra: Quaternion) -> void:
	if not basis.is_equal_approx(_written):
		_anim_basis = basis # the AnimationPlayer wrote a new pose
	var rot := Basis(extra)
	basis = rot * _anim_basis
	_written = basis
	var pivot := Vector3.UP * roll_pivot_height
	position = pivot - rot * pivot


func _aim(shoulder: Node3D, dir: Vector3, spread: float, t: float) -> void:
	var holder := shoulder.get_parent_node_3d()
	var local := holder.global_basis.orthonormalized().inverse() * dir
	if spread != 0.0:
		local = local.rotated(Vector3.FORWARD, spread).normalized()
	var want := Basis(Quaternion(Vector3.DOWN, local.normalized()))
	shoulder.basis = _slerp(shoulder.basis, want, t)


func _slerp(from: Basis, to: Basis, t: float) -> Basis:
	return Basis(from.get_rotation_quaternion().slerp(to.get_rotation_quaternion(), t))
