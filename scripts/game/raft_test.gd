extends CanvasLayer
## Sailing test panel (boat waves scene). Shows the weather (a minute of
## sun, then a minute of storm with a chaotic sea, over and over), the wind
## against the boat, the sail, the anchor, the boat's speed and how long the
## player has stayed aboard. Going into the sea counts a fall (swim back and
## climb a boarding ladder); only drifting very far away puts the player
## back on the boat.

@export var ocean: Ocean
@export var weather: Weather
@export var boat: RigidBody3D
@export var player: CharacterBody3D
## Where the player is put back, in the boat's own space (just above the
## main deck, so they drop onto it).
@export var board_point: Vector3 = Vector3(0.0, 1.8, -7.5)
## Further than this from the boat (or this deep), the player is put back.
@export var reset_distance: float = 250.0
@export var reset_depth: float = 40.0

@onready var label: Label = $Label

var on_boat_time: float = 0.0
var best_time: float = 0.0
var falls: int = 0

var _swim: Swim
var _was_swimming: bool = false


func _ready() -> void:
	if player:
		_swim = player.get_node_or_null(^"Swim") as Swim


func _physics_process(delta: float) -> void:
	if ocean == null or boat == null or player == null:
		return
	var swimming := _swim != null and _swim.is_swimming()
	if swimming and not _was_swimming:
		falls += 1
		print("Fell in at %.1f s after %.1f s aboard (storm %d%%)" % [
			ocean.wave_time, on_boat_time, roundi(ocean.storm * 100.0)])
		on_boat_time = 0.0
	_was_swimming = swimming
	if not swimming:
		on_boat_time += delta
		best_time = maxf(best_time, on_boat_time)
	var pos := player.global_position
	if pos.distance_to(boat.global_position) > reset_distance \
			or pos.y < ocean.height_at(pos) - reset_depth:
		_put_back()
	_update_label()


func _put_back() -> void:
	player.velocity = Vector3.ZERO
	player.global_position = boat.to_global(board_point)


func _update_label() -> void:
	var sky := "STORM %d%%" % roundi(ocean.storm * 100.0)
	if weather and weather.is_sunny():
		sky = "SUNNY (storm in %.0f s)" % weather.next_change_in()
	elif weather:
		sky += " (calm in %.0f s)" % weather.next_change_in()
	var text := "Weather: %s" % sky
	var sail := boat.get_node_or_null(^"Sail") as Sail
	if sail and sail.wind():
		var w := sail.wind()
		# Where the wind comes from, relative to the bow (0 = head on).
		var from := -w.direction()
		var fwd := -boat.global_basis.z
		var rel := rad_to_deg(Vector2(fwd.x, fwd.z).angle_to(Vector2(from.x, from.z)))
		text += "\nWind %.0f m/s from %s %.0f deg%s" % [w.speed(),
			"starboard" if rel > 0.0 else "port", absf(rel), "  - SHIFTING!" if w.is_shifting() else ""]
		text += "\nSail up %d%%   swung %+.0f deg   square to wind %d%%" % [
			roundi(sail.hoist * 100.0), sail.angle, roundi(sail.square_to_wind() * 100.0)]
	var anchor := boat.get_node_or_null(^"AnchorWindlass") as BoatAnchor
	if anchor:
		text += "\nAnchor: %s" % ("holding" if anchor.holding else "dropping" if anchor.is_down else "up")
	var speed := boat.linear_velocity.dot(-boat.global_basis.z)
	text += "\nBoat speed %.1f m/s (%.1f knots)" % [speed, speed * 1.944]
	if _swim and _swim.is_climbing():
		text += "\nCLIMBING ABOARD"
	elif _swim and _swim.is_swimming():
		text += "\nSWIMMING%s - Space at a ladder climbs aboard" % ("" if _swim.is_at_surface() else " (under water)")
	text += "\nAboard: %.1f s   Best: %.1f s   Falls: %d" % [on_boat_time, best_time, falls]
	label.text = text
