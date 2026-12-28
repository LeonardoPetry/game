// Who presses on a window in the siege (card #229, game/carriage/window_crowd.gd):
// a dark shape, whose hands alone catch the cabin's light as they come up to the
// glass. The faces stay in the dark: these are nobody the player knows, though they
// wear the visitors' bodies. The bodies face -Z.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D paint : source_color, filter_nearest;
uniform vec3 dark : source_color;
uniform vec3 hands : source_color;
/** Where the light begins to reach, and has all of it, in metres ahead of the body. */
uniform vec2 ahead;
uniform float glimmer = 0.1;

varying float lit;

void vertex() {
	lit = smoothstep(ahead.x, ahead.y, -VERTEX.z);
}

void fragment() {
	vec3 skin = texture(paint, UV).rgb;
	ALBEDO = skin * mix(dark, hands, lit);
	// With the lantern out, or aside from it, the palms still show against the glass.
	EMISSION = skin * hands * lit * glimmer;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
}
