// A sheet the wind holds against something and beats (card #211): its upper corner
// is loose and the rest is still, so the eye goes to it with no sound. In the
// model's space: up is y, toward the carriage is z.
// Its tone is the lightest of the palette, but by night it fell to the earth's
// own: `catch_light` is the little it keeps in the dark. Kept low on purpose, for
// a find is no shining icon (docs/brainstorm.md, "Paradas", "Procurar").
shader_type spatial;
render_mode cull_disabled;

uniform vec3 tone : source_color = vec3(0.71, 0.56, 0.46);
uniform float catch_light : hint_range(0.0, 1.0) = 0.2;
// How far the loose corner comes off, in metres.
uniform float reach = 0.16;

void vertex() {
	float loose = smoothstep(-0.12, 0.3, VERTEX.y + 0.45 * VERTEX.x);
	// Gusts, and the beating inside each one.
	float gust = 0.3 + 0.7 * smoothstep(-0.2, 0.9, sin(TIME * 1.3) + 0.5 * sin(TIME * 2.9 + 1.0));
	float beat = 0.55 + 0.45 * sin(TIME * 17.0 + VERTEX.x * 9.0);
	float off = loose * gust * beat;
	VERTEX.z += off * reach;
	VERTEX.y -= off * off * reach * 0.5;
	NORMAL = normalize(NORMAL + vec3(-0.45, -1.0, 0.0) * off * 1.2);
}

void fragment() {
	// The shade of its folds, which the model carries (tools/blender/camp.py, occlude).
	vec3 paper = tone * COLOR.rgb;
	ALBEDO = paper;
	ROUGHNESS = 1.0;
	EMISSION = paper * catch_light;
}
