class_name Ocean
extends MeshInstance3D
## Ocean surface (mesh + materials/ocean.tres in prefabs/environment/ocean.tscn).
##
## The water is the sum of:
##  - storm waves: a big FFT sea (OceanFFT) of long, tall waves running in
##    many directions at once (a confused, chaotic sea), tiling every
##    `big_patch_size` metres;
##  - chop: a small FFT sea on top of it, tiling every `chop_patch_size`;
##  - a few long swells (sine waves) that roll under both and hide the tiling.
## Each FFT layer is recomputed on a worker thread and uploaded to the shader
## as a height texture. `storm` (0..1, normally driven by Weather) sets how
## big everything is, from a gentle sunny sea to the full storm.
## height_at() gives the water height anywhere with the same maths as the
## shader, so floating bodies (Buoyancy) ride the waves you see. Joins the
## "ocean" group so floaters can find it.

const MAX_SWELLS := 4

## 0 = calm sunny sea, 1 = full storm. Set every frame by Weather.
@export_range(0.0, 1.0) var storm: float = 0.0

@export_group("Storm waves")
## Significant wave height (average of the highest third of the waves) of the
## big waves in metres, calm and in the full storm.
@export var big_calm_height: float = 0.5
@export var big_storm_height: float = 9.0
## Wind (x, z) that shaped the big waves; its length is the wind speed in m/s.
@export var big_wind: Vector2 = Vector2(14.0, 9.0)
## 1 = all waves run with the wind, 0 = every direction (chaotic, crossing
## waves that pile up into peaks).
@export_range(0.0, 1.0) var big_directionality: float = 0.25
@export var big_patch_size: float = 256.0
## The big waves fade out between these distances (metres, along x or z)
## from the ocean's centre, before the coarse far ocean starts.
@export var big_fade_start: float = 700.0
@export var big_fade_end: float = 950.0

@export_group("Chop")
@export var chop_calm_height: float = 0.25
@export var chop_storm_height: float = 1.6
@export var chop_wind: Vector2 = Vector2(9.0, 5.0)
@export_range(0.0, 1.0) var chop_directionality: float = 0.6
@export var chop_patch_size: float = 40.0
@export var chop_fade_start: float = 150.0
@export var chop_fade_end: float = 200.0

@export_group("FFT")
## Grid resolution of both layers (power of two). 64 costs about 5 ms per
## update per layer on a worker thread; 128 about 25 ms.
@export_enum("32:32", "64:64", "128:128") var fft_resolution: int = 64
## Change for a different random sea.
@export var fft_seed: int = 1

@export_group("Swells")
## Long waves under the FFT sea at full storm:
## (direction x, direction z, wavelength m, height m).
@export var swells: Array[Vector4] = [
	Vector4(1.0, 0.25, 140.0, 1.6),
	Vector4(-0.5, 1.0, 90.0, 1.0),
	Vector4(0.7, -0.6, 61.0, 0.6),
]
## Swell size while calm, as a fraction of the storm swells.
@export_range(0.0, 1.0) var swell_calm_scale: float = 0.15

var wave_time: float = 0.0

var _material: ShaderMaterial
var _mask_on: bool = false
var _mask_inv := Transform3D.IDENTITY
var _mask_shape := Vector4.ZERO
var _mask_y := Vector2.ZERO
var _big: Cascade
var _chop: Cascade


func _ready() -> void:
	add_to_group(&"ocean")
	_material = get_active_material(0) as ShaderMaterial
	_big = Cascade.new(OceanFFT.new(fft_resolution, big_patch_size, big_wind,
		big_storm_height, fft_seed, big_directionality))
	_chop = Cascade.new(OceanFFT.new(fft_resolution, chop_patch_size, chop_wind,
		chop_storm_height, fft_seed + 7, chop_directionality))
	_push_uniforms()


func _exit_tree() -> void:
	if _big:
		_big.wait()
	if _chop:
		_chop.wait()


func _physics_process(delta: float) -> void:
	wave_time += delta
	_big.collect(wave_time)
	_chop.collect(wave_time)
	_push_uniforms()


## Water surface height (world Y) at a world position.
## Stop drawing water inside a hull (see WaterMask). `world_to_hull` takes
## world space to the hull's space; `shape` = (half width, aft end z, z where
## the bow starts narrowing, bow tip z); `y_range` = (bottom, top).
func set_water_mask(world_to_hull: Transform3D, shape: Vector4, y_range: Vector2) -> void:
	_mask_on = true
	_mask_inv = world_to_hull
	_mask_shape = shape
	_mask_y = y_range
	if _material == null:
		return
	_material.set_shader_parameter(&"mask_on", true)
	_material.set_shader_parameter(&"mask_inv", Projection(world_to_hull))
	_material.set_shader_parameter(&"mask_shape", shape)
	_material.set_shader_parameter(&"mask_y", y_range)


func clear_water_mask() -> void:
	_mask_on = false
	if _material:
		_material.set_shader_parameter(&"mask_on", false)


## True inside the masked hull (no water there, e.g. the boat's cabin).
## Same test as the shader.
func is_dry(world_pos: Vector3) -> bool:
	if not _mask_on:
		return false
	var l := _mask_inv * world_pos
	var taper := clampf((l.z - _mask_shape.w) / maxf(_mask_shape.z - _mask_shape.w, 0.001), 0.0, 1.0)
	return l.y > _mask_y.x and l.y < _mask_y.y and l.z < _mask_shape.y and l.z > _mask_shape.w \
		and absf(l.x) < _mask_shape.x * taper


func height_at(world_pos: Vector3) -> float:
	return global_position.y + _sample(world_pos).x


## How fast the water surface moves up (+) or down (-) at a world position.
func vertical_speed_at(world_pos: Vector3) -> float:
	return _sample(world_pos).y


## Surface normal at a world position.
func normal_at(world_pos: Vector3) -> Vector3:
	var e := chop_patch_size / fft_resolution
	var dx := height_at(world_pos + Vector3(e, 0, 0)) - height_at(world_pos - Vector3(e, 0, 0))
	var dz := height_at(world_pos + Vector3(0, 0, e)) - height_at(world_pos - Vector3(0, 0, e))
	return Vector3(-dx, 2.0 * e, -dz).normalized()


## Height scale of the big waves and the chop right now (multipliers on the
## storm-sized FFT layers), and of the swells.
func big_amplitude() -> float:
	return lerpf(big_calm_height, big_storm_height, _storm_curve()) / maxf(big_storm_height, 0.001)


func chop_amplitude() -> float:
	return lerpf(chop_calm_height, chop_storm_height, _storm_curve()) / maxf(chop_storm_height, 0.001)


func swell_amplitude() -> float:
	return lerpf(swell_calm_scale, 1.0, _storm_curve())


## (height, vertical speed) of the surface at world_pos.
func _sample(world_pos: Vector3) -> Vector2:
	var p := Vector2(world_pos.x, world_pos.z)
	var out := _big.sample(p, wave_time) * big_amplitude() * _fade(p, big_fade_start, big_fade_end)
	out += _chop.sample(p, wave_time) * chop_amplitude() * _fade(p, chop_fade_start, chop_fade_end)
	var amp := swell_amplitude()
	for i in mini(swells.size(), MAX_SWELLS):
		var s := swells[i]
		var dir := Vector2(s.x, s.y).normalized()
		var k := TAU / maxf(s.z, 0.01)
		var omega := sqrt(9.8 * k)
		var phase := k * dir.dot(p) - omega * wave_time + float(i) * 1.7
		out.x += s.w * amp * sin(phase)
		out.y += -s.w * amp * omega * cos(phase)
	return out


## Storm eased in, so the sea stays fairly calm early in the change and then
## builds up fast.
func _storm_curve() -> float:
	return smoothstep(0.0, 1.0, storm)


## 1 near the centre of the sea, 0 beyond `end` (metres along x or z).
func _fade(p: Vector2, start: float, end: float) -> float:
	var d := maxf(absf(p.x - global_position.x), absf(p.y - global_position.z))
	return 1.0 - smoothstep(start, end, d)


func _push_uniforms() -> void:
	if _material == null:
		return
	_material.set_shader_parameter(&"wave_time", wave_time)
	_material.set_shader_parameter(&"storm", _storm_curve())
	_material.set_shader_parameter(&"ocean_center", Vector2(global_position.x, global_position.z))
	_material.set_shader_parameter(&"fft_texel", 1.0 / fft_resolution)

	_material.set_shader_parameter(&"big_prev", _big.tex_prev)
	_material.set_shader_parameter(&"big_cur", _big.tex_cur)
	_material.set_shader_parameter(&"big_blend", _big.blend(wave_time))
	_material.set_shader_parameter(&"big_patch_size", big_patch_size)
	_material.set_shader_parameter(&"big_amp", big_amplitude())
	_material.set_shader_parameter(&"big_height", big_storm_height)
	_material.set_shader_parameter(&"big_fade", Vector2(big_fade_start, big_fade_end))

	_material.set_shader_parameter(&"chop_prev", _chop.tex_prev)
	_material.set_shader_parameter(&"chop_cur", _chop.tex_cur)
	_material.set_shader_parameter(&"chop_blend", _chop.blend(wave_time))
	_material.set_shader_parameter(&"chop_patch_size", chop_patch_size)
	_material.set_shader_parameter(&"chop_amp", chop_amplitude())
	_material.set_shader_parameter(&"chop_height", chop_storm_height)
	_material.set_shader_parameter(&"chop_fade", Vector2(chop_fade_start, chop_fade_end))

	var packed := PackedVector4Array()
	for i in MAX_SWELLS:
		packed.append(swells[i] if i < swells.size() else Vector4(1, 0, 10, 0))
	_material.set_shader_parameter(&"swells", packed)
	_material.set_shader_parameter(&"swell_amp", swell_amplitude())


## One FFT layer: keeps the two latest height frames (for blending smoothly
## between updates) as arrays for the physics and textures for the shader,
## while a worker thread computes the next frame.
class Cascade:
	extends RefCounted

	const FRAME_AHEAD := 2.0 / 30.0

	var tex_prev: ImageTexture
	var tex_cur: ImageTexture

	var _fft: OceanFFT
	var _n: int
	var _patch: float
	var _h_prev := PackedFloat32Array()
	var _h_cur := PackedFloat32Array()
	var _h_work := PackedFloat32Array()
	var _re := PackedFloat32Array()
	var _im := PackedFloat32Array()
	var _t_prev: float = 0.0
	var _t_cur: float = 0.0
	var _t_work: float = 0.0
	var _task: int = -1

	func _init(fft: OceanFFT) -> void:
		_fft = fft
		_n = fft.size
		_patch = fft.patch_size
		_fft.compute(0.0, _h_prev, _re, _im)
		_t_cur = 1.0 / 30.0
		_fft.compute(_t_cur, _h_cur, _re, _im)
		tex_prev = ImageTexture.create_from_image(_image(_h_prev))
		tex_cur = ImageTexture.create_from_image(_image(_h_cur))
		_start(0.0)

	## Picks up a finished frame (if any) and starts the next one.
	func collect(now: float) -> void:
		if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		var old := _h_prev
		_h_prev = _h_cur
		_t_prev = _t_cur
		_h_cur = _h_work
		_t_cur = _t_work
		_h_work = old
		var tex := tex_prev
		tex_prev = tex_cur
		tex_cur = tex
		tex_cur.update(_image(_h_cur))
		_start(now)

	func wait() -> void:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1

	func blend(now: float) -> float:
		return clampf((now - _t_prev) / maxf(_t_cur - _t_prev, 0.0001), 0.0, 1.0)

	## (height, vertical speed) at world xz p, before any scaling.
	func sample(p: Vector2, now: float) -> Vector2:
		var span := maxf(_t_cur - _t_prev, 0.0001)
		var a := _bilinear(_h_prev, p)
		var b := _bilinear(_h_cur, p)
		return Vector2(lerpf(a, b, blend(now)), (b - a) / span)

	func _start(now: float) -> void:
		# Aim a little ahead so the new frame is ready before the sea needs it.
		_t_work = now + FRAME_AHEAD
		_task = WorkerThreadPool.add_task(_compute, false, "Ocean FFT")

	func _compute() -> void:
		_fft.compute(_t_work, _h_work, _re, _im)

	## Bilinear, wrapping like the shader's repeating texture (texel centres
	## on the grid points).
	func _bilinear(heights: PackedFloat32Array, p: Vector2) -> float:
		var u := p.x / _patch * _n
		var v := p.y / _patch * _n
		var x0 := floori(u)
		var z0 := floori(v)
		var fx := u - x0
		var fz := v - z0
		x0 = posmod(x0, _n)
		z0 = posmod(z0, _n)
		var x1 := (x0 + 1) % _n
		var z1 := (z0 + 1) % _n
		var top := lerpf(heights[z0 * _n + x0], heights[z0 * _n + x1], fx)
		var bottom := lerpf(heights[z1 * _n + x0], heights[z1 * _n + x1], fx)
		return lerpf(top, bottom, fz)

	func _image(heights: PackedFloat32Array) -> Image:
		return Image.create_from_data(_n, _n, false, Image.FORMAT_RF, heights.to_byte_array())
