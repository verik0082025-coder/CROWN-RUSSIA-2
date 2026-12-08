shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform vec4 water_color : source_color = vec4(0.035, 0.28, 0.39, 0.88);
uniform float effect_strength = 1.0;
uniform float wave_speed = 0.55;

void fragment() {
	vec2 uv = UV * vec2(18.0, 34.0);
	float a = sin(uv.x * 1.7 + TIME * wave_speed) * 0.5 + 0.5;
	float b = cos(uv.y * 1.2 - TIME * wave_speed * 0.72) * 0.5 + 0.5;
	float ripple = (a * b) * effect_strength;
	vec3 deep = water_color.rgb * 0.78;
	vec3 bright = water_color.rgb * 1.28;
	ALBEDO = mix(deep, bright, ripple * 0.42);
	METALLIC = 0.22 + ripple * 0.16;
	ROUGHNESS = mix(0.34, 0.12, ripple);
	ALPHA = water_color.a;
}
