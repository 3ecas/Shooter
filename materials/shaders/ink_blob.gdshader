shader_type spatial;
// Glossy, wobbling liquid blob for ink projectiles. The colour is a
// per-instance uniform, so every projectile shares one material and sets
// its own ink colour (projectile.gd -> set_instance_shader_parameter).

instance uniform vec4 ink_color : source_color = vec4(0.1, 0.55, 1.0, 1.0);
uniform float wobble_amount : hint_range(0.0, 0.5) = 0.18;
uniform float wobble_speed = 22.0;
uniform float wobble_frequency = 9.0;
uniform float glow : hint_range(0.0, 2.0) = 0.35;
uniform float rim_strength : hint_range(0.0, 3.0) = 1.2;

void vertex() {
	// Phase differs per projectile so they don't all jiggle in sync.
	float phase = dot(NODE_POSITION_WORLD, vec3(1.7, 2.3, 3.1));
	float t = TIME * wobble_speed + phase;
	float w = sin(t + VERTEX.y * wobble_frequency) * cos(t * 1.37 + VERTEX.x * wobble_frequency)
			+ 0.5 * sin(t * 0.73 + VERTEX.z * wobble_frequency * 1.3);
	VERTEX += NORMAL * w * wobble_amount * length(VERTEX);
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = ink_color.rgb * 0.6;
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	EMISSION = ink_color.rgb * (glow + fresnel * rim_strength);
}
