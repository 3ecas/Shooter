extends CPUParticles3D
## Plays once on spawn and frees itself. Particle look is set in the prefab.
## Emission starts deferred so whoever spawns it can position it first,
## otherwise the first burst comes out at the world origin.


func _ready() -> void:
	finished.connect(queue_free)
	set_deferred("emitting", true)
