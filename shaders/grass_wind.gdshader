shader_type spatial;
render_mode cull_disabled;

uniform vec4 grass_color : source_color = vec4(0.20, 0.48, 0.16, 1.0);
uniform float wind_strength = 0.28;
uniform float wind_speed = 1.7;

void vertex() {
	float height_factor = clamp(UV.y, 0.0, 1.0);
	float world_phase = (MODEL_MATRIX[3].x + MODEL_MATRIX[3].z) * 0.09;
	float sway = sin(TIME * wind_speed + world_phase + VERTEX.y * 2.4);
	VERTEX.x += sway * wind_strength * height_factor * height_factor;
}

void fragment() {
	float tip_light = mix(0.78, 1.12, clamp(UV.y, 0.0, 1.0));
	ALBEDO = grass_color.rgb * tip_light;
	ROUGHNESS = 0.92;
}
