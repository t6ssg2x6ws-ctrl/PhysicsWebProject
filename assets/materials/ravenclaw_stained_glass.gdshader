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
	vec2 diamond_grid = vec2(pane.x * 1.9 + pane.y * 4.4, pane.x * 1.9 - pane.y * 4.4);
	vec2 tile = floor(diamond_grid);
	vec2 edge = min(fract(diamond_grid), 1.0 - fract(diamond_grid));
	float lead = smoothstep(0.026, 0.06, min(edge.x, edge.y)) * tracery * frame;
	float variation = fract(sin(dot(tile + column * 3.1, vec2(7.13, 41.73))) * 2419.37);

	vec3 midnight = mix(vec3(0.06, 0.14, 0.38), vec3(0.16, 0.38, 0.72), variation);
	vec3 upper_sky = mix(vec3(0.12, 0.24, 0.52), vec3(0.28, 0.56, 0.86), variation);
	float star_dist = length((pane - vec2(0.0, 0.22)) * vec2(1.0, 1.35));
	float star_diamond = abs(pane.x) + abs(pane.y - 0.22) * 1.5;
	vec3 glass = mix(midnight, upper_sky, step(arch_edge, pane.y) * 0.78);
	// Warm bronze-gold celestial starlight inset in the upper arch.
	float gold_halo = smoothstep(0.42, 0.18, star_dist) * step(0.18, star_diamond);
	glass = mix(glass, vec3(0.84, 0.64, 0.28), step(star_diamond, 0.22) * 0.88);
	glass += vec3(0.16, 0.28, 0.45) * gold_halo;
	glass *= 0.9 + sin(UV.x * 150.0 + cos(UV.y * 105.0)) * sin(UV.y * 140.0) * 0.09;

	ALBEDO = mix(vec3(0.05, 0.055, 0.075), glass, lead);
	EMISSION = glass * lead * 0.58;
}
