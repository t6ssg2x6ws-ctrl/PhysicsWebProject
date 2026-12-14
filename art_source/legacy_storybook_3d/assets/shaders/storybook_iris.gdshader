shader_type spatial;
render_mode cull_disabled;

uniform vec4 iris_color : source_color;
uniform bool recolor = false;

void fragment() {
	vec3 painted = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		painted = mix(12.92 * painted, 1.055 * pow(painted, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), painted));
	}
	if (recolor) {
		float radius = UV.x * 2.0;
		float ring = smoothstep(0.47, 0.67, radius) * (1.0 - smoothstep(0.93, 1.04, radius));
		float detail = dot(painted, vec3(0.24, 0.64, 0.12));
		vec3 shade = iris_color.rgb * (0.42 + 1.6 * detail);
		painted = mix(painted, shade, ring);
	}
	ALBEDO = painted;
	ROUGHNESS = 0.34;
	SPECULAR = 0.19;
}
