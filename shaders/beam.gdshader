// Berkas senter di kabut: kerucut "stipple" (piksel terang acak) yang jadi terlihat tembus pandang
// seperti debu di udara setelah di-blur oleh efek layar. Dirender di pass opaque supaya ikut
// tertangkap efek layar.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float density = 0.3;
uniform float amount = 1.0;
uniform float length_m = 12.0;

varying float v_t;

void vertex() {
	v_t = clamp((VERTEX.y + length_m * 0.5) / length_m, 0.0, 1.0);
}

void fragment() {
	ALBEDO = color.rgb;
	float edge = 0.35 + 0.65 * abs(dot(normalize(NORMAL), normalize(VIEW)));
	float d = density * amount * (1.0 - v_t * 0.85) * edge;
	float rnd = fract(sin(dot(FRAGCOORD.xy + floor(TIME * 24.0) * 7.0, vec2(127.1, 311.7))) * 43758.5453);
	ALPHA = step(rnd, d);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
