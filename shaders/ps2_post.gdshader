// Efek layar ala game horor PS2: sedikit blur (upscale), bloom pada lampu, interlace halus,
// film grain tebal, warna pudar dingin, vignette, dan efek "static" TV/radio.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, skip_vertex_transform;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float glitch = 0.0;
uniform float static_amt = 0.0;
uniform float fade = 0.0;
uniform float grain = 0.1;
uniform float bloom_strength = 0.6;
uniform float bloom_threshold = 0.72;
uniform float saturation = 0.55;
uniform float vignette = 0.7;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x),
			mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float tick = floor(TIME * 24.0);
	vec2 uv = SCREEN_UV;

	// interlace: setengah baris bergeser tipis tiap frame, plus glitch saat radio berderak
	float field = mod(tick, 2.0);
	uv.y += (field - 0.5) * px.y * 0.5;
	float row = floor(uv.y * VIEWPORT_SIZE.y * 0.5);
	uv.x += (h21(vec2(row, tick)) - 0.5) * px.x * 6.0 * glitch;

	// blur lembut (upscale)
	vec3 col = texture(screen_tex, uv).rgb * 0.4;
	col += texture(screen_tex, uv + vec2(px.x, 0.0) * 1.2).rgb * 0.15;
	col += texture(screen_tex, uv - vec2(px.x, 0.0) * 1.2).rgb * 0.15;
	col += texture(screen_tex, uv + vec2(0.0, px.y) * 1.2).rgb * 0.15;
	col += texture(screen_tex, uv - vec2(0.0, px.y) * 1.2).rgb * 0.15;

	// bloom di sekitar sumber cahaya
	vec3 bloom = vec3(0.0);
	float rot = h21(FRAGCOORD.xy) * 6.2832;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398 + rot;
		vec2 d = vec2(cos(a), sin(a));
		vec3 c1 = texture(screen_tex, uv + d * px * 9.0).rgb;
		vec3 c2 = texture(screen_tex, uv + d * px * 24.0).rgb;
		bloom += max(c1 - bloom_threshold, 0.0) + max(c2 - bloom_threshold, 0.0) * 1.3;
	}
	col += bloom / 8.0 * bloom_strength * vec3(1.0, 0.9, 0.78);

	// warna: pudar, bayangan dingin kebiruan, cahaya terang kekuningan
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	col = mix(col * vec3(0.85, 0.95, 1.1), col * vec3(1.08, 1.0, 0.88), smoothstep(0.15, 0.7, l));
	col = max(col - 0.012, 0.0);
	col = pow(col, vec3(1.08));

	// film grain
	float g = h21(FRAGCOORD.xy + tick * 17.0) - 0.5;
	float g2 = h21(floor(FRAGCOORD.xy * 0.5) + tick * 5.0) - 0.5;
	col += (g * 0.7 + g2 * 0.5) * grain * (0.4 + (1.0 - l));

	// kotoran lensa: bercak gelap tipis yang melayang pelan
	float dirt = smoothstep(0.55, 0.9, vnoise(SCREEN_UV * 4.0 + vec2(TIME * 0.02, 0.0)));
	col *= 1.0 - dirt * 0.12;

	// static TV
	float st = h21(floor(FRAGCOORD.xy / 2.0) + tick * 13.0);
	col = mix(col, vec3(st * 0.9), static_amt);

	vec2 q = SCREEN_UV - 0.5;
	col *= 1.0 - vignette * dot(q, q) * 1.9;
	col *= 1.0 - fade;
	ALBEDO = col;
}
