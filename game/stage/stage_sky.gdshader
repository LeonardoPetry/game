// The sky outside (cards #131, #141 and #188), of the stage and of the refuge's
// camp: one painting on a dome round the player, so wherever they look, up too,
// there is sky. Flat panels, one on each side of the road, ended in a cut with the
// fog's flat colour past it, and each hung a moon of its own; the ring that took
// their place had no top, and the camp's own arc stood over the Feira alone.
// The painting stands once, its middle at the dome's +x (to the right of the
// carriage, where the Feira's moon is). What it leaves of the turn is the painting
// again, mirrored at each edge, so the clouds go on without a seam; the two
// mirrored ends meet at -x and melt into each other there.
// Wrapped up to the zenith it would pinch into a star, so up there the same clouds
// lie flat overhead instead, and the two melt into each other on the way.
// The foot goes into the fog, as the ground and the layers do at the road's end.
// The environment's fog, which only the camp has, stays out: the sky is past it.
// Left out on purpose: the red accent of the moon on the road
// (docs/arquitetura.md, 9). Only the camp marks its sky.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

uniform sampler2D image : source_color, filter_nearest;
// The lightning's light, as in stage_panel.gdshader.
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 fog_color : source_color = vec3(0.2, 0.16, 0.11);
// How high the painting reaches, as the tangent of the angle over the horizon,
// and the share of the turn it takes.
uniform float reach = 1.68;
uniform float share : hint_range(0.1, 1.0) = 0.6;
// Where the fog lets go of the sky, as shares of the painting's height.
uniform vec2 haze = vec2(0.05, 0.17);

// WorldView.ACCENT_LAYER: the only layer the accent mask's camera sees.
const uint ACCENT_LAYER = 524288u;
// The painting's own border, a lighter line, stays out of the picture.
const float BORDER = 0.013;
// Half of what the two mirrored ends melt over, as a share of the turn.
const float MELT = 0.06;
// Where the clouds overhead take over, as shares of the painting's height.
const vec2 OVERHEAD = vec2(0.5, 0.95);
// The part of the painting they come from: its left, down to over the moon.
const float OVERHEAD_ACROSS = 0.3;
const float OVERHEAD_DOWN = 0.6;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

// Back and forth between 0 and 1, so a picture repeated by it has no seam.
float mirrored(float along) {
	return 1.0 - abs(1.0 - mod(along, 2.0));
}

vec3 painted(float across, float down) {
	return texture(image, mix(vec2(BORDER), vec2(1.0 - BORDER), vec2(mirrored(across), down))).rgb;
}

void fragment() {
	// 0 at the painting's middle, a half behind it, either way round.
	float turn = atan(at.z, at.x) / TAU;
	float up = max(at.y, 0.0) / max(length(at.xz) * reach, 0.0001);
	float down = 1.0 - min(up, 1.0);
	vec3 color = painted(0.5 + turn / share, down);
	float from_meeting = 0.5 - abs(turn);
	if (from_meeting < MELT) {
		vec3 other = painted(0.5 + (turn - sign(turn)) / share, down);
		color = mix(other, color, 0.5 + 0.5 * smoothstep(0.0, MELT, from_meeting));
	}
	float overhead = smoothstep(OVERHEAD.x, OVERHEAD.y, up);
	if (overhead > 0.0) {
		// Seen as a flat ceiling of clouds, at the size they have lower down.
		vec2 flat_at = at.xz / at.y;
		vec3 above = painted(OVERHEAD_ACROSS + flat_at.x / (share * TAU), OVERHEAD_DOWN * mirrored(0.5 + flat_at.y / (reach * OVERHEAD_DOWN)));
		color = mix(color, above, overhead);
	}
	// Only the red moon and its glow are accent: marked whole, the sky let red
	// through every tree and face in front of it.
	if (CAMERA_VISIBLE_LAYERS == ACCENT_LAYER && color.r < 3.2 * color.g) {
		discard;
	}
	ALBEDO = mix(fog_color, color, smoothstep(haze.x, haze.y, up)) * tint;
}
