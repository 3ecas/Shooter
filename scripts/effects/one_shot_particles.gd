extends CPUParticles3D
## Plays once on spawn and frees itself. Particle look is set in the prefab.


func _ready() -> void:
	emitting = true
	finished.connect(queue_free)
