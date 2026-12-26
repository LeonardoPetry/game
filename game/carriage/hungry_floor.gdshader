shader_type spatial;

// A split across the existing planks. Coordinates in metres from the floor centre.
uniform sampler2D boards : source_color, repeat_enable, filter_linear_mipmap;
uniform float opening = 0.0;
uniform float reach = 0.0;
varying vec2 floor_at;
varying vec2 wood_uv;

void vertex() {
	floor_at = VERTEX.xz;
	wood_uv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 0.5 + vec2(0.5);
}

void fragment() {
	float x = floor_at.x;
	float z = floor_at.y - 0.46 * reach;
	float half_length = 0.32 + 0.32 * reach;
	float span = max(0.0, 1.0 - pow(abs(x) / half_length, 2.0));
	float tear = sin(x * 39.0) * 0.012 + sin(x * 112.0) * 0.005;
	float curve = z - tear - reach * span * 0.085;
	float gap = span * opening * (0.06 + reach * 0.10);
	float edge = abs(curve) - gap;
	float lift = (1.0 - smoothstep(0.0, 0.08, abs(edge))) * span * opening;
	vec2 offset = vec2(0.0, sign(curve) * gap * 0.5);
	vec3 grain = texture(boards, wood_uv - offset).rgb;
	vec3 cut = grain * vec3(1.7, 1.05, 0.55) + vec3(0.025, 0.008, 0.0);
	vec3 hollow = vec3(0.018, 0.002, 0.001) * exp(min(edge, 0.0) * 45.0);
	ALBEDO = mix(hollow, mix(grain, cut, lift), smoothstep(-0.008, 0.0, edge));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 0.0, -sign(curve) * lift, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
