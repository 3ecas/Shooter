extends Area3D
## Catches anything that falls off the edge of a test map and sends it back
## to its start (calls respawn() on it). Box size is set in the prefab.


func _on_body_entered(body: Node3D) -> void:
	if body.has_method(&"respawn"):
		body.respawn()
