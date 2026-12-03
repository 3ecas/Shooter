extends CanvasLayer
## Raft balance test (boat waves scene). Shows the weather (sunny, then a
## storm with a chaotic sea) and how long the player has stayed on the raft. Falling in the water counts a fall,
## logs it, and puts the player back on the raft.

@export var ocean: Ocean
@export var weather: Weather
@export var raft: Node3D
@export var player: CharacterBody3D
## The player counts as fallen once this far below the water surface and
## no longer over the raft (water washing over the deck doesn't count).
@export var fall_depth: float = 0.4
## Half size of the raft deck (x, z) in metres, plus a little margin.
@export var deck_half_size: Vector2 = Vector2(2.2, 3.2)
## Height above the deck where the player is put back (clear of the raft,
## so they drop onto it instead of being pushed out of it).
@export var reset_height: float = 1.2
## Sliding off again this soon after being put back counts as the same fall.
@export var refall_grace: float = 1.5

@onready var label: Label = $Label

var on_raft_time: float = 0.0
var best_time: float = 0.0
var falls: int = 0


func _physics_process(delta: float) -> void:
	if ocean == null or raft == null or player == null:
		return
	on_raft_time += delta
	best_time = maxf(best_time, on_raft_time)
	if _fallen() and not player.is_seated():
		if on_raft_time < refall_grace and falls > 0:
			_put_back()
			return
		falls += 1
		print("Fell off at %.1f s after %.1f s on the raft (storm %d%%)" % [
			ocean.wave_time, on_raft_time, roundi(ocean.storm * 100.0)])
		_put_back()
	_update_label()


func _put_back() -> void:
	on_raft_time = 0.0
	player.velocity = Vector3.ZERO
	player.global_position = raft.global_position + raft.global_basis.y * 0.2 \
		+ Vector3.UP * reset_height


func _fallen() -> bool:
	if player.global_position.y >= ocean.height_at(player.global_position) - fall_depth:
		return false
	var local := raft.global_transform.affine_inverse() * player.global_position
	return absf(local.x) > deck_half_size.x or absf(local.z) > deck_half_size.y or local.y < -0.3


func _update_label() -> void:
	var sky := "STORM %d%%" % roundi(ocean.storm * 100.0)
	if weather and weather.is_sunny():
		sky = "SUNNY (storm in %.1f s)" % weather.storm_in()
	label.text = "Weather: %s\nWave height here: %+.1f m\nOn raft: %.1f s   Best: %.1f s   Falls: %d" % [
		sky, ocean.height_at(raft.global_position) - ocean.global_position.y,
		on_raft_time, best_time, falls]
