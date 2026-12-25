// The Apresentador's paint on the road (card #159), with no light: the lantern does
// not reach that far. The environment's fog would swallow him whole at half his way,
// so it is off here and `fog` stands for it: he has to be found far away, dark on the
// sky. What is missing of `presence` goes in a pattern of whole pixels, so he comes
// out of the dark and goes back into it instead of being there from one frame to the
// next.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D image : source_color, filter_nearest_mipmap;
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 fog : source_color = vec3(0.0);
uniform float presence : hint_range(0.0, 1.0) = 1.0;

const float PATTERN[16] = float[](
	0.03, 0.53, 0.16, 0.66,
	0.78, 0.28, 0.91, 0.41,
	0.22, 0.72, 0.09, 0.59,
	0.97, 0.47, 0.84, 0.34
);

void fragment() {
	ivec2 at = ivec2(FRAGCOORD.xy) % 4;
	if (presence < PATTERN[at.y * 4 + at.x]) {
		discard;
	}
	ALBEDO = texture(image, UV).rgb * tone + fog;
}
