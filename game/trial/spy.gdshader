// Whoever spies in the trial stretch (card #199): their paint, lit as a solid. What
// would come in through the carriage's wall is not drawn; only the window's opening
// lets anything in (Matheus's picture of 24/12: the legs stood inside the cabin).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D paint : source_color, filter_nearest;
uniform vec4 tone : source_color = vec4(1.0);
uniform bool walled = false;
uniform mat4 to_cabin;
// An arm is in: past the wall's inner face it shows wherever it goes (card #201).
uniform bool arm_in = false;
uniform float inner_wall = 1.13;
// Where the outer face of the wall is, and the middle and half size of the opening
// (along the wall, and up).
uniform float wall = 1.27;
uniform vec4 opening = vec4(0.175, 1.15, 0.262, 0.287);
varying vec3 at;

void vertex() {
	at = (to_cabin * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (walled && abs(at.x) < wall && !(arm_in && abs(at.x) < inner_wall)) {
		vec2 off = abs(vec2(at.z, at.y) - opening.xy);
		if (off.x > opening.z || off.y > opening.w) {
			discard;
		}
	}
	ALBEDO = texture(paint, UV).rgb * tone.rgb;
	ROUGHNESS = 0.7;
	SPECULAR = 0.35;
}
