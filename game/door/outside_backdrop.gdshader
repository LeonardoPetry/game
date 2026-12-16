// What is behind the visitor through the gap, until the stage outside (#48)
// takes its place: the night, which the lightning lights up for a few frames
// (card #44). Unshaded like the Outside quad of the carriage, whose colour it
// keeps, so the flash is the only light it ever gets.
shader_type spatial;
render_mode unshaded;

uniform vec3 night : source_color = vec3(0.13, 0.13, 0.15);
uniform vec3 lit : source_color = vec3(0.72, 0.7, 0.68);
uniform float flash = 0.0;

void fragment() {
	ALBEDO = mix(night, lit, flash);
}
