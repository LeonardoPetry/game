// A panel of the stage outside the carriage (card #48): a painted layer, the
// sky, the ground or the fog dome. Unshaded, since the night outside gets no
// light the cabin's lantern could give it, and with its own fog by distance from
// the eye: the cabin shares the environment, and the environment's fog would
// fall on the walls too. The cut-out's empty part is discarded, not blended, so
// the panels need no sorting among themselves.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D image : source_color, filter_nearest, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 fog_color : source_color = vec3(0.2, 0.16, 0.11);
uniform float fog_begin = 6.0;
uniform float fog_end = 60.0;
uniform bool fogged = true;
// How much of the panel stands there, for one that comes and goes (the view of
// a stop, #55): below 1 it thins out in a dither pattern, which the palette
// keeps, where a transparent panel would need sorting.
uniform float presence : hint_range(0.0, 1.0) = 1.0;

const int DITHER[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);

void fragment() {
	vec4 texel = texture(image, UV);
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if (texel.a < 0.5 || (float(DITHER[cell.y * 4 + cell.x]) + 0.5) / 16.0 > presence) {
		discard;
	}
	vec3 color = texel.rgb * tint;
	if (fogged) {
		color = mix(color, fog_color, smoothstep(fog_begin, fog_end, length(VERTEX)));
	}
	ALBEDO = color;
}
