// The hook and the winch of the trial stretch (card #153), outside, where no light of
// the cabin reaches: their own shape from a pale sky over the left shoulder, so that
// dark iron still reads at 480x270. `glow` warms the hook over what it would catch.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D image : source_color, filter_nearest;
uniform float bright = 1.0;
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform vec3 warm : source_color = vec3(1.0, 0.8, 0.5);

void fragment() {
	float lit = 0.5 + 0.5 * dot(normalize(NORMAL), normalize(vec3(-0.5, 0.75, 0.45)));
	vec3 color = texture(image, UV).rgb * mix(0.35, 1.9, lit * lit) * bright;
	ALBEDO = color + warm * glow * (0.04 + 0.26 * lit);
}
