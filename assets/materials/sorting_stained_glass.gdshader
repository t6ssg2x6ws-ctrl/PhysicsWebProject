shader_type spatial;
render_mode unshaded, cull_disabled;

void fragment() {
	float crown_edge = (1.0 - pow(1.0 - abs(UV.x * 2.0 - 1.0), 0.71)) * 0.235;
	if (UV.y < crown_edge) {
		discard;
	}
	float column = clamp(floor(UV.x * 3.0), 0.0, 2.0);
	vec2 pane = vec2(fract(UV.x * 3.0) * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	// Pointed arches and the dark lead between diamond-shaped panes.
	float arch_edge = 0.83 * (1.0 - pow(abs(pane.x), 1.15)) - 0.05;
	float tracery = smoothstep(0.012, 0.03, abs(pane.y - arch_edge));
	float frame = smoothstep(0.025, 0.06, 1.0 - abs(pane.x));
	vec2 diamond_grid = vec2(pane.x * 1.7 + pane.y * 4.6, pane.x * 1.7 - pane.y * 4.6);
	vec2 tile = floor(diamond_grid);
	vec2 edge = min(fract(diamond_grid), 1.0 - fract(diamond_grid));
	float lead = smoothstep(0.025, 0.058, min(edge.x, edge.y)) * tracery * frame;
	float variation = fract(sin(dot(tile + column, vec2(5.37, 37.91))) * 1846.77);
	vec3 honey = mix(vec3(0.53, 0.24, 0.055), vec3(0.83, 0.61, 0.31), variation);
	vec3 cream = mix(vec3(0.38, 0.26, 0.15), vec3(0.75, 0.70, 0.51), variation);
	float ornament = abs(pane.x) + abs(pane.y + 0.18) * 2.2;
	vec3 glass = mix(honey, cream, step(arch_edge, pane.y) * 0.73);
	glass = mix(glass, vec3(0.44, 0.65, 0.74), step(ornament, 0.54) * 0.74);
	glass *= 0.92 + sin(UV.x * 167.0 + cos(UV.y * 114.0)) * sin(UV.y * 151.0) * 0.08;
	ALBEDO = mix(vec3(0.084, 0.048, 0.028), glass, lead);
	EMISSION = glass * lead * 0.47;
}
