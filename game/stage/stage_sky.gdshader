// The sky of the stage (cards #131 and #141): one painting on a ring round the
// carriage, so no window nor the door finds where it ends. Flat panels, one on
// each side of the road, ended in a cut with the fog's flat colour past it, and
// each hung a moon of its own.
// The painting stands once, its middle to the right of the carriage, where the
// Feira's moon is. What it leaves of the ring is the painting again, mirrored
// at each edge, so the clouds go on without a seam; the two mirrored ends meet
// to the left of the carriage and melt into each other there.
// The foot goes into the fog, as the ground and the layers do at the road's end.
// Left out on purpose: the red accent of the moon (docs/arquitetura.md, 9).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D image : source_color, filter_nearest;
// The lightning's light, as in stage_panel.gdshader.
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 fog_color : source_color = vec3(0.2, 0.16, 0.11);
// The ring's height in metres, and the share of its turn the painting takes.
uniform float height = 100.0;
uniform float share : hint_range(0.1, 1.0) = 0.6;
// Where the fog lets go of the sky, as shares of the ring's height.
uniform vec2 haze = vec2(0.05, 0.17);

// The painting's own border, a lighter line, stays out of the picture.
const float BORDER = 0.013;
// Half of what the two mirrored ends melt over, as a share of the turn.
const float MELT = 0.06;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

vec3 painted(float across, float down) {
	float mirrored = 1.0 - abs(1.0 - mod(across, 2.0));
	return texture(image, vec2(mix(BORDER, 1.0 - BORDER, mirrored), mix(BORDER, 1.0 - BORDER, down))).rgb;
}

void fragment() {
	// 0 to the right of the carriage, a half to its left, either way round.
	float turn = atan(at.z, at.x) / TAU;
	float up = clamp(at.y / height + 0.5, 0.0, 1.0);
	vec3 color = painted(0.5 + turn / share, 1.0 - up);
	float from_meeting = 0.5 - abs(turn);
	if (from_meeting < MELT) {
		vec3 other = painted(0.5 + (turn - sign(turn)) / share, 1.0 - up);
		color = mix(other, color, 0.5 + 0.5 * smoothstep(0.0, MELT, from_meeting));
	}
	ALBEDO = mix(fog_color, color, smoothstep(haze.x, haze.y, up)) * tint;
}
