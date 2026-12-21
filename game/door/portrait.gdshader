// The portrait at the door (card #44): one image moved by effects, never frame
// by frame (docs/brainstorm.md, "Movimento a partir de uma imagem só").
//
// - Breathing: what is above the shoulders rises whole by `rise` pixels, and the
//   chest stretches from the shoulders down to the waist, which stays put. The
//   outline is the mask: only the figure is drawn, so nothing else moves.
// - Blinking: inside the eye box, the eyes-closed variant replaces the base. Only
//   the box, because the generator's edit moved the rest of the variant a little.
// - The eye that catches the lantern: a small shine on each eye point, in a light
//   tone and not the reserved red (decided by Matheus on 16/12), inside a rim
//   `shine_rim` pixels wide that the shine darkens in the eye box (card #77):
//   the point alone was 1 to 2 px of the screen through the gap, lost on the
//   lit skin, and the palette has no tone lighter than that skin. A glow over
//   the face, tried first, made the eye vanish.
// - The lantern: the figure is lit, with the pipeline's normal map for relief.
// - `fill`: the night's light outside, as emission, so a figure no lamp reaches
//   still shows through the gap; `flash` adds the lightning on top of it.
// - `gone`: whoever went in dissolves, pixel by pixel of the art (card #115).
// - No ambient light: the cabin's rises in the dark so the cabin stays in sight
//   (card #116), and the visitor would show more with the lantern out.
//
// The quad is the portrait plus `headroom` pixels on top, room for the head to
// rise. Pixel coordinates are counted from the top of the portrait, like the
// eye box of its PortraitDef. Coordinates are snapped to whole pixels, so the
// breath moves in steps of one pixel of the art, as pixel art would.
//
// Left out on purpose: rain and wind on the clothes (no card yet), a
// palette-aware tint (the final shader maps every color to the palette).
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;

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
// Width in pixels of art of the dark rim around the shine, and how much of the
// eye's color it takes away.
uniform float shine_rim = 1.5;
uniform float rim_darkness = 0.85;
uniform float fill = 0.35;
uniform float flash = 0.0;
// From 0 to 1, the share of the figure's pixels already dissolved: whoever went
// in goes pixel by pixel of the art, in the final shader's 4x4 Bayer order
// (card #115).
uniform float gone = 0.0;

const float BAYER[16] = {
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
};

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
	float open_shine = shine * (1.0 - step(0.5, eyes_shut));
	float glint = step(near, shine_radius) * open_shine;
	float rim = (in_eyes && near > shine_radius && near <= shine_radius + shine_rim) ? 1.0 : 0.0;
	color.rgb *= 1.0 - rim_darkness * rim * open_shine;
	ALBEDO = color.rgb;
	ivec2 at = ivec2(mod(cell, 4.0));
	ALPHA = (BAYER[at.y * 4 + at.x] + 0.5) / 16.0 < gone ? 0.0 : color.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL_MAP = texture(relief, uv).rgb;
	ROUGHNESS = 1.0;
	EMISSION = color.rgb * (fill + flash) + shine_color * glint;
}
