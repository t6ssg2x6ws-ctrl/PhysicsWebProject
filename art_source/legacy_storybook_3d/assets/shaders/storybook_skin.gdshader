shader_type spatial;

uniform vec3 tone_srgb = vec3(1.0);
uniform vec3 tone_linear = vec3(1.0);

void fragment() {
	vec3 skin = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		skin = mix(12.92 * skin, 1.055 * pow(skin, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), skin));
	}
	ALBEDO = skin * (OUTPUT_IS_SRGB ? tone_srgb : tone_linear);
	ROUGHNESS = 0.56;
	SPECULAR = 0.22;
}
