class_name Gun
extends Node3D
## Spawns the projectile prefab from the Muzzle marker and manages ammo.
## Mesh, muzzle position and projectile type live in prefabs/weapons/gun.tscn.

@export var projectile_scene: PackedScene
@export var projectile_speed: float = 60.0
## Shots per second while the fire button is held.
@export var fire_rate: float = 8.0

@export_group("Ammo")
@export var magazine_size: int = 30
@export var reserve_ammo: int = 120
@export var reload_time: float = 1.5

@onready var muzzle: Marker3D = $Muzzle
@onready var reload_timer: Timer = $ReloadTimer

var ammo_in_magazine: int
var _cooldown: float = 0.0


func _ready() -> void:
	ammo_in_magazine = magazine_size
	# Deferred so the HUD (later in the tree) is connected before the first update.
	_emit_ammo.call_deferred()


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)


func is_reloading() -> bool:
	return not reload_timer.is_stopped()


func try_fire(aim_point: Vector3) -> void:
	if _cooldown > 0.0 or projectile_scene == null or is_reloading():
		return
	if ammo_in_magazine <= 0:
		reload()
		return
	_cooldown = 1.0 / fire_rate
	ammo_in_magazine -= 1
	_emit_ammo()

	var projectile: Projectile = projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	var dir := muzzle.global_position.direction_to(aim_point)
	if dir.is_zero_approx():
		dir = -muzzle.global_basis.z
	projectile.global_position = muzzle.global_position
	projectile.look_at(muzzle.global_position + dir)
	projectile.launch(dir * projectile_speed)

	if ammo_in_magazine == 0:
		reload()


func reload() -> void:
	if is_reloading() or ammo_in_magazine >= magazine_size or reserve_ammo <= 0:
		return
	reload_timer.start(reload_time)
	GameEvents.reload_started.emit(reload_time)


func _on_reload_timer_timeout() -> void:
	var needed := mini(magazine_size - ammo_in_magazine, reserve_ammo)
	ammo_in_magazine += needed
	reserve_ammo -= needed
	_emit_ammo()
	GameEvents.reload_finished.emit()


func _emit_ammo() -> void:
	GameEvents.ammo_changed.emit(ammo_in_magazine, reserve_ammo)
