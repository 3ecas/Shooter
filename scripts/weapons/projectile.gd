class_name Projectile
extends RigidBody3D
## Small cube bullet. Physics settings (no gravity, CCD, contact reporting)
## are configured in prefabs/weapons/projectile.tscn.

@export var damage: float = 25.0
## Seconds before the projectile removes itself if it hits nothing.
@export var lifetime: float = 3.0
## Spawned where the projectile hits.
@export var impact_effect: PackedScene


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func launch(initial_velocity: Vector3) -> void:
	linear_velocity = initial_velocity


func _on_body_entered(body: Node) -> void:
	var health := body.get_node_or_null("Health") as Health
	if health:
		health.take_damage(damage)
	if impact_effect:
		var fx: Node3D = impact_effect.instantiate()
		get_tree().current_scene.add_child(fx)
		fx.global_position = global_position
	queue_free()
