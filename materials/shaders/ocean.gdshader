shader_type spatial;
// Moving ocean surface. The wave sum here must match Ocean.height_at() in
// scripts/environment/ocean.gd, which feeds the same uniforms every frame so
// floating things ride exactly on the visible waves.

uniform float amplitude = 0.05;
uniform float wave_time = 0.0;
uniform float speed_scale = 1.0;
// Each wave: (direction x, direction z, wavelength, weight).
uniform vec4 waves[3];
uniform vec4 deep_color : source_color = vec4(0.02, 0.14, 0.25, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.05, 0.42, 0.55, 1.0);
uniform vec4 foam_color : source_color = vec4(0.9, 0.95, 1.0, 1.0);
// Crest height (fraction of amplitude) where foam starts.
uniform float foam_start = 0.65;

varying float crest;

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float h = 0.0;
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		vec2 dir = normalize(waves[i].xy);
		float k = 6.2831853 / max(waves[i].z, 0.01);
		float omega = sqrt(9.8 * k) * speed_scale;
		float phase = k * dot(dir, p) - omega * wave_time + float(i) * 1.7;
		float a = amplitude * waves[i].w;
		h += a * sin(phase);
		slope += a * k * cos(phase) * dir;
	}
	VERTEX.y += h;
	NORMAL = normalize(vec3(-slope.x, 1.0, -slope.y));
	crest = amplitude > 0.001 ? h / amplitude : 0.0;
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 water = mix(deep_color.rgb, shallow_color.rgb, clamp(crest * 0.5 + 0.4, 0.0, 1.0));
	float foam = smoothstep(foam_start, foam_start + 0.25, crest);
	ALBEDO = mix(water, foam_color.rgb, foam * 0.7);
	ROUGHNESS = mix(0.06, 0.6, foam);
	SPECULAR = 0.6;
	RIM = fresnel * 0.4;
}
