class_name Rival
extends Enemy
## The 1v1 opponent. Same body and throwing hands as the player, pink ink.
## Hunts the player over the navmesh (Enemy base), and once it has a clear
## throw it strafes, keeps its distance, hops now and then, and throws in
## bursts, letting its hands cool before they overheat. Nodes, hands and
## animations are set up in prefabs/enemies/rival.tscn.

@export_group("Duel AI")
## Tries to stay about this far from the player while fighting.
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


func _in_attack_position(dist: float) -> bool:
	return dist <= attack_range and has_line_of_sight(hands.global_position, _aim_center())


func _attack(delta: float) -> void:
	if is_on_floor() and randf() < jump_chance * delta:
		velocity.y = jump_velocity

	if hands.overheated or hands.heat >= burst_heat_limit:
		_venting = true
	elif hands.heat <= resume_heat:
		_venting = false
	if _venting:
		return

	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if -global_basis.z.dot(to_player.normalized()) < facing_dot:
		return
	hands.try_fire(_aim_point())


func _attack_move_direction(delta: float) -> Vector3:
	_strafe_left -= delta
	if _strafe_left <= 0.0:
		_strafe_left = randf_range(strafe_switch_time.x, strafe_switch_time.y)
		_strafe_sign = -_strafe_sign if randf() < 0.7 else _strafe_sign
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	if dist < 0.01:
		return Vector3.ZERO
	var dir := to_player / dist
	var forward := 0.0
	if dist < min_range:
		forward = -1.0
	elif dist > preferred_range:
		forward = 0.6
	return (dir.cross(Vector3.UP) * _strafe_sign + dir * forward).normalized()


func _aim_center() -> Vector3:
	return player.global_position + Vector3.UP * aim_height


func _aim_point() -> Vector3:
	var target := _aim_center()
	var body := player as CharacterBody3D
	if body:
		var travel_time := hands.global_position.distance_to(target) / hands.projectile_speed
		target += body.velocity * travel_time * lead_factor
	return target + Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5), randf_range(-1.0, 1.0)) * aim_error


func _on_died() -> void:
	GameEvents.rival_defeated.emit()
	super()


func _reset_attack() -> void:
	_venting = false
