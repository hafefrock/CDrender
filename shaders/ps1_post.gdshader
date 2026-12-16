// Efek layar penuh ala PS1 + kaset VHS: resolusi 320x240 (piksel besar), warna 5-bit dengan dithering,
// garis pindai, getaran garis horizontal, pita tracking, noise, dan efek "static" TV.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, skip_vertex_transform;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 res = vec2(320.0, 240.0);
uniform float levels = 32.0;
uniform float noise_amt = 0.07;
uniform float glitch = 0.1;
uniform float static_amt = 0.0;
uniform float fade = 0.0;
uniform float vignette = 0.75;

float h11(float x) {
	return fract(sin(x * 91.3458) * 47453.5453);
}

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float tick = floor(TIME * 24.0);
	float row = floor(uv.y * res.y);

	// getaran garis horizontal + pita tracking yang bergerak turun
	float jit = (h21(vec2(row, tick)) - 0.5) * 2.0;
	float band_pos = fract(TIME * 0.17);
	float band = smoothstep(0.035, 0.0, abs(uv.y - band_pos));
	uv.x += jit * 0.0012 * (1.0 + glitch * 10.0) + band * 0.018 * (0.5 + glitch);

	// piksel besar 320x240
	vec2 cell = floor(uv * res);
	vec2 p = (cell + 0.5) / res;
	vec3 col;
	col.r = texture(screen_tex, p + vec2(1.2 / res.x, 0.0)).r;
	col.g = texture(screen_tex, p).g;
	col.b = texture(screen_tex, p - vec2(1.2 / res.x, 0.0)).b;

	// warna pudar kehijauan
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, 0.6) * vec3(0.92, 1.06, 0.96);

	// noise kaset
	col += (h21(cell + tick * 7.0) - 0.5) * noise_amt;

	// kuantisasi warna 5-bit dengan dithering Bayer
	col = floor(col * levels + bayer4(cell)) / levels;

	// garis pindai
	col *= 0.9 + 0.1 * step(0.5, fract(uv.y * res.y * 0.5));

	// static TV
	float st = h21(cell + tick * 13.0);
	col = mix(col, vec3(st * 0.95), static_amt);

	// vignette dan fade hitam
	vec2 q = SCREEN_UV - 0.5;
	col *= 1.0 - vignette * dot(q, q) * 1.8;
	col *= 1.0 - fade;

	ALBEDO = col;
}
