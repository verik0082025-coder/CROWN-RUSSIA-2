shader_type spatial;
render_mode cull_disabled;

uniform vec4 wheel_albedo : source_color = vec4(0.04, 0.04, 0.04, 1.0);
uniform float wheel_metallic = 0.0;
uniform float wheel_roughness = 0.8;
uniform float wheel_spin = 0.0;
uniform float steering_angle = 0.0;

const vec3 CENTER_0 = vec3(0.5012, 52.6928, 1.4139);
const vec3 CENTER_1 = vec3(0.5013, 46.4984, 1.4140);
const vec3 CENTER_2 = vec3(11.9910, 52.7684, 1.3533);
const vec3 CENTER_3 = vec3(11.9913, 46.4438, 1.3533);

void vertex() {
float best_distance = distance(VERTEX, CENTER_0);
int wheel_index = 0;
float d1 = distance(VERTEX, CENTER_1);
float d2 = distance(VERTEX, CENTER_2);
float d3 = distance(VERTEX, CENTER_3);
if (d1 < best_distance) {
	best_distance = d1;
	wheel_index = 1;
}
if (d2 < best_distance) {
	best_distance = d2;
	wheel_index = 2;
}
if (d3 < best_distance) {
	best_distance = d3;
	wheel_index = 3;
}
if (best_distance < 1.62) {
	vec3 center = CENTER_0;
	if (wheel_index == 1) {
		center = CENTER_1;
	} else if (wheel_index == 2) {
		center = CENTER_2;
	} else if (wheel_index == 3) {
		center = CENTER_3;
	}
	float steer = (wheel_index == 0 || wheel_index == 2) ? steering_angle : 0.0;
	float cs = cos(steer);
	float sn = sin(steer);
	vec3 p = VERTEX - center;
	vec3 n = NORMAL;
	p = vec3(p.x * cs - p.y * sn, p.x * sn + p.y * cs, p.z);
	n = vec3(n.x * cs - n.y * sn, n.x * sn + n.y * cs, n.z);
	float cw = cos(wheel_spin);
	float sw = sin(wheel_spin);
	p = vec3(p.x * cw + p.z * sw, p.y, -p.x * sw + p.z * cw);
	n = vec3(n.x * cw + n.z * sw, n.y, -n.x * sw + n.z * cw);
	VERTEX = center + p;
	NORMAL = normalize(n);
}
}

void fragment() {
ALBEDO = wheel_albedo.rgb;
METALLIC = wheel_metallic;
ROUGHNESS = wheel_roughness;
}
