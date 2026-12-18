// Latar transformasi gadis penyihir: pusaran warna pastel, cincin cahaya berdenyut, dan bintang berkelip.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float intensity = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 hsv(float h, float s, float v) {
	vec3 k = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return v * mix(vec3(1.0), k, s);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float swirl = a / 6.2832 + r * 0.6 - TIME * 0.35;
	vec3 col = hsv(fract(swirl), 0.7, 1.0);
	col = mix(col, vec3(1.0, 0.95, 1.0), smoothstep(0.55, 0.0, r) * 0.5);
	float ring = smoothstep(0.04, 0.0, abs(fract(r * 3.0 - TIME * 0.8) - 0.5) - 0.42);
	col += ring * 0.35;
	vec2 g = floor((q + vec2(TIME * 0.05, 0.0)) * 14.0);
	float tw = step(0.965, hash(g)) * (0.5 + 0.5 * sin(TIME * 8.0 + hash(g + 3.0) * 6.28));
	col += tw;
	// warna dihitung dalam ruang sRGB, ubah ke linear supaya tidak pucat
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2)) * intensity;
}
