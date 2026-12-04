class_name Buoyancy
extends RigidBody3D
## Makes a rigid body float on an Ocean. Every child of the "FloatPoints"
## node (set up in the prefab, e.g. the raft's corners) is pushed up by how
## deep it sits below the water there, and slowed by the water while it is
## submerged. Each point pulls only on its own part of the body, so with a
## grid of points the body tilts and rocks along the shape of the waves.
## Vertical water resistance is measured against the moving surface, so the
## body rides the waves instead of lagging behind them.

## The sea to float on; if empty, the first node in the "ocean" group.
@export var ocean: Ocean
## How deep the float points sink at rest (smaller = floats higher, stiffer).
@export var float_depth: float = 0.08
## Depth past which a point pushes no harder.
@export var max_depth: float = 0.6
## Water resistance on each submerged point (per kg of body mass).
@export var water_drag: float = 1.0
## Vertical resistance relative to the moving surface (per kg). Higher sticks
## the body to the waves, lower lets it bob.
@export var heave_drag: float = 7.0
## Sideways push down the wave slope, so waves shove the body around.
@export var wave_push: float = 0.6
## Extra water resistance across the body's sideways (X) axis while it's
## in the water, per kg: a keel. Lets a sail drive a boat forward instead of
## pushing it sideways. 0 = none (a raft).
@export var keel_drag: float = 0.0

@onready var _points: Array[Node] = $FloatPoints.get_children()

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	if ocean == null:
		ocean = get_tree().get_first_node_in_group(&"ocean") as Ocean


func _physics_process(_delta: float) -> void:
	if ocean == null or _points.is_empty():
		return
	var n := float(_points.size())
	var stiffness := mass * _gravity * gravity_scale / (n * float_depth)
	var wet_points := 0
	for node in _points:
		var point := (node as Node3D).global_position
		var water := ocean.height_at(point)
		var depth := water - point.y
		if depth <= 0.0:
			continue
		wet_points += 1
		var offset := point - global_position
		var force := Vector3.UP * stiffness * minf(depth, max_depth)
		var point_velocity := linear_velocity + angular_velocity.cross(offset)
		var wet := clampf(depth / float_depth, 0.0, 1.0)
		var flat_velocity := Vector3(point_velocity.x, 0.0, point_velocity.z)
		force -= flat_velocity * water_drag * mass / n * wet
		var heave := point_velocity.y - ocean.vertical_speed_at(point)
		force.y -= heave * heave_drag * mass / n * wet
		if wave_push > 0.0:
			var dx := ocean.height_at(point + Vector3(0.5, 0, 0)) - ocean.height_at(point - Vector3(0.5, 0, 0))
			var dz := ocean.height_at(point + Vector3(0, 0, 0.5)) - ocean.height_at(point - Vector3(0, 0, 0.5))
			force += -Vector3(dx, 0.0, dz) * wave_push * mass * _gravity / n * wet
		apply_force(force, offset)
	if keel_drag > 0.0 and wet_points > 0:
		var side := global_basis.x
		side.y = 0.0
		if side.length_squared() > 0.0001:
			side = side.normalized()
			var slide := linear_velocity.dot(side)
			apply_central_force(-side * slide * keel_drag * mass * wet_points / n)
