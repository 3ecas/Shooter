class_name Target
extends StaticBody3D
## Shootable target. Flashes on hit, breaks on death, respawns after the
## RespawnTimer. Signal wiring (Health -> here, Timer -> here) is in the prefab.

@export var points: int = 10
@export var hit_flash_material: Material
@export var hit_flash_time: float = 0.08
@export var break_effect: PackedScene

@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var shape: CollisionShape3D = $CollisionShape3D
@onready var health: Health = $Health
@onready var respawn_timer: Timer = $RespawnTimer


func _on_damaged(_amount: float, _current: float) -> void:
	if hit_flash_material == null:
		return
	mesh.material_override = hit_flash_material
	await get_tree().create_timer(hit_flash_time).timeout
	if is_instance_valid(mesh):
		mesh.material_override = null


func _on_died() -> void:
	GameEvents.target_destroyed.emit(points)
	if break_effect:
		var fx: Node3D = break_effect.instantiate()
		get_tree().current_scene.add_child(fx)
		fx.global_position = mesh.global_position
	_set_active(false)
	respawn_timer.start()


func _on_respawn_timer_timeout() -> void:
	health.reset()
	_set_active(true)


func _set_active(active: bool) -> void:
	visible = active
	shape.set_deferred("disabled", not active)
