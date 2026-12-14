shader_type spatial;

uniform sampler2D strand_detail : filter_linear_mipmap, repeat_enable;
uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 hair_color : source_color;
uniform bool use_detail = false;
uniform bool recolor = false;

void fragment() {
	vec3 original = base_color.rgb;
	if (use_detail) {
		vec3 strands = texture(strand_detail, UV).rgb;
		if (OUTPUT_IS_SRGB) {
			strands = mix(12.92 * strands, 1.055 * pow(strands, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), strands));
		}
		original *= strands;
	}
	float value = dot(original, vec3(0.30, 0.59, 0.11));
	ALBEDO = recolor ? hair_color.rgb * (0.72 + 0.95 * value) : original;
	ROUGHNESS = 0.51;
	SPECULAR = 0.29;
}
