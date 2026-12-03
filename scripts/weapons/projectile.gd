class_name Projectile
extends RigidBody3D
## Blob of ink. Damages whatever it hits that has a Health node, then bursts
## into a splash of droplets and leaves an ink stain on the surface.
## Physics settings (no gravity, CCD, contact reporting), the blob mesh and
## trail live in the prefab; ink_color tints all of them.

@export var damage: float = 25.0
## Seconds before the projectile removes itself if it hits nothing.
@export var lifetime: float = 3.0
@export var ink_color: Color = Color(0.1, 0.55, 1.0)
## Droplets thrown off the surface on impact.
@export var splash_effect: PackedScene
## Decal left on the surface on impact.
@export var splat_decal: PackedScene

@onready var blob: GeometryInstance3D = $Blob
@onready var trail: CPUParticles3D = $Trail

var _hit: bool = false


func _ready() -> void:
	blob.set_instance_shader_parameter(&"ink_color", ink_color)
	trail.color = ink_color
	get_tree().create_timer(lifetime, false).timeout.connect(queue_free)


## Call after placing the projectile at the muzzle: the trail only starts
## here so it doesn't leave droplets where the projectile was spawned.
func launch(initial_velocity: Vector3) -> void:
	linear_velocity = initial_velocity
	trail.emitting = true


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _hit or state.get_contact_count() == 0:
		return
	_hit = true
	var collider := state.get_contact_collider_object(0) as Node
	var point := state.get_contact_collider_position(0)
	var normal := state.get_contact_local_normal(0)
	if normal.is_zero_approx():
		normal = -state.linear_velocity.normalized()
	_impact.call_deferred(collider, point, normal)


func _impact(collider: Node, point: Vector3, normal: Vector3) -> void:
	var scene := get_tree().current_scene
	if is_instance_valid(collider):
		var health := collider.get_node_or_null("Health") as Health
		if health:
			health.take_damage(damage)

	if splash_effect:
		var splash: CPUParticles3D = splash_effect.instantiate()
		splash.color = ink_color
		scene.add_child(splash)
		splash.global_transform = Transform3D(InkSplat.basis_from_up(normal), point)

	if splat_decal:
		var splat: InkSplat = splat_decal.instantiate()
		# Stick to the thing we hit so the stain moves (and hides) with it.
		var parent: Node = collider if collider is Node3D and is_instance_valid(collider) else scene
		parent.add_child(splat)
		splat.place(point, normal, ink_color)

	queue_free()
