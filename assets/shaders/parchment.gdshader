shader_type canvas_item;

uniform vec4 parchment_light : source_color = vec4(0.93, 0.86, 0.68, 1.0);
uniform vec4 parchment_dark : source_color = vec4(0.72, 0.58, 0.38, 1.0);
uniform vec4 ink_stain : source_color = vec4(0.42, 0.28, 0.14, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float n = noise(uv * 18.0) * 0.55 + noise(uv * 46.0) * 0.30 + noise(uv * 110.0) * 0.15;
	vec3 col = mix(parchment_light.rgb, parchment_dark.rgb, n * 0.38);

	float stain_a = smoothstep(0.62, 0.22, length((uv - vec2(0.08, 0.18)) * vec2(1.8, 1.1)));
	float stain_b = smoothstep(0.55, 0.18, length((uv - vec2(0.92, 0.86)) * vec2(1.5, 1.3)));
	col = mix(col, ink_stain.rgb, (stain_a + stain_b) * 0.12);

	float edge = max(smoothstep(0.04, 0.0, uv.x), smoothstep(0.96, 1.0, uv.x));
	edge = max(edge, max(smoothstep(0.05, 0.0, uv.y), smoothstep(0.95, 1.0, uv.y)));
	col = mix(col, parchment_dark.rgb * 0.72, edge * 0.45);

	COLOR = vec4(col, 1.0);
}
