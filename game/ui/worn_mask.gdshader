// The inside of the show's mask round the eyes (game/ui/worn_mask.gd). Two wide holes that
// meet over the nose, so the middle of the sight, where the stage is, stays open. In whole
// pixels of the 480x270 world, as all the rest. `on` slides it down over the sight.
shader_type canvas_item;

uniform float on : hint_range(0.0, 1.0) = 1.0;

const vec2 GRID = vec2(480.0, 270.0);

float hole(vec2 at, vec2 middle, vec2 reach) {
	vec2 from = (at - middle) / reach;
	// Drawn down at the outer corner, as a grin's eyes are.
	return length(from);
}

void fragment() {
	vec2 cell = floor(UV * GRID) + 0.5;
	vec2 at = (cell - GRID * 0.5) / GRID.y;
	at.y += (1.0 - on) * 1.3;
	float side = abs(at.x);
	at.y -= side * side * 0.16;
	float near = hole(vec2(side, at.y), vec2(0.33, -0.01), vec2(0.5, 0.42));
	// The bridge of the nose comes up between the two.
	near = max(near, 1.0 + (at.y - 0.34) * 3.0 - side * 4.5);
	float rough = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float edge = near + (rough - 0.5) * 0.02;
	if (edge < 1.0) {
		discard;
	}
	// The thickness of the papier-mache catches a little of the light, dithered as the world.
	float lit = 1.0 - smoothstep(1.0, 1.07, edge);
	float shade = floor(lit * 3.0 + rough) / 3.0;
	COLOR = vec4(mix(vec3(0.02, 0.018, 0.016), vec3(0.17, 0.115, 0.078), shade), 1.0);
}
