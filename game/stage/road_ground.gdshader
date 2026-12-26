// The ground of the road in 3D, sliding under a carriage
// that stands still. The relief is a sum of sines that repeats every `loop`
// metres, the same as road_view.gd's height_at, so what stands on it fits.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D earth : source_color, filter_linear, repeat_enable;
uniform float earth_mean = 0.2;
uniform float repeat_size = 6.0;
uniform float loop = 72.0;
uniform float traveled = 0.0;
// Where the stops stand: x, z, radius and how much of the stop is there. No bump
// under them (road_view.gd, keep_clear).
uniform vec4 levels[16];
uniform int level_count = 0;
// Where the crossroads stand, along the road from the carriage (road_view.gd, cross).
uniform vec2 forks = vec2(100000.0);
uniform vec3 mud : source_color = vec3(0.42, 0.31, 0.25);
uniform vec3 grown : source_color = vec3(0.24, 0.17, 0.13);
uniform vec3 water : source_color = vec3(0.04, 0.025, 0.02);

varying vec3 place;

float bumpy(vec2 at) {
	float left = 1.0;
	for (int i = 0; i < level_count; i++) {
		left = min(left, 1.0 - levels[i].w * (1.0 - smoothstep(levels[i].z, levels[i].z + 1.5, distance(at, levels[i].xy))));
	}
	return left;
}

float height(vec2 at) {
	float k = TAU / loop;
	float away = abs(at.x);
	float side = at.x < 0.0 ? -1.0 : 1.0;
	// The bumps end before the hills: on them the low moon drew each as a stripe.
	float bump = 0.11 * sin(k * 11.0 * at.y + at.x * 1.3) * sin(k * 7.0 * at.y - at.x * 0.9) * smoothstep(2.2, 4.5, away) * (1.0 - smoothstep(9.0, 15.0, away));
	float bank = smoothstep(11.0, 34.0, away) * (2.2 + 1.3 * sin(k * 3.0 * at.y + side * 1.7) + 0.7 * sin(k * 5.0 * at.y + at.x * 0.2));
	return bump * bumpy(vec2(at.x, at.y - traveled)) + bank;
}

float lum(vec2 at) {
	return dot(texture(earth, at / repeat_size).rgb, vec3(0.3333)) / earth_mean;
}

// How far this ground is from the middle of the nearest side road.
float beside(vec2 at) {
	float z = at.y - traveled + 0.18 * sin(at.x * 0.7);
	return min(abs(z - forks.x), abs(z - forks.y));
}

float aside(vec2 at) {
	return exp(-pow((beside(at) - 0.85) / 0.24, 2.0)) * smoothstep(1.6, 2.6, abs(at.x));
}

float rut(vec2 at) {
	float x = at.x + 0.12 * sin(TAU / loop * 9.0 * at.y);
	return max(exp(-pow((abs(x) - 1.55) / 0.2, 2.0)), aside(at));
}

float relief(vec2 at) {
	return 0.02 * lum(at) - 0.08 * rut(at);
}

float wet(vec2 at) {
	float k = TAU / loop;
	float low = 0.5 + 0.3 * sin(k * 13.0 * at.y + at.x * 0.8) + 0.3 * sin(k * 5.0 * at.y - at.x * 1.9);
	return smoothstep(0.86, 0.92, low + 0.2 * rut(at) - 0.12 * lum(at) + 0.08) * (1.0 - smoothstep(6.0, 9.0, abs(at.x)));
}

void vertex() {
	vec2 at = vec2(VERTEX.x, VERTEX.z + traveled);
	VERTEX.y += height(at);
	place = vec3(at.x, VERTEX.y, at.y);
}

void fragment() {
	vec2 at = place.xz;
	float pool = wet(at);
	float near = 1.0 - smoothstep(8.0, 22.0, length(VERTEX));
	float e = 0.06;
	float h = relief(at);
	vec2 fine = vec2(relief(at + vec2(e, 0.0)) - h, relief(at + vec2(0.0, e)) - h) / e * near * (1.0 - pool);
	float w = 0.25;
	vec2 wide = vec2(height(at + vec2(w, 0.0)) - height(at - vec2(w, 0.0)), height(at + vec2(0.0, w)) - height(at - vec2(0.0, w))) / (2.0 * w);
	vec3 normal = normalize(vec3(-fine.x - wide.x, 1.0, -fine.y - wide.y));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normal, 0.0)).xyz);
	vec3 tone = mix(mud, grown, smoothstep(3.0, 8.0, abs(at.x) + sin(at.y * TAU / loop * 6.0)) * smoothstep(1.3, 2.4, beside(at)));
	ALBEDO = mix(tone * mix(1.0, lum(at), 0.25 + 0.6 * near), water, pool);
	ALBEDO *= 1.0 - 0.7 * aside(at);
	ROUGHNESS = mix(0.95, 0.1, pool);
	SPECULAR = mix(0.2, 0.9, pool);
}
