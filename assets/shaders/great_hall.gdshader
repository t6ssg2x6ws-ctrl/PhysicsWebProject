shader_type canvas_item;

uniform vec4 stone_deep : source_color = vec4(0.05, 0.03, 0.02, 1.0);
uniform vec4 stone_warm : source_color = vec4(0.18, 0.09, 0.04, 1.0);
uniform vec4 candle_gold : source_color = vec4(0.92, 0.72, 0.28, 1.0);

void fragment() {
	vec2 uv = UV;
	float vignette = smoothstep(0.15, 0.95, length((uv - vec2(0.5, 0.42)) * vec2(1.15, 1.05)));
	vec3 col = mix(stone_warm.rgb, stone_deep.rgb, vignette);

	float grain = fract(sin(dot(uv * 420.0, vec2(12.9898, 78.233))) * 43758.5453);
	col += (grain - 0.5) * 0.035;

	float flicker = 0.82 + 0.18 * sin(TIME * 2.7) * sin(TIME * 4.9 + 1.3);
	float torch_l = exp(-length((uv - vec2(0.10, 0.06)) * vec2(2.8, 4.6)) * 3.6);
	float torch_r = exp(-length((uv - vec2(0.90, 0.06)) * vec2(2.8, 4.6)) * 3.6);
	float torch_c = exp(-length((uv - vec2(0.50, 0.02)) * vec2(1.6, 6.0)) * 4.2);
	col += candle_gold.rgb * (torch_l + torch_r + torch_c * 0.7) * 0.42 * flicker;

	COLOR = vec4(col, 1.0);
}
