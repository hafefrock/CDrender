// Gaya PlayStation 2 era horor (Silent Hill / Fatal Frame): pencahayaan per-piksel, tekstur prosedural
// yang lebih detail dari PS1 (aspal basah, bata, karat, kain), tanpa getaran vertex.
shader_type spatial;

uniform vec4 albedo : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform int pattern = 0; // 0 polos, 1 aspal basah, 2 dinding bata + jendela, 3 karat/kotor, 4 kain
uniform float rough = 0.7;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(5.2, 1.3);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 col = albedo.rgb;
	float r = rough;
	vec3 n = abs(wnrm);
	vec2 uv;
	if (n.y > max(n.x, n.z)) {
		uv = wpos.xz;
	} else if (n.x > n.z) {
		uv = wpos.zy;
	} else {
		uv = wpos.xy;
	}
	vec3 emi = emission_color.rgb * emission_energy;

	if (pattern == 1) {
		float puddle = smoothstep(0.52, 0.68, fbm(uv * 0.6 + 3.0));
		col *= 0.55 + 0.45 * fbm(uv * 14.0);
		col *= 1.0 - 0.35 * puddle;
		r = mix(0.9, 0.06, puddle);
	} else if (pattern == 2) {
		vec2 b = vec2(uv.x * 2.0 + step(1.0, mod(uv.y * 6.0, 2.0)) * 0.5, uv.y * 6.0);
		vec2 f = fract(b);
		float mortar = clamp(step(f.x, 0.06) + step(f.y, 0.1), 0.0, 1.0);
		col *= (0.65 + 0.35 * fbm(uv * 9.0)) * (1.0 - 0.45 * mortar);
		col *= 1.0 - 0.45 * smoothstep(0.5, 0.85, fbm(uv * vec2(1.2, 0.5) + 7.0));
		if (n.x > 0.5 && wpos.y > 1.8) {
			vec2 cell = vec2(floor(wpos.z / 2.4), floor((wpos.y - 1.0) / 2.8));
			vec2 g = vec2(fract(wpos.z / 2.4), fract((wpos.y - 1.0) / 2.8));
			float win = step(0.25, g.x) * step(g.x, 0.75) * step(0.25, g.y) * step(g.y, 0.75);
			float lit = step(0.93, h21(cell + floor(wpos.x)));
			col = mix(col, vec3(0.05, 0.06, 0.08), win);
			emi += vec3(0.9, 0.7, 0.4) * 0.3 * win * lit;
			r = mix(r, 0.1, win);
		}
		r = 0.9;
	} else if (pattern == 3) {
		float rust = smoothstep(0.5, 0.75, fbm(uv * 2.5));
		col *= 0.5 + 0.5 * fbm(uv * 6.0);
		col = mix(col, vec3(0.38, 0.19, 0.08), rust * 0.65);
		r = mix(0.35, 0.85, rust);
	} else if (pattern == 4) {
		col *= 0.7 + 0.3 * fbm(uv * 22.0);
		col *= 1.0 - 0.3 * smoothstep(0.55, 0.9, fbm(uv * 3.0));
		r = 0.9;
	}
	ALBEDO = col;
	ROUGHNESS = r;
	SPECULAR = 0.45;
	EMISSION = emi;
}
