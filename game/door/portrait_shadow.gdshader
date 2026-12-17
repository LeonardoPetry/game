// The visitor's shadow on what is behind them, drawn only in the lightning's
// flash (card #44). A creature casts none: the "no shadow in the lightning" tell
// is this quad staying empty (docs/brainstorm.md, "Sinais").
//
// A silhouette from the portrait's outline and not a real shadow from a light:
// a light from the carriage's side would be blocked by the carriage itself, and
// the flash only lasts a few frames anyway. Same pixel grid as the figure
// (portrait.gdshader), without the breath, which a few frames would not show.
// The quad sits 10 cm to the visitor's left, the side the door gap shows from
// the seat (card #77): 6 cm to the right hid it behind the door's edge.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D portrait : source_color, filter_nearest;
uniform vec2 size = vec2(1.0, 1.0);
uniform float headroom = 4.0;
uniform vec3 shadow_color : source_color = vec3(0.04, 0.03, 0.025);
// How much of the shadow shows now: the flash, or 0 for whoever casts none.
uniform float strength = 0.0;

void fragment() {
	vec2 cell = floor(vec2(UV.x * size.x, UV.y * (size.y + headroom) - headroom));
	bool inside = all(greaterThanEqual(cell, vec2(0.0))) && all(lessThan(cell, size));
	float alpha = inside ? texture(portrait, (cell + 0.5) / size).a : 0.0;
	ALBEDO = shadow_color;
	ALPHA = alpha * step(0.05, strength);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
