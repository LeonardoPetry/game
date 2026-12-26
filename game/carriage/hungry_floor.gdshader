// The cabin's floor while the mouth is in it (card #218): the boards as its material
// draws them, with a hole where game/carriage/hungry_mouth.gd lays the model.
shader_type spatial;

uniform sampler2D boards : source_color, repeat_enable, filter_nearest;
// The middle of the hole and half its length and width, in the world's metres.
uniform vec2 middle;
uniform vec2 hole = vec2(0.3, 0.2);
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	if (length((at - middle) / hole) < 1.0) {
		discard;
	}
	ALBEDO = texture(boards, at * 0.5 + vec2(0.5)).rgb;
	ROUGHNESS = 1.0;
}
