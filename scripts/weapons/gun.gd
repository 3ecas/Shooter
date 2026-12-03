class_name Gun
extends Node3D
## Spawns the projectile prefab from the Muzzle marker.
## Mesh and muzzle position live in prefabs/weapons/gun.tscn.

@export var projectile_scene: PackedScene
@export var projectile_speed: float = 60.0
## Shots per second while the fire button is held.
@export var fire_rate: float = 8.0

@onready var muzzle: Marker3D = $Muzzle

var _cooldown: float = 0.0


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)


func try_fire(aim_point: Vector3) -> void:
	if _cooldown > 0.0 or projectile_scene == null:
		return
	_cooldown = 1.0 / fire_rate

	var projectile: Projectile = projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	var dir := muzzle.global_position.direction_to(aim_point)
	if dir.is_zero_approx():
		dir = -muzzle.global_basis.z
	projectile.global_position = muzzle.global_position
	projectile.look_at(muzzle.global_position + dir)
	projectile.launch(dir * projectile_speed)
