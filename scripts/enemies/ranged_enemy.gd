class_name RangedEnemy
extends Enemy
## Hunts the player, stops once it has a clear shot within attack_range and
## fires projectiles from its Muzzle. Projectile type is set in the prefab.

@export_group("Gun")
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 28.0
## Seconds between shots.
@export var fire_interval: float = 0.9
## Random aim error, in degrees.
@export var spread_deg: float = 3.0
## Height above the player's origin to aim at.
@export var aim_height: float = 0.45
## Delay before the first shot after getting into position.
@export var first_shot_delay: float = 0.5

@onready var muzzle: Marker3D = $GunMount/Muzzle

var _cooldown: float = 0.0


func _in_attack_position(dist: float) -> bool:
	return dist <= attack_range and has_line_of_sight(muzzle.global_position, _aim_point())


func _update_state(dist: float) -> void:
	var was_attacking := state == State.ATTACK
	super(dist)
	if state == State.ATTACK and not was_attacking:
		_cooldown = maxf(_cooldown, first_shot_delay)


func _attack(delta: float) -> void:
	_cooldown -= delta
	if _cooldown > 0.0 or projectile_scene == null:
		return
	# Only shoot once roughly facing the player.
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if -global_basis.z.dot(to_player.normalized()) < 0.9:
		return
	_cooldown = fire_interval
	_fire()


func _fire() -> void:
	var dir := muzzle.global_position.direction_to(_aim_point())
	var spread := deg_to_rad(spread_deg)
	dir = dir.rotated(Vector3.UP, randf_range(-spread, spread))
	var side := dir.cross(Vector3.UP).normalized()
	if not side.is_zero_approx():
		dir = dir.rotated(side, randf_range(-spread, spread))

	var projectile: Projectile = projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = muzzle.global_position
	projectile.look_at(muzzle.global_position + dir)
	projectile.launch(dir * projectile_speed)


func _aim_point() -> Vector3:
	return player.global_position + Vector3.UP * aim_height


func _reset_attack() -> void:
	_cooldown = 0.0
