shader_type spatial;

uniform vec2 tile_scale = vec2(6.0, 2.5);

void fragment() {
	vec2 uv = UV * tile_scale;
	vec2 cell = fract(uv) - 0.5;
	vec2 half_shift = fract(uv + 0.5) - 0.5;

	float lozenge_a = abs(cell.x) * 1.15 + abs(cell.y);
	float lozenge_b = abs(half_shift.x) * 1.15 + abs(half_shift.y);
	float ring_a = smoothstep(0.025, 0.008, abs(lozenge_a - 0.38));
	float ring_b = smoothstep(0.022, 0.008, abs(lozenge_b - 0.26));
	float center_star = smoothstep(0.11, 0.06, abs(cell.x) + abs(cell.y) * 1.2);
	float outer_fill = smoothstep(0.40, 0.36, lozenge_a);

	float weave = sin(UV.x * tile_scale.x * 110.0) * sin(UV.y * tile_scale.y * 110.0) * 0.014;
	vec3 charcoal_deep = vec3(0.085, 0.072, 0.056);
	vec3 umber_mid = vec3(0.145, 0.118, 0.082);
	vec3 honey_gold = vec3(0.76, 0.56, 0.18);

	float thread_mask = clamp(max(ring_a, ring_b * 0.72) + center_star * 0.75, 0.0, 1.0);
	vec3 fabric = mix(charcoal_deep, umber_mid, outer_fill * 0.65) + weave;
	vec3 col = mix(fabric, honey_gold, thread_mask * 0.65);

	ALBEDO = col;
	METALLIC = thread_mask * 0.38;
	ROUGHNESS = mix(0.88, 0.46, thread_mask);
}
