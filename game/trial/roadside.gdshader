// What stands by the road behind the carriage on the trial stretch (card #153): the
// refuge's models without the lantern's light, which does not reach them. The night
// gives them a little shape from above, and the stage's fog takes them with distance,
// as it does the painted panels (game/stage/stage_panel.gdshader).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D image : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 fog_color : source_color = vec3(0.2, 0.16, 0.11);
uniform float fog_begin = 6.0;
uniform float fog_end = 60.0;

void fragment() {
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 color = texture(image, UV).rgb * COLOR.rgb * tint * (0.75 + 0.35 * dot(normalize(NORMAL), up));
	ALBEDO = mix(color, fog_color, smoothstep(fog_begin, fog_end, length(VERTEX)));
}
