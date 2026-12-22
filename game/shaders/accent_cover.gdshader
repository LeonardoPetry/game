// The cover of WorldView.cover_accent (card #97): drawn only by the accent
// mask's camera, in a blue nothing marked can have, which the final shader reads
// as "something plain stands in front here". Every other camera draws none of it.
// A cut-out covers with its outline: `cutout` is its image, on the pixel grid of
// game/door/portrait.gdshader (size, headroom, and the breath's rise).
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

// WorldView.ACCENT_LAYER: the only layer the mask's camera sees.
const uint ACCENT_LAYER = 524288u;

// Off, the whole mesh covers: its UVs repeat past 1 on boards and cloths.
uniform bool cut_out = false;
uniform sampler2D cutout : hint_default_white, filter_nearest;
uniform vec2 size = vec2(1.0, 1.0);
uniform float headroom = 0.0;
uniform float shoulders = 0.4;
uniform float rise = 0.0;
// The z_clip_scale of what it covers for: drawn nearer than it is, or as it is.
uniform float near_scale = 1.0;

void vertex() {
	if (CAMERA_VISIBLE_LAYERS != ACCENT_LAYER) {
		// Behind every near plane, so no pixel of it is drawn.
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		Z_CLIP_SCALE = near_scale;
	}
}

void fragment() {
	ALBEDO = vec3(0.0, 0.0, 1.0);
	if (cut_out) {
		vec2 px = vec2(UV.x * size.x, UV.y * (size.y + headroom) - headroom);
		float down = clamp(px.y / size.y, 0.0, 1.0);
		px.y += rise * (down < shoulders ? 1.0 : (1.0 - down) / max(1.0 - shoulders, 0.001));
		vec2 cell = floor(px);
		bool inside = all(greaterThanEqual(cell, vec2(0.0))) && all(lessThan(cell, size));
		if (!inside || texture(cutout, (cell + 0.5) / size).a < 0.5) {
			discard;
		}
	}
}
