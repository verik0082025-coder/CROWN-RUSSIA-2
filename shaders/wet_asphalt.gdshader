shader_type spatial;

uniform float effect_strength = 0.0;
uniform vec3 road_color : source_color = vec3(0.075, 0.082, 0.09);

void fragment() {
	float streak = sin(UV.y * 95.0 + sin(UV.x * 17.0) * 2.0) * 0.5 + 0.5;
	float sheen = streak * effect_strength;
	ALBEDO = mix(road_color, road_color * 1.8 + vec3(0.035), sheen * 0.24);
	METALLIC = 0.08 + sheen * 0.32;
	ROUGHNESS = mix(0.86, 0.20, sheen);
}
