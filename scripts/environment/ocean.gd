class_name Ocean
extends MeshInstance3D
## Ocean surface (mesh + materials/ocean.tres in prefabs/environment/ocean.tscn).
## Calm for `calm_time` seconds, then the waves build up over `ramp_time` to
## `rough_amplitude`. height_at() gives the water height anywhere, using the
## same wave sum as the shader, so floating bodies (Buoyancy) follow the
## waves you see. Joins the "ocean" group so floaters can find it.

@export_group("Sea state")
@export var calm_time: float = 3.0
## Seconds for the sea to go from calm to rough.
@export var ramp_time: float = 2.0
## Wave height scale (metres) while calm and once rough.
@export var calm_amplitude: float = 0.05
@export var rough_amplitude: float = 0.45
## 1 = real deep-water wave speed for each wavelength.
@export var speed_scale: float = 1.0

@export_group("Waves")
## Up to 3 waves: (direction x, direction z, wavelength m, weight).
@export var waves: Array[Vector4] = [
	Vector4(1.0, 0.3, 14.0, 0.6),
	Vector4(-0.4, 1.0, 8.0, 0.3),
	Vector4(0.7, -0.6, 4.5, 0.15),
]

var wave_time: float = 0.0
var amplitude: float = 0.0

var _material: ShaderMaterial


func _ready() -> void:
	add_to_group(&"ocean")
	_material = get_active_material(0) as ShaderMaterial
	amplitude = calm_amplitude
	_push_uniforms()


func _physics_process(delta: float) -> void:
	wave_time += delta
	var rough := clampf((wave_time - calm_time) / maxf(ramp_time, 0.001), 0.0, 1.0)
	amplitude = lerpf(calm_amplitude, rough_amplitude, smoothstep(0.0, 1.0, rough))
	_push_uniforms()


func is_rough() -> bool:
	return wave_time >= calm_time


## Water surface height (world Y) at a world position.
func height_at(world_pos: Vector3) -> float:
	var p := Vector2(world_pos.x, world_pos.z)
	var h := 0.0
	for i in mini(waves.size(), 3):
		var w := waves[i]
		var dir := Vector2(w.x, w.y).normalized()
		var k := TAU / maxf(w.z, 0.01)
		var omega := sqrt(9.8 * k) * speed_scale
		h += amplitude * w.w * sin(k * dir.dot(p) - omega * wave_time + float(i) * 1.7)
	return global_position.y + h


func _push_uniforms() -> void:
	if _material == null:
		return
	_material.set_shader_parameter(&"amplitude", amplitude)
	_material.set_shader_parameter(&"wave_time", wave_time)
	_material.set_shader_parameter(&"speed_scale", speed_scale)
	var packed := PackedVector4Array()
	for i in 3:
		packed.append(waves[i] if i < waves.size() else Vector4(1, 0, 10, 0))
	_material.set_shader_parameter(&"waves", packed)
