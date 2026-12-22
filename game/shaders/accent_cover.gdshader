// The cover of WorldView.cover_accent (card #97): drawn only by the accent
// mask's camera, in a blue nothing marked can have, which the final shader reads
// as "something plain stands in front here". Every other camera draws none of it.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

// WorldView.ACCENT_LAYER: the only layer the mask's camera sees.
const uint ACCENT_LAYER = 524288u;

void vertex() {
	if (CAMERA_VISIBLE_LAYERS != ACCENT_LAYER) {
		// Behind every near plane, so no pixel of it is drawn.
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
}

void fragment() {
	ALBEDO = vec3(0.0, 0.0, 1.0);
}
