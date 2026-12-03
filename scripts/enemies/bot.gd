class_name Bot
extends Enemy
## AI fighter with the same body and throwing hands as the player. Joins its
## `team` group, hunts the nearest fighter of `target_group` over the navmesh
## (Enemy base), and once it has a clear throw it strafes, keeps its
## distance, hops now and then, and throws in bursts, letting its hands cool
## before they overheat. Team colours, ink and layers are set in
## prefabs/bots/bot_pink.tscn and bot_blue.tscn.

@export_group("Team")
## Group this bot belongs to: "team_blue" or "team_pink".
@export var team: StringName = &"team_pink"
## After each spawn the bot heads out through a random route point from the
## group "route_<team>" (one per lane in the level) before going straight
## for its target, so the team spreads over the lanes.
@export var route_reach_distance: float = 4.0

@export_group("Fight AI")
## Tries to stay about this far from its target while fighting.
@export var preferred_range: float = 12.0
## Backs off when the player is closer than this.
@export var min_range: float = 6.0
## Random time (min, max) before switching strafe direction.
@export var strafe_switch_time: Vector2 = Vector2(0.8, 2.2)
@export var jump_velocity: float = 5.0
## Chance per second of hopping while fighting.
@export var jump_chance: float = 0.25
## Random aim error in metres (higher = easier opponent).
@export var aim_error: float = 0.7
## 0 aims at where the player is, 1 fully leads their movement.
@export_range(0.0, 1.0) var lead_factor: float = 0.6
## Stops throwing at this heat and waits until resume_heat.
@export_range(0.0, 1.0) var burst_heat_limit: float = 0.85
@export_range(0.0, 1.0) var resume_heat: float = 0.3
## Height above the player's origin to aim at.
@export var aim_height: float = 0.45
## Only throws when facing the player at least this much (cosine).
@export_range(-1.0, 1.0) var facing_dot: float = 0.85

@onready var hands: InkHands = $Head/InkHands

var _strafe_sign: float = 1.0
var _strafe_left: float = 0.0
var _venting: bool = false
var _route_point: Node3D


func _ready() -> void:
	super()
	add_to_group(team)
	_pick_route()


func respawn() -> void:
	super()
	_pick_route()


func _pick_route() -> void:
	var points := get_tree().get_nodes_in_group(StringName("route_" + team))
	_route_point = points.pick_random() if not points.is_empty() else null


func _chase_goal() -> Vector3:
	if _route_point:
		var to_point := _route_point.global_position - global_position
		to_point.y = 0.0
		if to_point.length() > route_reach_distance:
			return _route_point.global_position
		_route_point = null
	return super()


func _in_attack_position(dist: float) -> bool:
	return dist <= attack_range and has_line_of_sight(hands.global_position, _aim_center())


func _attack(delta: float) -> void:
	_route_point = null # once fighting, stop heading for the lane
	if is_on_floor() and randf() < jump_chance * delta:
		velocity.y = jump_velocity

	if hands.overheated or hands.heat >= burst_heat_limit:
		_venting = true
	elif hands.heat <= resume_heat:
		_venting = false
	if _venting:
		return

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	if -global_basis.z.dot(to_target.normalized()) < facing_dot:
		return
	hands.try_fire(_aim_point())


func _attack_move_direction(delta: float) -> Vector3:
	_strafe_left -= delta
	if _strafe_left <= 0.0:
		_strafe_left = randf_range(strafe_switch_time.x, strafe_switch_time.y)
		_strafe_sign = -_strafe_sign if randf() < 0.7 else _strafe_sign
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	if dist < 0.01:
		return Vector3.ZERO
	var dir := to_target / dist
	var forward := 0.0
	if dist < min_range:
		forward = -1.0
	elif dist > preferred_range:
		forward = 0.6
	return (dir.cross(Vector3.UP) * _strafe_sign + dir * forward).normalized()


func _aim_center() -> Vector3:
	return target.global_position + Vector3.UP * aim_height


func _aim_point() -> Vector3:
	var point := _aim_center()
	var body := target as CharacterBody3D
	if body:
		var travel_time := hands.global_position.distance_to(point) / hands.projectile_speed
		point += body.velocity * travel_time * lead_factor
	return point + Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5), randf_range(-1.0, 1.0)) * aim_error


func _on_died() -> void:
	GameEvents.fighter_died.emit(team)
	super()


func _reset_attack() -> void:
	_venting = false
