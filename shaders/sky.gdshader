// Langit senja ala film anime: gradasi ungu -> magenta -> oranye,
// awan dua tingkat (cel-shaded) yang tepinya disinari matahari, dan piringan matahari.
shader_type sky;

uniform vec3 sun_dir = vec3(-0.42, 0.14, -0.9);
uniform vec3 top_color : source_color = vec3(0.14, 0.17, 0.46);
uniform vec3 high_color : source_color = vec3(0.36, 0.3, 0.7);
uniform vec3 mid_color : source_color = vec3(0.78, 0.36, 0.6);
uniform vec3 glow_color : source_color = vec3(1.0, 0.6, 0.3);
uniform vec3 far_color : source_color = vec3(0.78, 0.45, 0.62);
uniform float cloud_scale = 0.6;
uniform float cloud_drift = 0.008;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(7.1, 3.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 sd = normalize(sun_dir);
	float h = clamp(d.y, 0.0, 1.0);
	float s = max(dot(d, sd), 0.0);

	// seberapa searah dengan matahari (di bidang horizontal)
	vec2 dh = normalize(d.xz + vec2(0.0001));
	vec2 sh = normalize(sd.xz);
	float toward = pow(max(dot(dh, sh), 0.0), 2.0);

	vec3 horizon = mix(far_color, glow_color, toward);
	vec3 col = mix(horizon, mid_color, smoothstep(0.0, 0.22, h));
	col = mix(col, high_color, smoothstep(0.18, 0.55, h));
	col = mix(col, top_color, smoothstep(0.5, 1.0, h));

	// cahaya matahari: lingkaran lebar + inti + piringan
	col += glow_color * (pow(s, 6.0) * 0.28 + pow(s, 50.0) * 0.4);
	col += vec3(1.0, 0.93, 0.78) * smoothstep(0.9984, 0.9991, s) * 2.5;

	// awan
	if (d.y > 0.0) {
		vec2 uv = d.xz / (d.y + 0.14) * cloud_scale + vec2(TIME * cloud_drift, 0.0);
		float n = fbm(uv);
		vec2 toward_sun = normalize(sd.xz) * 0.09;
		float n2 = fbm(uv + toward_sun);
		float cover = smoothstep(0.5, 0.6, n);
		float lit = smoothstep(-0.015, 0.03, n - n2);
		vec3 lit_col = mix(vec3(1.0, 0.7, 0.62), vec3(1.0, 0.86, 0.66), pow(s, 2.0));
		vec3 shade_col = mix(vec3(0.5, 0.33, 0.66), high_color, smoothstep(0.2, 0.8, h));
		vec3 ccol = mix(shade_col, lit_col, lit);
		float fade = smoothstep(0.0, 0.12, d.y);
		col = mix(col, ccol, cover * fade);
	}

	COLOR = col;
}
