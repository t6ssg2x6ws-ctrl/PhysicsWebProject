shader_type canvas_item;
render_mode unshaded;

uniform sampler2D lobby_screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float radius_px = 3.8;

void fragment() {
	vec2 step_uv = 0.5 * radius_px * SCREEN_PIXEL_SIZE;
	const float weights[5] = {1.0, 4.0, 6.0, 4.0, 1.0};
	vec3 room = vec3(0.0);
	for (int y = 0; y < 5; y++) {
		for (int x = 0; x < 5; x++) {
			vec2 sample_uv = SCREEN_UV + vec2(float(x - 2), float(y - 2)) * step_uv;
			room += texture(lobby_screen, sample_uv).rgb * weights[x] * weights[y];
		}
	}
	COLOR = vec4(room / 256.0, 1.0);
}
