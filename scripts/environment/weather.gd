class_name Weather
extends Node3D
## Sky, sun, fog, rain and lightning that go from a sunny day to a dark storm
## (prefabs/environment/storm_weather.tscn), and drive the ocean's `storm`
## so the sea builds up with it.
## Cycles: calm and sunny for `sunny_time` seconds, then stormy for
## `storm_time` seconds, again and again. Each change takes `turn_time`
## seconds (at the end of the calm / the end of the storm).

@export var ocean: Ocean
## Strengthens with the storm; also slants the rain.
@export var wind: Wind
@export var sunny_time: float = 60.0
@export var storm_time: float = 60.0
@export var turn_time: float = 10.0
## Rain falls from this far above the camera.
@export var rain_height: float = 15.0
## How much of the rain shows at full storm (0..1).
@export_range(0.0, 1.0) var rain_amount: float = 0.55
## How far the wind slants the rain (per m/s of wind).
@export var rain_slant: float = 0.025

@export_group("Sunny")
@export var sunny_sky_top: Color = Color(0.22, 0.45, 0.85)
@export var sunny_sky_horizon: Color = Color(0.68, 0.8, 0.92)
@export var sunny_sun_color: Color = Color(1.0, 0.96, 0.88)
@export var sunny_sun_energy: float = 1.3
@export var sunny_fog_density: float = 0.0004

@export_group("Storm")
@export var storm_sky_top: Color = Color(0.07, 0.08, 0.1)
@export var storm_sky_horizon: Color = Color(0.2, 0.22, 0.25)
@export var storm_sun_color: Color = Color(0.6, 0.66, 0.75)
@export var storm_sun_energy: float = 0.2
@export var storm_fog_density: float = 0.012
@export var storm_fog_color: Color = Color(0.17, 0.19, 0.22)

@export_group("Lightning")
## Lightning only strikes once the storm is past this much.
@export_range(0.0, 1.0) var lightning_from: float = 0.7
@export var lightning_interval_min: float = 3.0
@export var lightning_interval_max: float = 9.0
@export var flash_energy: float = 3.0
@export var flash_sky_boost: float = 4.0

@onready var environment: Environment = $WorldEnvironment.environment
@onready var sun: DirectionalLight3D = $Sun
@onready var flash_light: DirectionalLight3D = $Flash
@onready var rain: GPUParticles3D = $Rain

var time: float = 0.0
## 0 = sunny, 1 = full storm.
var storm: float = 0.0

var _sky: ProceduralSkyMaterial
var _rain_material: ParticleProcessMaterial
var _flash: float = 0.0
var _flash_t: float = -1.0
var _next_strike: float = 0.0


func _ready() -> void:
	_sky = environment.sky.sky_material as ProceduralSkyMaterial
	_rain_material = rain.process_material as ParticleProcessMaterial
	_next_strike = randf_range(lightning_interval_min, lightning_interval_max)
	_apply()


func _physics_process(delta: float) -> void:
	time += delta
	var turn := clampf(turn_time, 0.001, minf(sunny_time, storm_time))
	var phase := fmod(time, sunny_time + storm_time)
	if phase < sunny_time:
		storm = smoothstep(sunny_time - turn, sunny_time, phase)
	else:
		storm = 1.0 - smoothstep(sunny_time + storm_time - turn, sunny_time + storm_time, phase)
	if ocean:
		ocean.storm = storm
	if wind:
		wind.storm = storm


func _process(delta: float) -> void:
	_update_lightning(delta)
	var cam := get_viewport().get_camera_3d()
	if cam:
		rain.global_position = cam.global_position + Vector3.UP * rain_height
	_apply()


## In the calm part of the cycle (the storm may already be building).
func is_sunny() -> bool:
	return _phase() < sunny_time


## Seconds until the weather turns: to storm while sunny, to calm while stormy.
func next_change_in() -> float:
	var p := _phase()
	return sunny_time - p if p < sunny_time else sunny_time + storm_time - p


func _phase() -> float:
	return fmod(time, sunny_time + storm_time)


func _apply() -> void:
	var s := storm
	var boost := 1.0 + _flash * flash_sky_boost
	if _sky:
		_sky.sky_top_color = sunny_sky_top.lerp(storm_sky_top, s)
		_sky.sky_horizon_color = sunny_sky_horizon.lerp(storm_sky_horizon, s)
		_sky.ground_horizon_color = _sky.sky_horizon_color
		_sky.ground_bottom_color = _sky.sky_top_color.darkened(0.3)
		_sky.sky_energy_multiplier = boost
		_sky.sun_angle_max = lerpf(30.0, 1.0, s)
	sun.light_color = sunny_sun_color.lerp(storm_sun_color, s)
	sun.light_energy = lerpf(sunny_sun_energy, storm_sun_energy, s)
	environment.ambient_light_energy = lerpf(1.0, 0.45, s) * boost
	environment.fog_density = lerpf(sunny_fog_density, storm_fog_density, s * s)
	environment.fog_light_color = sunny_sky_horizon.lerp(storm_fog_color, s)
	flash_light.light_energy = _flash * flash_energy
	rain.emitting = s > 0.05
	rain.amount_ratio = clampf((s - 0.05) / 0.6, 0.0, 1.0) * rain_amount
	if wind and _rain_material:
		var w := wind.velocity()
		_rain_material.direction = Vector3(w.x * rain_slant, -1.0, w.z * rain_slant).normalized()


## A strike is two quick flashes and a fade.
func _update_lightning(delta: float) -> void:
	if storm >= lightning_from:
		_next_strike -= delta
		if _next_strike <= 0.0:
			_next_strike = randf_range(lightning_interval_min, lightning_interval_max)
			_flash_t = 0.0
			flash_light.rotation = Vector3(deg_to_rad(randf_range(-80.0, -40.0)), randf() * TAU, 0.0)
	if _flash_t < 0.0:
		_flash = 0.0
		return
	_flash_t += delta
	if _flash_t < 0.08:
		_flash = 1.0
	elif _flash_t < 0.16:
		_flash = 0.2
	elif _flash_t < 0.24:
		_flash = 0.85
	else:
		_flash = maxf(0.0, 0.85 - (_flash_t - 0.24) * 2.5)
		if _flash <= 0.0:
			_flash_t = -1.0
