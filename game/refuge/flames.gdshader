// The camp's fire (card #97): tongues of flame drawn by rising noise on a card
// that turns to whoever looks, in blocks as big as the world's pixels. Its
// colours are the palette's two live reds and the pale heart, which the final
// shader lets through where the scene marks the card as accent.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec3 heart : source_color = vec3(0.96, 0.78, 0.56);
uniform vec3 body : source_color = vec3(0.86, 0.36, 0.2);
uniform vec3 edge : source_color = vec3(0.57, 0.2, 0.15);
// Blocks across and up the card.
uniform vec2 blocks = vec2(34.0, 44.0);
uniform float shift = 0.0;
uniform float speed = 1.0;

void vertex() {
	// Turns about the vertical only: seen from above, a fire does not lie down.
	vec3 to_eye = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to_eye));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(side * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(cross(side, vec3(0.0, 1.0, 0.0)), 0.0),
		MODEL_MATRIX[3]);
}

void fragment() {
	vec2 at = (floor(UV * blocks) + 0.5) / blocks;
	float up = 1.0 - at.y;
	float t = TIME * speed;
	float slow = texture(noise, vec2(at.x * 0.35 + shift, up * 0.3 - t * 0.28)).r;
	float fast = texture(noise, vec2(at.x * 0.9 + shift * 2.0, up * 0.7 - t * 0.62)).r;
	float lick = slow * 0.62 + fast * 0.38;
	// The tongues lean and part more the higher they are.
	float x = (at.x - 0.5) * 2.0 + (slow - 0.5) * 1.1 * up;
	float wide = mix(0.8, 0.12, pow(up, 0.75)) * smoothstep(-0.05, 0.1, up);
	float heat = 1.0 - abs(x) / max(wide, 0.01);
	heat = heat * 0.75 + (lick - 0.5) * 2.3 * (0.35 + up) - up * 0.32 + 0.12;
	if (heat < 0.08) {
		discard;
	}
	ALBEDO = heat > 0.55 ? heart : (heat > 0.24 ? body : edge);
}
