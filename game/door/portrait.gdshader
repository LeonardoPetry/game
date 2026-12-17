// The portrait at the door (card #44): one image moved by effects, never frame
// by frame (docs/brainstorm.md, "Movimento a partir de uma imagem só").
//
// - Breathing: what is above the shoulders rises whole by `rise` pixels, and the
//   chest stretches from the shoulders down to the waist, which stays put. The
//   outline is the mask: only the figure is drawn, so nothing else moves.
// - Blinking: inside the eye box, the eyes-closed variant replaces the base. Only
//   the box, because the generator's edit moved the rest of the variant a little.
// - The eye that catches the lantern: a small shine on each eye point, in a light
//   tone and not the reserved red (decided by Matheus on 16/12), with a glow
//   that fades out to `shine_halo` pixels around it (card #77): the point alone
//   was 1 to 2 px of the screen through the gap, lost on the lit skin.
// - The lantern: the figure is lit, with the pipeline's normal map for relief.
// - `fill`: the night's light outside, as emission, so a figure no lamp reaches
//   still shows through the gap; `flash` adds the lightning on top of it.
//
// The quad is the portrait plus `headroom` pixels on top, room for the head to
// rise. Pixel coordinates are counted from the top of the portrait, like the
// eye box of its PortraitDef. Coordinates are snapped to whole pixels, so the
// breath moves in steps of one pixel of the art, as pixel art would.
//
// Left out on purpose: rain and wind on the clothes (no card yet), a
// palette-aware tint (the final shader maps every color to the palette).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D portrait : source_color, filter_nearest;
uniform sampler2D eyes_closed : source_color, filter_nearest;
uniform sampler2D relief : hint_normal, filter_nearest;
uniform vec2 size = vec2(1.0, 1.0);
uniform float headroom = 4.0;
uniform vec4 eye_rect = vec4(0.0);
// Left eye in xy, right eye in zw.
uniform vec4 eye_points = vec4(-10.0);
uniform float shoulders = 0.4;
uniform float rise = 0.0;
uniform float eyes_shut = 0.0;
uniform float shine = 0.0;
uniform vec3 shine_color : source_color = vec3(0.96, 0.9, 0.78);
uniform float shine_radius = 1.2;
// Pixels of art from the eye point where the glow ends, and its strength at
// the core's edge.
uniform float shine_halo = 5.0;
uniform float halo_strength = 0.6;
uniform float fill = 0.35;
uniform float flash = 0.0;

void fragment() {
	vec2 px = vec2(UV.x * size.x, UV.y * (size.y + headroom) - headroom);
	float down = clamp(px.y / size.y, 0.0, 1.0);
	float chest = clamp((1.0 - down) / max(1.0 - shoulders, 0.001), 0.0, 1.0);
	px.y += rise * (down < shoulders ? 1.0 : chest);
	vec2 cell = floor(px);
	vec2 uv = (cell + 0.5) / size;
	bool inside = all(greaterThanEqual(cell, vec2(0.0))) && all(lessThan(cell, size));
	vec4 color = inside ? texture(portrait, uv) : vec4(0.0);
	bool in_eyes = all(greaterThanEqual(cell, eye_rect.xy)) && all(lessThan(cell, eye_rect.xy + eye_rect.zw));
	if (in_eyes && eyes_shut > 0.5) {
		color.rgb = texture(eyes_closed, uv).rgb;
	}
	float near = min(distance(cell + 0.5, eye_points.xy), distance(cell + 0.5, eye_points.zw));
	float fade = 1.0 - clamp((near - shine_radius) / max(shine_halo - shine_radius, 0.001), 0.0, 1.0);
	float glint = max(step(near, shine_radius), halo_strength * fade * fade);
	glint *= shine * (1.0 - step(0.5, eyes_shut));
	ALBEDO = color.rgb;
	ALPHA = color.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL_MAP = texture(relief, uv).rgb;
	ROUGHNESS = 1.0;
	EMISSION = color.rgb * (fill + flash) + shine_color * glint;
}
