// Efek layar penuh bergaya film anime senja:
// bloom (kilau), sinar matahari (god rays), lens flare, aberasi warna di tepi layar,
// color grading hangat-dingin, serta nuansa gambar tangan (getar 12 fps, arsiran, butiran kertas).
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, skip_vertex_transform;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec2 sun_uv = vec2(0.5, 0.4);
uniform float sun_vis = 0.0;
uniform vec3 sun_tint : source_color = vec3(1.0, 0.72, 0.48);
uniform float wobble_px = 1.2;
uniform float boil_fps = 12.0;
uniform float hatch_strength = 0.1;
uniform float grain = 0.045;
uniform float vignette = 0.28;
uniform float saturation = 1.1;
uniform float bloom_strength = 0.4;
uniform float bloom_threshold = 0.84;
uniform float ray_strength = 0.3;
uniform float flare_strength = 1.0;
uniform float ca_strength = 1.0;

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

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float frame = floor(TIME * boil_fps);

	// getaran halus seperti animasi gambar tangan
	vec2 wob = (vec2(vnoise(SCREEN_UV * 40.0 + frame * 1.7),
			vnoise(SCREEN_UV * 40.0 + 37.0 + frame * 1.3)) - 0.5) * 2.0 * px * wobble_px;
	vec2 uv = SCREEN_UV + wob;

	// aberasi warna (merah/biru bergeser di tepi layar)
	vec2 q = SCREEN_UV - 0.5;
	vec2 ca = q * dot(q, q) * ca_strength * 0.02;
	vec3 col;
	col.r = texture(screen_tex, uv + ca).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - ca).b;

	// bloom: ambil piksel terang di sekitar (2 lingkaran)
	vec3 bloom = vec3(0.0);
	float rot = hash(FRAGCOORD.xy) * 6.2832;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398 + rot;
		vec2 dir = vec2(cos(a), sin(a));
		vec3 c1 = texture(screen_tex, uv + dir * px * 7.0).rgb;
		vec3 c2 = texture(screen_tex, uv + dir * px * 18.0).rgb;
		bloom += max(c1 - bloom_threshold, 0.0) + max(c2 - bloom_threshold, 0.0) * 1.2;
	}
	col += bloom / 8.0 * bloom_strength * vec3(1.0, 0.88, 0.8);

	// sinar matahari: blur radial dari posisi matahari, hanya piksel terang
	if (sun_vis > 0.001) {
		vec2 dir = (sun_uv - SCREEN_UV) / 24.0 * 0.85;
		vec2 p = uv;
		float decay = 1.0;
		vec3 rays = vec3(0.0);
		for (int i = 0; i < 24; i++) {
			p += dir;
			vec3 c = texture(screen_tex, p).rgb;
			float b = smoothstep(0.82, 1.0, luma(c));
			rays += c * b * decay;
			decay *= 0.955;
		}
		col += rays / 24.0 * ray_strength * sun_vis * sun_tint * 1.6;

		// kilau besar + garis lensa horizontal + bayangan lensa
		vec2 a = vec2(aspect, 1.0);
		vec2 d = (SCREEN_UV - sun_uv) * a;
		float r = length(d);
		float visible = smoothstep(0.55, 0.85, luma(texture(screen_tex, clamp(sun_uv, vec2(0.01), vec2(0.99))).rgb));
		float f = sun_vis * flare_strength * mix(0.35, 1.0, visible);
		col += sun_tint * pow(clamp(1.0 - r * 0.8, 0.0, 1.0), 3.0) * 0.18 * f;
		col += vec3(0.45, 0.78, 1.0) * exp(-abs(d.y) * 60.0) * exp(-abs(d.x) * 1.5) * 0.16 * f;
		vec2 axis = (vec2(0.5) - sun_uv) * a;
		for (int i = 1; i <= 4; i++) {
			vec2 gp = sun_uv * a + axis * (float(i) * 0.55);
			float gd = length(SCREEN_UV * a - gp);
			float rad = 0.04 + 0.025 * float(i);
			vec3 tint = (i % 2 == 0) ? vec3(1.0, 0.55, 0.7) : vec3(0.45, 0.85, 1.0);
			col += tint * smoothstep(rad, rad * 0.55, gd) * 0.05 * f;
		}
	}

	// color grading: bayangan kebiruan, cahaya terang kehangatan, kontras lembut
	float l = luma(col);
	col = mix(col * vec3(0.88, 0.9, 1.14), col * vec3(1.1, 1.0, 0.88), smoothstep(0.2, 0.85, l));
	col = mix(vec3(l), col, saturation);
	col = clamp(col, 0.0, 1.6);
	vec3 curved = col * col * (3.0 - 2.0 * min(col, vec3(1.0)));
	col = mix(col, curved, 0.4) * 0.93;

	// arsiran di area gelap, butiran kertas, vignette
	float hatch = step(0.5, fract((FRAGCOORD.x + FRAGCOORD.y) * 0.14));
	col *= 1.0 - hatch * hatch_strength * smoothstep(0.45, 0.15, l);
	float g = vnoise(FRAGCOORD.xy * 0.9) * 0.6 + vnoise(FRAGCOORD.xy * 0.07) * 0.4;
	col *= 1.0 + (g - 0.5) * grain * 2.0;
	col *= 1.0 - vignette * dot(q, q) * 1.6;

	ALBEDO = col;
}
