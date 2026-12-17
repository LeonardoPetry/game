// What the lightning lights behind the visitor at the gap (card #44): the air
// and the road behind them, for a few frames. Out of the flash it is gone, so
// the gap shows the stage outside (#48), which the flash does not reach yet.
// Unshaded, so the flash is the only light it ever gets.
shader_type spatial;
render_mode unshaded;

uniform vec3 lit : source_color = vec3(0.72, 0.7, 0.68);
uniform float flash = 0.0;

void fragment() {
	ALBEDO = lit;
	ALPHA = clamp(flash, 0.0, 1.0);
}
