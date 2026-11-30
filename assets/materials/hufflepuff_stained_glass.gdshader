shader_type spatial;
render_mode unshaded, cull_disabled;

void fragment() {
	float crown_edge = (1.0 - pow(1.0 - abs(UV.x * 2.0 - 1.0), 0.72)) * 0.24;
	if (UV.y < crown_edge) {
		discard;
	}
	float column = clamp(floor(UV.x * 2.0), 0.0, 1.0);
	vec2 pane = vec2(fract(UV.x * 2.0) * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float arch_edge = 0.82 * (1.0 - pow(abs(pane.x), 1.15)) - 0.04;
	float tracery = smoothstep(0.014, 0.032, abs(pane.y - arch_edge));
	float frame = smoothstep(0.025, 0.06, 1.0 - abs(pane.x));

	vec2 diamond_grid = vec2(pane.x * 2.0 + pane.y * 4.6, pane.x * 2.0 - pane.y * 4.6);
	vec2 tile = floor(diamond_grid);
	vec2 edge = min(fract(diamond_grid), 1.0 - fract(diamond_grid));
	float lead = smoothstep(0.026, 0.06, min(edge.x, edge.y)) * tracery * frame;
	float variation = fract(sin(dot(tile + column * 3.1, vec2(12.9898, 78.233))) * 43758.5453);

	vec3 dusk_amber = mix(vec3(0.14, 0.10, 0.06), vec3(0.28, 0.20, 0.09), 1.0 - UV.y * 0.65);
	dusk_amber *= 0.86 + variation * 0.28;

	// Warm lantern-moon halo behind upper conservatory panes.
	float halo_dist = length((UV - vec2(0.50, 0.28)) * vec2(1.0, 1.4));
	float halo = exp(-halo_dist * 5.2) * 0.55;
	dusk_amber += vec3(0.88, 0.66, 0.26) * halo;

	// Hufflepuff honey-gold & sage diamond crest medallions in each lancet.
	float crest_dist = abs(pane.x) * 1.15 + abs(pane.y - 0.12) * 1.85;
	float crest_outer = step(crest_dist, 0.44);
	float crest_inner = step(crest_dist, 0.24);
	vec3 sage_glass = mix(vec3(0.18, 0.29, 0.14), vec3(0.26, 0.39, 0.18), variation);
	vec3 honey = mix(vec3(0.78, 0.56, 0.14), vec3(0.94, 0.72, 0.24), variation);

	vec3 glass = mix(dusk_amber, sage_glass, crest_outer * 0.78);
	glass = mix(glass, honey, crest_inner * 0.90);
	glass = mix(glass, honey * 0.88, step(arch_edge, pane.y) * 0.52);

	ALBEDO = mix(vec3(0.055, 0.045, 0.036), glass, lead);
	EMISSION = glass * lead * 0.62;
}
