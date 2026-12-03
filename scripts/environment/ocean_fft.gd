class_name OceanFFT
extends RefCounted
## FFT ocean heightfield (Tessendorf). A random wind-driven wave spectrum
## (Phillips) is set up once; compute(t) moves every wave in it forward to
## time t and turns it back into a grid of heights with an inverse 2D FFT.
## The grid covers `patch_size` metres and tiles seamlessly. Safe to run
## compute() on a worker thread: it only writes the array it is given.

var size: int
var patch_size: float

# Spectrum at t = 0 (h0(k)) and conj(h0(-k)), real/imaginary parts, plus
# each wave's angular speed.
var _h0_re: PackedFloat32Array
var _h0_im: PackedFloat32Array
var _h0c_re: PackedFloat32Array
var _h0c_im: PackedFloat32Array
var _omega: PackedFloat32Array
# FFT tables.
var _rev: PackedInt32Array
var _tw_re: PackedFloat32Array
var _tw_im: PackedFloat32Array


## n must be a power of two. wind: direction (x, z) with length = wind speed
## in m/s. directionality: 1 = waves run with the wind, 0 = every direction
## (a confused, chaotic sea). Heights are scaled so the sea's significant
## wave height (average of the highest third of waves, about 4 x RMS) is
## `wave_height` metres.
func _init(n: int, patch: float, wind: Vector2, wave_height: float, seed_value: int,
		directionality: float = 1.0) -> void:
	size = n
	patch_size = patch
	_build_tables()
	_build_spectrum(wind, seed_value, directionality)
	var probe := PackedFloat32Array()
	probe.resize(n * n)
	var re := PackedFloat32Array()
	var im := PackedFloat32Array()
	compute(0.0, probe, re, im)
	var sum := 0.0
	for h in probe:
		sum += h * h
	var rms := sqrt(sum / probe.size())
	var scale := wave_height / (4.0 * rms) if rms > 0.0 else 0.0
	for i in _h0_re.size():
		_h0_re[i] *= scale
		_h0_im[i] *= scale
		_h0c_re[i] *= scale
		_h0c_im[i] *= scale


## Writes the heights at time t into `out` (size x size, row = z, column = x).
## re/im are scratch arrays (resized here), one pair per thread.
func compute(t: float, out: PackedFloat32Array, re: PackedFloat32Array, im: PackedFloat32Array) -> void:
	var count := size * size
	re.resize(count)
	im.resize(count)
	for i in count:
		var w := _omega[i] * t
		var c := cos(w)
		var s := sin(w)
		# h0(k) e^{iwt} + conj(h0(-k)) e^{-iwt}
		re[i] = _h0_re[i] * c - _h0_im[i] * s + _h0c_re[i] * c + _h0c_im[i] * s
		im[i] = _h0_re[i] * s + _h0_im[i] * c - _h0c_re[i] * s + _h0c_im[i] * c
	for row in size:
		_fft_line(re, im, row * size, 1)
	for col in size:
		_fft_line(re, im, col, size)
	out.resize(count)
	for z in size:
		for x in size:
			var i := z * size + x
			# (-1)^(x+z) undoes the centred frequency indexing.
			out[i] = re[i] if (x + z) % 2 == 0 else -re[i]


func _build_spectrum(wind: Vector2, seed_value: int, directionality: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var count := size * size
	_h0_re.resize(count)
	_h0_im.resize(count)
	_omega.resize(count)
	var wind_speed := maxf(wind.length(), 0.1)
	var wind_dir := wind / wind_speed
	var largest := wind_speed * wind_speed / 9.8 # biggest wave the wind makes
	var smallest := patch_size / size * 0.5      # damp waves below the grid size
	for z in size:
		for x in size:
			var i := z * size + x
			var k := Vector2(x - size / 2, z - size / 2) * TAU / patch_size
			var k_len := k.length()
			var p := 0.0
			if k_len > 0.0001:
				var along := (k / k_len).dot(wind_dir)
				var with_wind := along * along * (1.0 if along >= 0.0 else 0.3)
				p = exp(-1.0 / pow(k_len * largest, 2.0)) / pow(k_len, 4.0)
				p *= lerpf(1.0, with_wind, directionality)
				p *= exp(-k_len * k_len * smallest * smallest)
			var amp := sqrt(p * 0.5)
			_h0_re[i] = _gauss(rng) * amp
			_h0_im[i] = _gauss(rng) * amp
			_omega[i] = sqrt(9.8 * k_len)
	_h0c_re.resize(count)
	_h0c_im.resize(count)
	for z in size:
		for x in size:
			var mirror := ((size - z) % size) * size + (size - x) % size
			_h0c_re[z * size + x] = _h0_re[mirror]
			_h0c_im[z * size + x] = -_h0_im[mirror]


func _gauss(rng: RandomNumberGenerator) -> float:
	return rng.randfn(0.0, 1.0)


func _build_tables() -> void:
	var bits := 0
	while (1 << bits) < size:
		bits += 1
	_rev.resize(size)
	for i in size:
		var r := 0
		for b in bits:
			if i & (1 << b):
				r |= 1 << (bits - 1 - b)
		_rev[i] = r
	_tw_re.resize(size / 2)
	_tw_im.resize(size / 2)
	for i in size / 2:
		_tw_re[i] = cos(TAU * i / size)
		_tw_im[i] = sin(TAU * i / size)


## In-place radix-2 inverse FFT (positive exponent, no 1/N) of one row or
## column of the grid: elements off, off + stride, ...
func _fft_line(re: PackedFloat32Array, im: PackedFloat32Array, off: int, stride: int) -> void:
	for i in size:
		var j := _rev[i]
		if j > i:
			var a := off + i * stride
			var b := off + j * stride
			var t := re[a]
			re[a] = re[b]
			re[b] = t
			t = im[a]
			im[a] = im[b]
			im[b] = t
	var span := 2
	while span <= size:
		var half := span / 2
		var step := size / span
		var start := 0
		while start < size:
			for k in half:
				var wr := _tw_re[k * step]
				var wi := _tw_im[k * step]
				var a := off + (start + k) * stride
				var b := off + (start + k + half) * stride
				var xr := re[b] * wr - im[b] * wi
				var xi := re[b] * wi + im[b] * wr
				re[b] = re[a] - xr
				im[b] = im[a] - xi
				re[a] += xr
				im[a] += xi
			start += span
		span *= 2
