// PROTOTYPE (card #184): the mist lying low over the road, in patches that slide
// with it (road_view.gd) and close with its loop. None in the cabin.
shader_type fog;

uniform float loop = 72.0;
uniform float traveled = 0.0;
uniform float ground = -0.9;
uniform float amount = 1.1;
uniform vec3 tone : source_color = vec3(0.36, 0.27, 0.22);

void fog() {
	vec3 at = WORLD_POSITION;
	float k = TAU / loop;
	float z = at.z + traveled;
	float patches = 0.5 + 0.32 * sin(k * 5.0 * z + at.x * 0.35 + TIME * 0.11) + 0.3 * sin(k * 9.0 * z - at.x * 0.5 - TIME * 0.17);
	float over = max(at.y - ground, 0.0);
	vec2 cabin = max(abs(at.xz - vec2(0.0, 2.4)) - vec2(1.4, 5.2), 0.0);
	DENSITY = amount * clamp((patches - 0.3) * 1.6, 0.0, 1.0) * exp(-over * 2.6) * smoothstep(0.3, 2.2, length(cabin)) * (1.0 - smoothstep(30.0, 36.0, abs(at.z)));
	ALBEDO = tone;
}
