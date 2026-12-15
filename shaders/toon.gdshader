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

void fragment() {
	ALBEDO = albedo_color.rgb;
	EMISSION = emission_color.rgb * emission_energy;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION;
	float lit = smoothstep(threshold - softness, threshold + softness, ndl);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR / PI * lit;
	float rim = smoothstep(0.6, 0.72, 1.0 - dot(NORMAL, VIEW)) * smoothstep(0.05, 0.4, ndl);
	DIFFUSE_LIGHT += rim_color.rgb * LIGHT_COLOR / PI * rim * rim_strength;
}
