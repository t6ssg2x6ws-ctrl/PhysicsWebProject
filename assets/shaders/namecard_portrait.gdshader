shader_type canvas_item;
render_mode unshaded;

uniform vec4 cloth_color : source_color;

void fragment() {
	vec4 portrait = texture(TEXTURE, UV);
	portrait.a *= step(0.0, UV.y) * step(0.0, UV.x) * step(UV.x, 1.0) * step(UV.y, 1.0);
	vec2 center = (UV - vec2(0.51, 0.42)) * vec2(1.3, 1.0);
	float light = 1.0 - smoothstep(0.1, 0.71, length(center));
	vec2 threads = vec2(UV.x + UV.y, UV.x - UV.y) * 96.0;
	float weave = sin(threads.x * 6.28318) * sin(threads.y * 6.28318);
	vec3 cloth = cloth_color.rgb * (0.55 + 0.53 * light + 0.021 * weave);
	COLOR = vec4(mix(cloth, portrait.rgb, portrait.a), 1.0);
}
