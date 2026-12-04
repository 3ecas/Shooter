class_name Wind
extends Node3D
## The wind over the sea (prefabs/environment/wind.tscn, inside the storm
## weather prefab). Blows towards a base direction that wanders slowly to
## either side, with gusts, and gets stronger with `storm` (set by Weather).
## Every so often the wind shifts: the base direction swings round to a new
## one over `shift_time` seconds. Sails read velocity(); the flag on the
## boat's stern shows where it blows.
## Joins the "wind" group so sails can find it.

## 0 = calm, 1 = full storm. Set every frame by Weather.
@export_range(0.0, 1.0) var storm: float = 0.0
@export var calm_speed: float = 6.0
@export var storm_speed: float = 15.0
## Starting direction the wind blows towards, in degrees clockwise from -Z
## when seen from above (0 = towards -Z, 90 = towards +X).
@export var direction_deg: float = 30.0
## How far the direction wanders either side, and how slowly (seconds per
## swing).
@export var drift_deg: float = 15.0
@export var drift_period: float = 70.0
## Gusts: +- this fraction of the speed, about every gust_period seconds.
@export_range(0.0, 1.0) var gust: float = 0.2
@export var gust_period: float = 6.0

@export_group("Shifts")
## Seconds between shifts (random in this range).
@export var shift_interval_min: float = 25.0
@export var shift_interval_max: float = 55.0
## How far a shift turns the wind (random in this range, either way).
@export var shift_min_deg: float = 40.0
@export var shift_max_deg: float = 130.0
## Seconds a shift takes to swing round.
@export var shift_time: float = 8.0

var time: float = 0.0

var _rng := RandomNumberGenerator.new()
## Base direction (degrees) before and after the current shift.
var _from_deg: float = 0.0
var _to_deg: float = 0.0
var _shift_t: float = INF
var _next_shift: float = 0.0


func _ready() -> void:
	add_to_group(&"wind")
	_rng.randomize()
	_from_deg = direction_deg
	_to_deg = direction_deg
	_next_shift = _rng.randf_range(shift_interval_min, shift_interval_max)


func _physics_process(delta: float) -> void:
	time += delta
	_shift_t += delta
	_next_shift -= delta
	if _next_shift <= 0.0:
		shift_by(_rng.randf_range(shift_min_deg, shift_max_deg) * (1.0 if _rng.randf() < 0.5 else -1.0))


## Start swinging the wind round by `degrees` (+ = clockwise from above).
func shift_by(degrees: float) -> void:
	_from_deg = base_deg()
	_to_deg = _from_deg + degrees
	_shift_t = 0.0
	_next_shift = _rng.randf_range(shift_interval_min, shift_interval_max)


func is_shifting() -> bool:
	return _shift_t < shift_time


## Base direction in degrees (no wander), part way through any shift.
func base_deg() -> float:
	var k := smoothstep(0.0, 1.0, clampf(_shift_t / maxf(shift_time, 0.001), 0.0, 1.0))
	return lerpf(_from_deg, _to_deg, k)


## Wind velocity (horizontal, m/s) right now.
func velocity() -> Vector3:
	return direction() * speed()


## Unit direction the wind blows towards.
func direction() -> Vector3:
	var wander := sin(time * TAU / maxf(drift_period, 0.01)) * drift_deg \
		+ sin(time * TAU / maxf(drift_period * 0.37, 0.01)) * drift_deg * 0.3
	var angle := deg_to_rad(base_deg() + wander)
	return Vector3(sin(angle), 0.0, -cos(angle))


func speed() -> float:
	var base := lerpf(calm_speed, storm_speed, smoothstep(0.0, 1.0, storm))
	var g := sin(time * TAU / maxf(gust_period, 0.01)) * 0.6 \
		+ sin(time * TAU / maxf(gust_period * 0.43, 0.01)) * 0.4
	return base * (1.0 + gust * g)
