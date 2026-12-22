// The mask on the carousel and its rope (card #153): the light, the fog and the
// comings and goings of the painting it hangs on (game/stage/stage_panel.gdshader),
// and a shade of its own from how it is turned. That comes as `turn`, and not from
// the drawn normals: on the carousel the model is pressed flat against the painting.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D image : source_color, filter_linear;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 fog_color : source_color = vec3(0.2, 0.16, 0.11);
uniform float fog_begin = 6.0;
uniform float fog_end = 60.0;
uniform bool fogged = true;
uniform float presence : hint_range(0.0, 1.0) = 1.0;
uniform float turn = 0.0;
uniform float bright = 1.25;

const int DITHER[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);

varying float lit;

void vertex() {
	vec3 facing = vec3(cos(turn) * NORMAL.x + sin(turn) * NORMAL.z, NORMAL.y, cos(turn) * NORMAL.z - sin(turn) * NORMAL.x);
	lit = 0.5 + 0.5 * dot(facing, normalize(vec3(-0.45, 0.45, 0.75)));
}

void fragment() {
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if ((float(DITHER[cell.y * 4 + cell.x]) + 0.5) / 16.0 > presence) {
		discard;
	}
	vec3 color = texture(image, UV).rgb * tint * bright * mix(0.35, 1.15, lit);
	if (fogged) {
		color = mix(color, fog_color, smoothstep(fog_begin, fog_end, length(VERTEX)));
	}
	ALBEDO = color;
}
