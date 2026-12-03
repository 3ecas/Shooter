class_name Projectile
extends RigidBody3D
## Small cube bullet. Physics settings (no gravity, CCD, contact reporting)
## are configured in prefabs/weapons/projectile.tscn.

## Seconds before the projectile removes itself if it hits nothing.
@export var lifetime: float = 3.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func launch(initial_velocity: Vector3) -> void:
	linear_velocity = initial_velocity


func _on_body_entered(_body: Node) -> void:
	queue_free()
