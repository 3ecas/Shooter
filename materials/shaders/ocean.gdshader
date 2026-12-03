shader_type spatial;
// Moving ocean surface: big storm waves + small chop (two FFT height
// layers from OceanFFT, each blended between its two latest frames) + long
// swells. Must match Ocean._sample() in scripts/environment/ocean.gd, which
// feeds these uniforms every physics frame so floating things ride the
// visible waves.

uniform float wave_time = 0.0;
// 0 = calm and sunny, 1 = full storm (darker water, more foam).
uniform float storm = 0.0;
uniform vec2 ocean_center = vec2(0.0);
// 1 / FFT resolution (both layers).
uniform float fft_texel = 0.015625;
// Set on the coarser outer meshes: they draw only outside this distance
// (where the next finer mesh ends), 0 = draw everywhere.
instance uniform float hole_size = 0.0;

uniform sampler2D big_prev : filter_linear, repeat_enable;
uniform sampler2D big_cur : filter_linear, repeat_enable;
uniform float big_blend = 0.0;
uniform float big_patch_size = 256.0;
// Multiplier on the storm-sized heights in the texture.
uniform float big_amp = 1.0;
// Storm significant wave height (for foam on the crests).
uniform float big_height = 9.0;
uniform vec2 big_fade = vec2(700.0, 950.0);

uniform sampler2D chop_prev : filter_linear, repeat_enable;
uniform sampler2D chop_cur : filter_linear, repeat_enable;
uniform float chop_blend = 0.0;
uniform float chop_patch_size = 40.0;
uniform float chop_amp = 1.0;
uniform float chop_height = 1.6;
uniform vec2 chop_fade = vec2(150.0, 200.0);

// Swells: (direction x, direction z, wavelength, height at full storm).
uniform vec4 swells[4];
uniform float swell_amp = 1.0;

uniform vec4 deep_color : source_color = vec4(0.02, 0.14, 0.25, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.05, 0.42, 0.55, 1.0);
uniform vec4 storm_deep_color : source_color = vec4(0.015, 0.035, 0.045, 1.0);
uniform vec4 storm_shallow_color : source_color = vec4(0.06, 0.13, 0.14, 1.0);
uniform vec4 foam_color : source_color = vec4(0.9, 0.95, 1.0, 1.0);

varying float big_crest;
varying float chop_crest;
varying vec2 world_xz;

float layer(sampler2D prev, sampler2D cur, float blend, float patch_size, vec2 p) {
	// Texel centres sit on the grid points, like Cascade._bilinear().
	vec2 uv = p / patch_size + vec2(0.5 * fft_texel);
	return mix(textureLod(prev, uv, 0.0).r, textureLod(cur, uv, 0.0).r, blend);
}

float fade(vec2 p, vec2 range) {
	float d = max(abs(p.x - ocean_center.x), abs(p.y - ocean_center.y));
	return 1.0 - smoothstep(range.x, range.y, d);
}

float big_height_at(vec2 p) {
	return layer(big_prev, big_cur, big_blend, big_patch_size, p) * big_amp * fade(p, big_fade);
}

float chop_height_at(vec2 p) {
	return layer(chop_prev, chop_cur, chop_blend, chop_patch_size, p) * chop_amp * fade(p, chop_fade);
}

float height(vec2 p) {
	float h = big_height_at(p) + chop_height_at(p);
	for (int i = 0; i < 4; i++) {
		if (swells[i].w <= 0.0) continue;
		vec2 dir = normalize(swells[i].xy);
		float k = 6.2831853 / max(swells[i].z, 0.01);
		float omega = sqrt(9.8 * k);
		h += swells[i].w * swell_amp * sin(k * dot(dir, p) - omega * wave_time + float(i) * 1.7);
	}
	return h;
}

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	world_xz = p;
	float h = height(p);
	float e = chop_patch_size * fft_texel;
	float dx = height(p + vec2(e, 0.0)) - height(p - vec2(e, 0.0));
	float dz = height(p + vec2(0.0, e)) - height(p - vec2(0.0, e));
	VERTEX.y += h;
	NORMAL = normalize(vec3(-dx, 2.0 * e, -dz));
	// How high up the storm-sized big waves / the current chop this point is
	// (about 1 at a typical tall crest).
	big_crest = big_height_at(p) / max(big_height * 0.5, 0.001);
	chop_crest = chop_height_at(p) / max(chop_height * 0.5 * chop_amp, 0.001);
}

void fragment() {
	if (hole_size > 0.0 && max(abs(world_xz.x - ocean_center.x), abs(world_xz.y - ocean_center.y)) < hole_size) {
		discard;
	}
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 deep = mix(deep_color.rgb, storm_deep_color.rgb, storm);
	vec3 shallow = mix(shallow_color.rgb, storm_shallow_color.rgb, storm);
	float lift = clamp(chop_crest * 0.2 + big_crest * 0.25 + 0.4, 0.0, 1.0);
	vec3 water = mix(deep, shallow, lift);
	// Whitecaps: chop crests, and (in the storm) the tops of the big waves.
	float foam = smoothstep(1.0, 1.6, chop_crest) * mix(0.3, 1.0, storm);
	foam = max(foam, smoothstep(0.9, 1.5, big_crest) * storm);
	ALBEDO = mix(water, foam_color.rgb * mix(1.0, 0.7, storm), foam * 0.75);
	ROUGHNESS = mix(mix(0.05, 0.12, storm), 0.6, foam);
	SPECULAR = 0.6;
	RIM = fresnel * 0.4;
}
