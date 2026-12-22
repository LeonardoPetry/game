// The Apresentador's paint (card #153), with no light: the lantern does not reach the
// road. On his hands and feet his clothes sink to black and only the face holds its
// light: with one tone for all of him he was lost on the ground, and his shirt read
// as the face.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D image : source_color, filter_nearest_mipmap;
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 fog : source_color = vec3(0.0);
// How far this goes, from 0 to 1, and where in the world the face is.
uniform float stark : hint_range(0.0, 1.0) = 0.0;
uniform vec3 face_at;
uniform float face_size = 0.3;

void fragment() {
	vec3 paint = texture(image, UV).rgb;
	vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float face = 1.0 - smoothstep(face_size * 0.75, face_size, distance(at, face_at));
	ALBEDO = mix(paint, paint * mix(0.3, 2.8, face), stark) * tone + fog * (1.0 - face * stark);
}
