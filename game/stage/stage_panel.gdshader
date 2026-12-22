// A panel of the stage outside the carriage (card #48): a painted layer or
// the fog dome; the ground and the sky have their own, stage_ground.gdshader and
// stage_sky.gdshader. Unshaded, since the night outside gets no
// light the cabin's lantern could give it, and with its own fog by distance from
// the eye: the cabin shares the environment, and the environment's fog would
// fall on the walls too. The cut-out's empty part is discarded, not blended, so
// the panels need no sorting among themselves.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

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
// The share of the panel's width that thins out toward each side (x) and of its
// height toward its foot (y), in the same pattern: a stop's painting ended
// in a straight cut, seen through the window past its end (card #108), and it
// thins out onto the ground and the bank of earth behind it (card #119). 0 keeps that edge whole.
uniform vec2 edge_fade = vec2(0.0);

const int DITHER[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);

void fragment() {
	vec4 texel = texture(image, UV);
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	float side = edge_fade.x > 0.0 ? clamp(min(UV.x, 1.0 - UV.x) / edge_fade.x, 0.0, 1.0) : 1.0;
	float foot = edge_fade.y > 0.0 ? clamp((1.0 - UV.y) / edge_fade.y, 0.0, 1.0) : 1.0;
	if (texel.a < 0.5 || (float(DITHER[cell.y * 4 + cell.x]) + 0.5) / 16.0 > presence * min(side, foot)) {
		discard;
	}
	vec3 color = texel.rgb * tint;
	if (fogged) {
		color = mix(color, fog_color, smoothstep(fog_begin, fog_end, length(VERTEX)));
	}
	ALBEDO = color;
}
