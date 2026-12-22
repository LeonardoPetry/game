// The ground of the stage (card #119): painted earth, repeated under the road
// and between the panels, with the same fog as the panels (stage_panel.gdshader).
// It was one flat colour, and a stop's painted earth, much darker, ended on it in
// a straight cut across the window. So the ground takes the tone of the stop's
// earth where its painting stands, and goes back to the region's away from it.
// The bank of earth past the end of a stop's painting (game/stop/stop_view.gd)
// is drawn with it too, standing. Unshaded for the same reason as the panels.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The earth's light and dark around its own mean, in grey: the tones below give
// the colour, so one texture serves every stop.
uniform sampler2D earth : source_color, filter_nearest, repeat_enable, hint_default_white;
// The mean of the texture, in linear light (tools/art_pipeline/ground.py).
uniform float earth_mean = 1.0;
// Metres a repeat of the texture covers. Its top runs along the road and its
// middle is under the carriage, where a pair of ruts can be.
uniform float repeat_size = 8.0;
// Where the texture would be finer than the picture's pixels it only flickers:
// from the first distance to the second it fades into the flat tone.
uniform vec2 detail_range = vec2(9.0, 22.0);
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 fog_color : source_color = vec3(0.2, 0.16, 0.11);
uniform float fog_begin = 6.0;
uniform float fog_end = 60.0;
// How far the carriage has ridden: the earth slides past it with the panels.
uniform float traveled = 0.0;
// The stops' paintings on the ground: two, since one leaves while the next
// comes when another road is taken mid-ride. Each has its ends (x and z of one,
// then of the other), the tone of its earth as it is lit now, in linear light,
// and how much of the painting stands there.
uniform vec4 stop_ends[2];
uniform vec3 stop_tones[2];
uniform float stop_presences[2];
// How far from the painting the ground has all of its tone, and none of it.
uniform vec2 stop_range = vec2(1.0, 7.0);

// For the bank: its texture comes from its UV, in metres, and it thins out in
// the panels' dither as the painting comes and goes.
uniform bool standing = false;
uniform float presence : hint_range(0.0, 1.0) = 1.0;

const int DITHER[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if ((float(DITHER[cell.y * 4 + cell.x]) + 0.5) / 16.0 > presence) {
		discard;
	}
	vec3 tones = vec3(0.0);
	float weights = 0.0;
	float bare = 1.0;
	for (int i = 0; i < 2; i++) {
		vec2 from = stop_ends[i].xy;
		vec2 along = stop_ends[i].zw - from;
		float at = clamp(dot(place.xz - from, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
		float away = distance(place.xz, from + along * at);
		float weight = stop_presences[i] * (1.0 - smoothstep(stop_range.x, stop_range.y, away));
		tones += stop_tones[i] * weight;
		weights += weight;
		bare *= 1.0 - weight;
	}
	vec3 tone = mix(tones / max(weights, 0.0001), tint, bare);
	float detail = texture(earth, (standing ? UV : vec2(place.x + repeat_size * 0.5, place.z + traveled)) / repeat_size).r / earth_mean;
	detail = mix(detail, 1.0, smoothstep(detail_range.x, detail_range.y, length(VERTEX)));
	vec3 color = tone * detail;
	ALBEDO = mix(color, fog_color, smoothstep(fog_begin, fog_end, length(VERTEX)));
}
