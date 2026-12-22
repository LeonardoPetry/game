// The stage's painted sky hung over the Feira in the refuge's camp (card #97):
// an arc of the night, its edges and its foot fading into the night's tone, so
// the painting has no border to show. Lit by nothing and fogged by nothing:
// the sky is past the fog.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

uniform sampler2D sky : source_color, filter_nearest;
uniform vec3 night : source_color;

// WorldView.ACCENT_LAYER: the only layer the accent mask's camera sees.
const uint ACCENT_LAYER = 524288u;

void fragment() {
	vec4 painted = texture(sky, UV);
	// Only the red moon and its glow are accent: marked whole, the sky let red
	// through every tree and face in front of it.
	if (CAMERA_VISIBLE_LAYERS == ACCENT_LAYER && painted.r < 3.2 * painted.g) {
		discard;
	}
	float sides = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
	float foot = smoothstep(1.0, 0.96, UV.y);
	float top = smoothstep(0.0, 0.35, UV.y);
	ALBEDO = mix(night, painted.rgb, sides * foot * top * painted.a);
}
