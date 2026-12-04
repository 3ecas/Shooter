class_name WaterMask
extends Node3D
## Keeps the ocean from being drawn inside a hull, so a cabin below the
## waterline stays dry (a child of prefabs/environment/sailboat.tscn). The
## hull's outline in this node's space: a box from `bow_start_z` back to
## `aft_z`, `half_width` either side, narrowing to a point at `bow_tip_z`,
## between `bottom_y` and `top_y`. Sends it to the Ocean every frame.

@export var half_width: float = 1.6
@export var aft_z: float = 3.8
@export var bow_start_z: float = -2.6
@export var bow_tip_z: float = -5.1
@export var bottom_y: float = -1.4
@export var top_y: float = 2.2

var _ocean: Ocean


func _ready() -> void:
	_ocean = get_tree().get_first_node_in_group(&"ocean") as Ocean


func _process(_delta: float) -> void:
	if _ocean == null:
		_ocean = get_tree().get_first_node_in_group(&"ocean") as Ocean
		if _ocean == null:
			return
	_ocean.set_water_mask(global_transform.affine_inverse(),
		Vector4(half_width, aft_z, bow_start_z, bow_tip_z), Vector2(bottom_y, top_y))


func _exit_tree() -> void:
	if _ocean and is_instance_valid(_ocean):
		_ocean.clear_water_mask()
