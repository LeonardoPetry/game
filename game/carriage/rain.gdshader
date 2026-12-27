// One depth-tested streak per drop, before the world's pixel shader (#228).
// No screen overlay or particle warm-up when the player changes cameras.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float travel;
uniform float ride_speed;
uniform float flash;
uniform bool camp;
uniform vec3 parchment : source_color = vec3(0.714, 0.561, 0.459);
varying vec3 point;
varying float strength;

void vertex() {
	// A fixed distribution, independent of every generator in the game.
	vec4 seed = fract(sin((float(INSTANCE_ID) + 1.0) * vec4(1.7, 2.3, 4.1, 5.3)) * 4375.5);
	vec3 eye = CAMERA_POSITION_WORLD;
	// The visitor lens looks almost straight down at a few metres of ground.
	bool lens = CAMERA_VISIBLE_LAYERS == 16u;
	vec2 span = vec2(lens ? 4.0 : 24.0);
	vec2 origin = eye.xz - vec2(0.0, lens ? 1.5 : 0.0);
	vec2 offset = seed.xz * span - vec2(0.0, travel);
	vec2 ground = origin + mod(offset - origin, span) - span * 0.5;
	float speed = mix(5.0, 7.5, seed.w);
	float height = lens ? 4.0 : 10.0;
	vec3 center = vec3(ground.x, mod(seed.y * height - TIME * speed, height) - 1.0, ground.y);
	float dist = distance(center, eye);
	// A pixel across at 270p, with a short exposure along the fall.
	float pixel = dist * 2.0 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]);
	vec3 fall = vec3(0.0, -speed, -ride_speed);
	point = center + fall * (UV.y - 0.5) * min(0.031, pixel * 1.9);
	point += INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) * pixel;
	VERTEX = point;
	strength = smoothstep(0.85, 2.0, dist) * (1.0 - smoothstep(6.0, 12.0, dist));
	if (lens) {
		strength *= 1.0 - smoothstep(3.0, 4.0, dist);
	}
	strength *= mix(0.085, 0.23, seed.w);
}

void fragment() {
	// Clip the whole streak at the eaves, including the tilted tail on the road.
	// The extra space at the door keeps the visitor's face clear.
	if (abs(point.x) < 1.62 && point.z > -1.95 && point.z < 4.2 && point.y < 2.6) {
		discard;
	}
	// The merchant's awning in camp.gd.
	if (camp && point.y < 1.7 && distance(point.xz, vec2(-4.3, -10.025)) < 2.0) {
		discard;
	}
	ALBEDO = parchment;
	ALPHA = strength * (0.35 + 0.65 * UV.y) * (1.0 + 2.0 * flash);
}
