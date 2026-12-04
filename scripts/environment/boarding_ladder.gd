class_name BoardingLadder
extends Node3D
## A ladder on the outside of a hull (prefabs/environment/boarding_ladder.tscn,
## on both sides of the sailboat). Local space: the ladder stands on the hull
## face at the origin, +Z points out to sea, y 0 is the boat's waterline.
## A swimmer near the bottom presses Space (Swim) and climbs: up the rungs,
## over the rail and down onto the deck.

## Height of the rail top the climber goes over.
@export var rail_y: float = 2.0
## Deck height on the inside, where the climber steps off.
@export var deck_y: float = 1.0
## How far out from the hull face the climber hangs on the rungs.
@export var standoff: float = 0.45
## How far inside the hull face the climber steps down onto the deck.
@export var step_in: float = 0.75
## Grab zone (local): half width, and how far out to sea and how deep.
@export var grab_half_width: float = 0.9
@export var grab_out: float = 1.6
@export var grab_bottom_y: float = -2.5


func _ready() -> void:
	add_to_group(&"boarding_ladder")


## Feet at `world_pos` are close enough to the ladder to grab it.
func can_grab(world_pos: Vector3) -> bool:
	var l := to_local(world_pos)
	return absf(l.x) < grab_half_width and l.z > -0.2 and l.z < grab_out \
		and l.y > grab_bottom_y and l.y < rail_y


## Path for the climber's feet in local space: onto the rungs, up, over the
## rail and down onto the deck.
func climb_path(from_world: Vector3) -> PackedVector3Array:
	var start := to_local(from_world)
	var over := rail_y + 0.12
	return PackedVector3Array([
		start,
		Vector3(0.0, start.y, standoff),
		Vector3(0.0, over, standoff),
		Vector3(0.0, over, -step_in),
		Vector3(0.0, deck_y + 0.03, -step_in),
	])


## World yaw that faces the hull (local -Z).
func facing_yaw() -> float:
	var f := -global_basis.z
	return atan2(-f.x, -f.z)
