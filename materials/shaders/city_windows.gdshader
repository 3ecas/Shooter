shader_type spatial;
// Office-tower facade: a grid of windows in world space (so every building
// size gets the same window size), some lit, separated by wall bands.
// Roofs (faces pointing up or down) are plain wall.

uniform vec4 wall_color : source_color = vec4(0.42, 0.44, 0.48, 1.0);
uniform vec4 glass_color : source_color = vec4(0.12, 0.18, 0.26, 1.0);
uniform vec4 lit_color : source_color = vec4(1.0, 0.86, 0.55, 1.0);
// Window spacing (across, up) in metres.
uniform vec2 cell = vec2(3.0, 3.6);
// Fraction of a cell that is glass (across, up).
uniform vec2 glass_size = vec2(0.62, 0.55);
// Share of windows that are lit.
uniform float lit_share = 0.22;
uniform float lit_energy = 1.4;

varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	if (n.y > 0.5) {
		ALBEDO = wall_color.rgb * 0.8;
		ROUGHNESS = 0.9;
	} else {
		// Position across the face (x or z, whichever runs along it) and up.
		float across = n.x > n.z ? world_pos.z : world_pos.x;
		vec2 uv = vec2(across, world_pos.y) / cell;
		vec2 id = floor(uv);
		vec2 f = fract(uv);
		vec2 edge = (1.0 - glass_size) * 0.5;
		float glass = step(edge.x, f.x) * step(f.x, 1.0 - edge.x)
			* step(edge.y, f.y) * step(f.y, 1.0 - edge.y);
		// No windows on the ground floor band.
		glass *= step(4.0, world_pos.y);
		float lit = step(1.0 - lit_share, hash(id + floor(world_pos.xz * 0.05)));
		ALBEDO = mix(wall_color.rgb, glass_color.rgb, glass);
		ROUGHNESS = mix(0.85, 0.12, glass);
		METALLIC = glass * 0.3;
		EMISSION = lit_color.rgb * lit * glass * lit_energy;
	}
}
