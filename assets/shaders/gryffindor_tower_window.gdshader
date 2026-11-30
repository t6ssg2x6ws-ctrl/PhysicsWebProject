shader_type spatial;
render_mode unshaded, cull_disabled;

void fragment() {
	float crown_edge = (1.0 - pow(1.0 - abs(UV.x * 2.0 - 1.0), 0.72)) * 0.24;
	if (UV.y < crown_edge) {
		discard;
	}
	float column = clamp(floor(UV.x * 2.0), 0.0, 1.0);
	vec2 pane = vec2(fract(UV.x * 2.0) * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float arch_edge = 0.84 * (1.0 - pow(abs(pane.x), 1.15)) - 0.04;
	float tracery = smoothstep(0.012, 0.032, abs(pane.y - arch_edge));
	float frame = smoothstep(0.024, 0.058, 1.0 - abs(pane.x));

	vec2 diamond_grid = vec2(pane.x * 2.1 + pane.y * 5.2, pane.x * 2.1 - pane.y * 5.2);
	vec2 tile = floor(diamond_grid);
	vec2 edge = min(fract(diamond_grid), 1.0 - fract(diamond_grid));
	float lead = smoothstep(0.026, 0.056, min(edge.x, edge.y)) * tracery * frame;

	float variation = fract(sin(dot(tile + column * 3.1, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 night_sky = mix(vec3(0.07, 0.11, 0.24), vec3(0.14, 0.21, 0.39), 1.0 - UV.y * 0.7);
	night_sky *= 0.88 + variation * 0.24;

	// Soft moonlight halo near upper center-right of the window.
	float moon_dist = length((UV - vec2(0.64, 0.26)) * vec2(1.0, 1.45));
	float moon_disc = smoothstep(0.085, 0.055, moon_dist);
	float moon_halo = exp(-moon_dist * 6.5) * 0.45;
	night_sky += vec3(0.45, 0.56, 0.85) * moon_halo + vec3(0.75, 0.82, 0.96) * moon_disc * 0.55;

	// Subtle starlight specks in upper night panes.
	float star_seed = fract(sin(dot(floor(UV * vec2(44.0, 68.0)), vec2(27.1, 91.7))) * 9183.3);
	if (star_seed > 0.986 && UV.y < 0.62) {
		night_sky += vec3(0.65, 0.72, 0.95) * (0.65 + 0.35 * sin(TIME * 2.1 + star_seed * 40.0));
	}

	// Gryffindor crimson-and-gold diamond crest medallions inside each lancet.
	float crest_dist = abs(pane.x) * 1.15 + abs(pane.y - 0.12) * 1.9;
	float crest_outer = step(crest_dist, 0.44);
	float crest_inner = step(crest_dist, 0.24);
	vec3 ruby = mix(vec3(0.48, 0.08, 0.11), vec3(0.68, 0.14, 0.14), variation);
	vec3 amber = vec3(0.84, 0.58, 0.18);
	vec3 glass = mix(night_sky, ruby, crest_outer * 0.82);
	glass = mix(glass, amber, crest_inner * 0.88);
	glass = mix(glass, amber * 0.85, step(arch_edge, pane.y) * 0.42);

	ALBEDO = mix(vec3(0.055, 0.042, 0.036), glass, lead);
	EMISSION = glass * lead * 0.52;
}
