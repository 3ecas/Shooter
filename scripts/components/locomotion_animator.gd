class_name LocomotionAnimator
extends AnimationPlayer
## Plays the shared locomotion animations (prefabs/characters/
## locomotion_library.tres: idle / run / jump / fall / land) from the parent
## CharacterBody3D's movement. Used by the player and the rival. Runs after
## the parent in the physics step, so it sees this frame's velocity.

## Horizontal speed at which "run" plays at normal speed.
@export var run_reference_speed: float = 7.0
## Below this horizontal speed the character counts as standing still.
@export var run_threshold: float = 0.6
## Cross-fade time between animations.
@export var blend_time: float = 0.15

@onready var body: CharacterBody3D = get_parent() as CharacterBody3D

var _state: StringName = &"idle"
var _was_on_floor: bool = true
var _land_left: float = 0.0


func _physics_process(delta: float) -> void:
	if body == null or not body.is_visible_in_tree():
		return
	var on_floor := body.is_on_floor()
	var just_landed := on_floor and not _was_on_floor
	_was_on_floor = on_floor
	_land_left = maxf(_land_left - delta, 0.0)
	var h_speed := Vector2(body.velocity.x, body.velocity.z).length()
	var next: StringName = &"idle"
	var speed := 1.0

	if not on_floor:
		next = &"jump" if body.velocity.y > 0.0 else &"fall"
	elif just_landed:
		next = &"land"
		_land_left = get_animation(&"land").length
	elif _land_left > 0.0:
		next = &"land"
	elif h_speed > run_threshold:
		next = &"run"
		speed = clampf(h_speed / run_reference_speed, 0.5, 1.6)

	speed_scale = speed
	if next == _state and not just_landed:
		return
	_state = next
	play(next, 0.05 if next == &"land" else blend_time)
