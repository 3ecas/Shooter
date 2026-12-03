extends CanvasLayer
## Raft balance test (boat waves scene). Shows the sea state and how long
## the player has stayed on the raft. Falling in the water counts a fall,
## logs it, and puts the player back on the raft.

@export var ocean: Ocean
@export var raft: Node3D
@export var player: CharacterBody3D
## The player counts as fallen once this far below the water surface.
@export var fall_depth: float = 0.4
## Height above the raft centre where the player is put back.
@export var reset_height: float = 0.8

@onready var label: Label = $Label

var on_raft_time: float = 0.0
var best_time: float = 0.0
var falls: int = 0


func _physics_process(delta: float) -> void:
	if ocean == null or raft == null or player == null:
		return
	on_raft_time += delta
	best_time = maxf(best_time, on_raft_time)
	if player.global_position.y < ocean.height_at(player.global_position) - fall_depth:
		falls += 1
		print("Fell off after %.1f s (sea %s, wave scale %.2f m)" % [
			on_raft_time, "rough" if ocean.is_rough() else "calm", ocean.amplitude])
		on_raft_time = 0.0
		player.velocity = Vector3.ZERO
		player.global_position = raft.global_position + Vector3.UP * reset_height
	var sea := "ROUGH" if ocean.is_rough() else "CALM (rough in %.1f s)" % (ocean.calm_time - ocean.wave_time)
	label.text = "Sea: %s   wave scale %.2f m\nOn raft: %.1f s   Best: %.1f s   Falls: %d" % [
		sea, ocean.amplitude, on_raft_time, best_time, falls]
