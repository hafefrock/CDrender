// Cel-shading ala anime: terang/gelap dua tingkat + cahaya tepi (rim light).
// Warna bayangan datang dari cahaya ambient (dibuat ungu-biru di Environment).
shader_type spatial;
render_mode specular_disabled;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float threshold = 0.3;
uniform float softness = 0.035;
uniform vec4 rim_color : source_color = vec4(1.0, 0.85, 0.7, 1.0);
uniform float rim_strength = 0.35;

// Jendela gedung otomatis (opsional): isi window_grid = jumlah kolom, baris.
// Hanya muncul di sisi depan (+Z) mesh kotak.
uniform vec2 window_grid = vec2(0.0);
uniform vec3 window_dark : source_color = vec3(0.35, 0.4, 0.6);
uniform vec3 window_lit : source_color = vec3(1.0, 0.82, 0.5);
uniform float window_lit_ratio = 0.22;

varying vec3 v_nrm;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	v_nrm = NORMAL;
}

void fragment() {
	vec3 alb = albedo_color.rgb;
	vec3 emi = emission_color.rgb * emission_energy;
	if (window_grid.x > 0.0 && v_nrm.z > 0.5) {
		vec2 g = UV * window_grid;
		vec2 cell = floor(g);
		vec2 f = fract(g);
		float w = step(0.22, f.x) * step(f.x, 0.78) * step(0.28, f.y) * step(f.y, 0.72);
		float lit = step(1.0 - window_lit_ratio, hash21(cell));
		alb = mix(alb, mix(window_dark, window_lit, lit), w);
		emi += window_lit * lit * w * 0.9;
	}
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION;
	float lit = smoothstep(threshold - softness, threshold + softness, ndl);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR / PI * lit;
	float rim = smoothstep(0.6, 0.72, 1.0 - dot(NORMAL, VIEW)) * smoothstep(0.05, 0.4, ndl);
	DIFFUSE_LIGHT += rim_color.rgb * LIGHT_COLOR / PI * rim * rim_strength;
}
