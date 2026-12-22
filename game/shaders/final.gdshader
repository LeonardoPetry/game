// Final shader of the world (card #40, docs/arquitetura.md section 9): turns the
// 480×270 world into the palette of the art guide, with ordered dithering, the
// red accent only where content is marked, paper grain and a vignette.
//
// Every output pixel is one of the palette tones. Grain and vignette change the
// brightness before the tone is picked, never after, so they cannot leave the
// palette. Everything is computed per world pixel (not per screen pixel), so the
// dither pattern stays on the 480×270 grid at any window scale.
//
// The tones come from the strips of card #39 (assets/graphics/palette/), sorted
// dark to light: a pixel is placed on that ramp by its brightness and dithered
// between the two tones around it. The palette has one hue (sepia), so brightness
// is all that tells two tones apart.
//
// Red is allowed only where accent_mask is set (the AccentMask viewport of
// game/world_view.gd). The mask allows red; the pixel's own colour decides: a
// marked pixel turns red only as it gets nearer the red tones than the base ones.
//
// Left out on purpose: the lantern, lightning and rain, which belong to the
// scenes that light the world (#42, #44).
shader_type canvas_item;

uniform sampler2D palette_base : filter_nearest;
uniform sampler2D palette_accent : filter_nearest;
uniform sampler2D accent_mask : filter_nearest;

// Side of the Bayer matrix: 2, 4 or 8. The defaults below were picked by eye
// by Leonardo and Matheus against the art of the Fair (card #40, 15/12).
uniform int dither_size : hint_range(2, 8) = 4;
// Amplitude of the grain, in brightness (0 to 1).
uniform float grain_strength : hint_range(0.0, 0.2) = 0.02;
// Changes the grain pattern; game/world_view.gd advances it when the grain moves.
uniform float grain_seed = 0.0;
// How much the corners darken (0 = no vignette).
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.35;

const int MAX_TONES = 32;

float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float bayer(ivec2 p, int size) {
	int bits = size >= 8 ? 3 : (size >= 4 ? 2 : 1);
	int n = 1 << bits;
	int x = p.x & (n - 1);
	int y = p.y & (n - 1);
	int xy = x ^ y;
	int v = 0;
	for (int b = 0; b < bits; b++) {
		v = (v << 2) | (((xy >> b) & 1) << 1) | ((y >> b) & 1);
	}
	return (float(v) + 0.5) / float(n * n);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Picks the tone of `ramp` for brightness `l`, dithered by `threshold`.
vec3 on_ramp(sampler2D ramp, float l, float threshold) {
	int count = min(textureSize(ramp, 0).x, MAX_TONES);
	vec3 low = texelFetch(ramp, ivec2(0, 0), 0).rgb;
	if (l <= luma(low)) {
		return low;
	}
	for (int i = 1; i < MAX_TONES; i++) {
		if (i >= count) {
			break;
		}
		vec3 high = texelFetch(ramp, ivec2(i, 0), 0).rgb;
		float lh = luma(high);
		if (l <= lh) {
			float ll = luma(low);
			float f = (l - ll) / max(lh - ll, 1e-5);
			return f > threshold ? high : low;
		}
		low = high;
	}
	return low;
}

float nearest_distance(sampler2D ramp, vec3 c) {
	int count = min(textureSize(ramp, 0).x, MAX_TONES);
	float best = 1e9;
	for (int i = 0; i < MAX_TONES; i++) {
		if (i >= count) {
			break;
		}
		vec3 d = texelFetch(ramp, ivec2(i, 0), 0).rgb - c;
		best = min(best, dot(d, d));
	}
	return best;
}

void fragment() {
	ivec2 world_size = textureSize(TEXTURE, 0);
	ivec2 px = clamp(ivec2(floor(UV * vec2(world_size))), ivec2(0), world_size - 1);
	vec3 c = texelFetch(TEXTURE, px, 0).rgb;
	// Pure blue is a cover (game/shaders/accent_cover.gdshader): something plain
	// stands in front of what is marked.
	vec4 mask = texelFetch(accent_mask, px, 0);
	bool marked = mask.a > 0.5 && !(mask.b > 0.9 && mask.r < 0.1 && mask.g < 0.1);
	float threshold = bayer(px, dither_size);
	// How much nearer the red tones are than the base ones: 0.5 halfway. The edge
	// of a red light is dithered like any other transition, instead of cut hard.
	float to_base = nearest_distance(palette_base, c);
	float redness = to_base / max(to_base + nearest_distance(palette_accent, c), 1e-6);
	bool red = marked && smoothstep(0.35, 0.65, redness) > threshold;

	vec2 centred = (vec2(px) + 0.5) / vec2(world_size) - 0.5;
	centred.x *= float(world_size.x) / float(world_size.y);
	float shade = 1.0 - vignette_strength * smoothstep(0.35, 1.0, length(centred) * 1.4);
	float grain = (hash(vec2(px) + grain_seed) - 0.5) * grain_strength;
	float l = luma(c) * shade + grain;

	COLOR = vec4(red ? on_ramp(palette_accent, l, threshold) : on_ramp(palette_base, l, threshold), 1.0);
}
