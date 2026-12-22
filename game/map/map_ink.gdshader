// The drawing on the map's sheet (card #137): each place is blank, a pencil
// study from hearsay or finished in ink, by how far the protagonist knows it.
shader_type canvas_item;

uniform sampler2D sketch : filter_linear_mipmap;
uniform sampler2D places : filter_linear_mipmap;
uniform vec4 ink_color : source_color = vec4(0.07, 0.035, 0.025, 1.0);
uniform vec4 pencil_color : source_color = vec4(0.11, 0.06, 0.045, 1.0);
// Carousel, wheel, theater and camp; the gate apart. 0 blank, 1 sketch, 2 ink.
uniform vec4 known = vec4(0.0);
uniform float gate_known = 0.0;

void fragment() {
	vec4 whose = texture(places, UV);
	float gate = clamp(1.0 - whose.r - whose.g - whose.b - whose.a, 0.0, 1.0);
	float inked = dot(whose, clamp(known - 1.0, 0.0, 1.0)) + gate * clamp(gate_known - 1.0, 0.0, 1.0);
	float drawn = dot(whose, 1.0 - abs(clamp(known, 0.0, 2.0) - 1.0)) + gate * (1.0 - abs(clamp(gate_known, 0.0, 2.0) - 1.0));
	float ink = texture(TEXTURE, UV).a * inked;
	float pencil = texture(sketch, UV).a * drawn * 0.95;
	COLOR = vec4(mix(pencil_color.rgb, ink_color.rgb, inked), max(ink, pencil));
}
