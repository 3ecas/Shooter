class_name SailControl
extends BoatStation
## A sail control on the boat (prefabs/environment/sail_winch.tscn and
## sail_sheet.tscn). Take it with E and keep the shoulder view:
##   HOIST (the winch at the mast)  - W raises the sails, S lowers them;
##   TRIM  (the sheet handle)       - A/D swing the boom and sails to port /
##                                    starboard.
## The Handle node turns while you work it (the winch crank spins, the
## sheet lever leans the way the sail is swung).

enum Mode { HOIST, TRIM }

@export var sail: Sail
@export var mode: Mode = Mode.HOIST
## Hoist per second (0..1) or degrees per second of swing.
@export var hoist_rate: float = 0.35
@export var trim_rate: float = 40.0
## Handle spin (radians per second) while working it, around its local axis.
@export var handle_speed: float = 8.0
@export var handle_axis: Vector3 = Vector3.RIGHT
## TRIM: lever lean per degree of sail swing.
@export var lever_lean: float = 0.6

@onready var handle: Node3D = $Handle


func _operate(delta: float) -> void:
	if sail == null:
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var amount := 0.0
	if mode == Mode.HOIST:
		amount = -input.y
		sail.hoist = clampf(sail.hoist + amount * hoist_rate * delta, 0.0, 1.0)
	else:
		amount = input.x
		sail.angle = clampf(sail.angle + amount * trim_rate * delta, -sail.max_angle, sail.max_angle)
	if mode == Mode.TRIM:
		# The lever leans the way the sail is swung out.
		handle.rotation.z = -deg_to_rad(sail.angle) * lever_lean
	elif amount != 0.0:
		handle.rotate_object_local(handle_axis.normalized(), amount * handle_speed * delta)
