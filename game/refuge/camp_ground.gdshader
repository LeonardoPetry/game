// The ground of the refuge's camp (card #97): the Feira's painted earth, lit by
// the fire. The painting's own light and dark is taken as relief, so the mud's
// ridges catch the fire from its side; the carriage's ruts sink in it, and the
// water that stays in them is flat, black and shiny, and shows the flames.
// Dry and trodden round the fire, grown and dark past the clearing.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D earth : source_color, filter_linear, repeat_enable;
uniform sampler2D noise : filter_linear, repeat_enable, hint_default_black;
// The mean of the earth's painting, in linear light.
uniform float earth_mean = 0.2;
// Metres a repeat of the painting covers.
uniform float repeat_size = 5.0;
uniform vec2 fire = vec2(0.0);
uniform float clearing = 9.0;
uniform vec3 trodden : source_color = vec3(0.55, 0.41, 0.33);
uniform vec3 mud : source_color = vec3(0.27, 0.19, 0.15);
uniform vec3 grown : source_color = vec3(0.2, 0.14, 0.11);
uniform vec3 ash : source_color = vec3(0.09, 0.07, 0.06);
uniform vec3 water : source_color = vec3(0.04, 0.025, 0.02);

varying vec3 place;

float lum(vec2 at) {
	return dot(texture(earth, at / repeat_size).rgb, vec3(0.3333)) / earth_mean;
}

float soft(vec2 at) {
	return texture(noise, at / 23.0).r;
}

// Where the wheels passed: two ruts from the carriage back along the road.
float rut(vec2 at) {
	float x = at.x + (soft(at * 0.6) - 0.5) * 0.8;
	float track = exp(-pow((abs(x) - 1.55) / 0.17, 2.0));
	return track * smoothstep(-1.4, 0.2, at.y);
}

// The relief, in metres.
float relief(vec2 at) {
	return 0.009 * lum(at) + 0.12 * soft(at * 2.3) - 0.07 * rut(at);
}

float wet(vec2 at) {
	float low = 1.0 - soft(at + vec2(4.7, 11.3));
	float dry = smoothstep(1.5, 3.2, distance(at, fire));
	return smoothstep(0.6, 0.64, low * 0.82 + 0.22 * rut(at)) * dry;
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 at = place.xz;
	float far = distance(at, fire);
	float pool = wet(at);
	// Past a few metres the relief is finer than the picture's pixels: it fades,
	// or it flickers.
	float near = 1.0 - smoothstep(9.0, 26.0, length(VERTEX));
	float e = 0.06;
	float h = relief(at);
	vec2 slope = vec2(relief(at + vec2(e, 0.0)) - h, relief(at + vec2(0.0, e)) - h) / e;
	vec3 flat_normal = normalize(cross(dFdy(place), dFdx(place)));
	flat_normal *= sign(flat_normal.y);
	vec3 normal = normalize(flat_normal - vec3(slope.x, 0.0, slope.y) * near * (1.0 - pool));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normal, 0.0)).xyz);

	float patchy = soft(at * 1.7) - 0.5;
	vec3 tone = mix(trodden, mud, smoothstep(0.35, 0.65, soft(at * 1.1 + 3.0)) * 0.75);
	tone = mix(tone, mud, rut(at) * 0.8);
	tone = mix(tone, grown, smoothstep(clearing - 3.0, clearing + 1.5, far + patchy * 5.0));
	tone = mix(tone, ash, 1.0 - smoothstep(0.7, 1.7, far + patchy * 1.2));
	ALBEDO = mix(tone * mix(1.0, lum(at), 0.25 + 0.6 * near), water, pool);
	ROUGHNESS = mix(0.92, 0.06, pool);
	SPECULAR = mix(0.25, 0.9, pool);
}
