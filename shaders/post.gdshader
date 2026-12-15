// Efek layar penuh bergaya gambar tangan: seluruh gambar bergetar halus (12 fps),
// arsiran di area gelap, butiran kertas, dan vignette.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, skip_vertex_transform;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float wobble_px = 1.4;
uniform float boil_fps = 12.0;
uniform float hatch_strength = 0.14;
uniform float grain = 0.06;
uniform float vignette = 0.25;
uniform float saturation = 1.12;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float frame = floor(TIME * boil_fps);

	vec2 wob = (vec2(vnoise(SCREEN_UV * 40.0 + frame * 1.7),
			vnoise(SCREEN_UV * 40.0 + 37.0 + frame * 1.3)) - 0.5) * 2.0 * px * wobble_px;
	vec3 col = texture(screen_tex, SCREEN_UV + wob).rgb;

	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, saturation);

	float hatch = step(0.5, fract((FRAGCOORD.x + FRAGCOORD.y) * 0.14));
	col *= 1.0 - hatch * hatch_strength * smoothstep(0.5, 0.18, luma);

	float g = vnoise(FRAGCOORD.xy * 0.9) * 0.6 + vnoise(FRAGCOORD.xy * 0.07) * 0.4;
	col *= 1.0 + (g - 0.5) * grain * 2.0;

	vec2 q = SCREEN_UV - 0.5;
	col *= 1.0 - vignette * dot(q, q) * 1.6;

	ALBEDO = col;
}
