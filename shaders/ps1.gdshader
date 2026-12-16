// Gaya PlayStation 1: vertex "bergetar" (snap ke grid 320x240), pencahayaan per-vertex (Gouraud),
// dan tekstur piksel kasar yang dibuat dari posisi dunia (tanpa file gambar).
shader_type spatial;
render_mode vertex_lighting, specular_disabled;

uniform vec4 albedo : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform int pattern = 0; // 0 polos, 1 ubin lantai, 2 dinding rumah sakit, 3 kotor/noda
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform vec2 snap_res = vec2(160.0, 120.0);
uniform float tex_res = 6.0;

varying vec3 wpos;
varying vec3 wnrm;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 ndc = clip.xy / clip.w;
	ndc = floor(ndc * snap_res + 0.5) / snap_res;
	clip.xy = ndc * clip.w;
	POSITION = clip;
}

void fragment() {
	vec3 col = albedo.rgb;
	vec3 n = abs(wnrm);
	vec2 uv;
	if (n.y > max(n.x, n.z)) {
		uv = wpos.xz;
	} else if (n.x > n.z) {
		uv = wpos.zy;
	} else {
		uv = wpos.xy;
	}
	vec2 texel = floor(uv * tex_res);
	float grain = (h21(texel) - 0.5) * 0.2;

	if (pattern == 1) {
		vec2 f = fract(uv);
		float line = clamp(step(f.x, 0.05) + step(f.y, 0.05), 0.0, 1.0);
		float chk = mod(floor(uv.x) + floor(uv.y), 2.0);
		col *= mix(0.8, 1.0, chk);
		col *= 1.0 - 0.45 * line;
		col *= 0.75 + 0.25 * h21(floor(uv * 1.5));
	} else if (pattern == 2) {
		float low = step(wpos.y, 1.1);
		col = mix(col, col * vec3(0.5, 0.78, 0.62), low);
		float rail = step(abs(wpos.y - 1.1), 0.05);
		col *= 1.0 - 0.5 * rail;
		float seam = step(fract(uv.x / 1.5), 0.02);
		col *= 1.0 - 0.3 * seam;
		col *= 0.7 + 0.3 * h21(floor(uv * 1.2));
	} else if (pattern == 3) {
		col *= 0.65 + 0.35 * h21(floor(uv * 2.0));
	}
	col *= 1.0 + grain;
	ALBEDO = col;
	EMISSION = emission_color.rgb * emission_energy;
	ROUGHNESS = 1.0;
}
