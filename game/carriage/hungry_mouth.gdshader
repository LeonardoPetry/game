// The mouth in the cabin's floor (card #218). The mesh is wide open, and its second UVs
// say how each vertex shuts (tools/blender/mouth.py): UV2.x, how far along Z to the
// seam; UV2.y, how much of the picture shows over the cabin's own boards.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D paint : source_color, filter_nearest;
uniform sampler2D boards : source_color, repeat_enable, filter_nearest;
uniform float opening = 0.0;
varying vec2 at;
varying float depth;
varying float open;

void vertex() {
	// It breathes, from one corner to the other.
	open = opening * (0.94 + 0.06 * sin(TIME * 1.4 + VERTEX.x * 4.0));
	VERTEX.z += UV2.x * (1.0 - open);
	// The fangs stand until they nearly meet.
	VERTEX.y *= smoothstep(0.0, 0.45, open);
	NORMAL = normalize(mix(vec3(0.0, 1.0, 0.0), NORMAL, open));
	depth = -VERTEX.y;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float shown = clamp(UV2.y, 0.0, 1.0) * smoothstep(0.0, 0.25, open);
	vec3 wood = texture(boards, at * 0.5 + vec2(0.5)).rgb;
	// No light of the cabin's reaches down the throat.
	ALBEDO = mix(wood, texture(paint, UV).rgb, shown) * mix(1.0, 0.04, smoothstep(0.01, 0.12, depth));
	NORMAL = normalize(mix((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, NORMAL, shown));
	ROUGHNESS = mix(1.0, 0.8, shown);
}
