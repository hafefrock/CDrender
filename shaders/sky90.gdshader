// Langit anime TV 90-an: gradasi biru cerah, awan putih bertepi tegas (cel) dengan bayangan biru muda.
shader_type sky;

uniform vec3 sun_dir = vec3(0.34, 0.77, 0.64);
uniform vec3 top_color : source_color = vec3(0.2, 0.5, 0.95);
uniform vec3 mid_color : source_color = vec3(0.45, 0.75, 1.0);
uniform vec3 horizon_color : source_color = vec3(0.86, 0.95, 1.0);
uniform vec3 cloud_lit : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shade : source_color = vec3(0.72, 0.82, 0.95);
uniform float cloud_scale = 0.5;
uniform float cloud_drift = 0.01;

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
	float h = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon_color, mid_color, smoothstep(0.0, 0.3, h));
	col = mix(col, top_color, smoothstep(0.25, 0.9, h));

	if (d.y > 0.0) {
		vec2 uv = d.xz / (d.y + 0.2) * cloud_scale + vec2(TIME * cloud_drift, 0.0);
		float n = fbm(uv);
		float n2 = fbm(uv + normalize(sun_dir.xz) * 0.08);
		float cover = smoothstep(0.52, 0.55, n);
		float lit = smoothstep(-0.01, 0.015, n - n2);
		vec3 ccol = mix(cloud_shade, cloud_lit, lit);
		col = mix(col, ccol, cover * smoothstep(0.0, 0.1, d.y));
	}
	COLOR = col;
}
