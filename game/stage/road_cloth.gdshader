// PROTOTYPE (card #184): a torn banner in the wind of the road. It hangs from its
// top edge (UV.y 0), so what is lower moves more; gusts come and go.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D weave : source_color, filter_nearest, repeat_enable;
uniform vec3 tone : source_color = vec3(0.42, 0.3, 0.24);
uniform float phase = 0.0;

void vertex() {
	float low = UV.y;
	float gust = 0.55 + 0.45 * sin(TIME * 0.7 + phase) * sin(TIME * 0.31 + phase * 2.0);
	float wave = sin(TIME * 3.1 + phase - low * 4.0 + UV.x * 1.7);
	VERTEX.z += low * (0.34 * gust + 0.13 * wave * gust);
	VERTEX.x += low * 0.06 * sin(TIME * 2.3 + phase + low * 5.0) * gust;
	VERTEX.y += low * low * 0.12 * gust;
	NORMAL = normalize(vec3(0.0, 0.3 * gust, 1.0) + vec3(0.35 * cos(UV.x * 9.0 + wave), 0.4 * wave * low, 0.0));
}

void fragment() {
	// Its foot is in rags, and it has a few holes.
	float rags = 0.8 + 0.13 * sin(UV.x * 17.0 + phase) + 0.08 * sin(UV.x * 41.0 + phase * 3.0);
	float hole = sin(UV.x * 7.0 + phase * 5.0) * sin(UV.y * 9.0 + phase * 7.0) + 0.3 * sin(UV.x * 23.0) * sin(UV.y * 31.0);
	if (UV.y > rags || hole > 1.02) {
		discard;
	}
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = tone * texture(weave, UV * vec2(0.5, 1.1)).rgb * 1.8;
	ROUGHNESS = 1.0;
}
