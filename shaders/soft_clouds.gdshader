shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform float cloud_speed = 0.006;
uniform float cloud_density = 0.58;
uniform vec3 cloud_color : source_color = vec3(0.92, 0.86, 0.82);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(13.0, 7.0);
	p.x += TIME * cloud_speed * 18.0;
	float n = noise2(p) * 0.58 + noise2(p * 2.1 + 8.0) * 0.28 + noise2(p * 4.2) * 0.14;
	float cloud = smoothstep(cloud_density, cloud_density + 0.16, n);
	ALBEDO = cloud_color;
	ALPHA = cloud * 0.68;
}
