// Efek layar anime TV 90-an: film agak buram, warna cerah dengan hitam terangkat (matte), grain film,
// bintik debu, getar bingkai (gate weave), garis kecepatan, dan kilat putih.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, skip_vertex_transform;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float flash = 0.0;
uniform float speed_lines = 0.0;
uniform float fade_white = 0.0;
uniform float fade_black = 0.0;
uniform float grain = 0.05;
uniform float saturation = 1.18;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float tick = floor(TIME * 24.0);

	// getar bingkai film
	vec2 weave = (vec2(h21(vec2(tick, 1.0)), h21(vec2(tick, 2.0))) - 0.5) * px * 2.5;
	vec2 uv = SCREEN_UV + weave;

	// buram lembut + sedikit pergeseran warna
	vec3 col = texture(screen_tex, uv).rgb * 0.5;
	col += texture(screen_tex, uv + vec2(px.x, 0.0) * 1.3).rgb * 0.125;
	col += texture(screen_tex, uv - vec2(px.x, 0.0) * 1.3).rgb * 0.125;
	col += texture(screen_tex, uv + vec2(0.0, px.y) * 1.3).rgb * 0.125;
	col += texture(screen_tex, uv - vec2(0.0, px.y) * 1.3).rgb * 0.125;
	col.r = mix(col.r, texture(screen_tex, uv + vec2(px.x, 0.0) * 1.6).r, 0.5);
	col.b = mix(col.b, texture(screen_tex, uv - vec2(px.x, 0.0) * 1.6).b, 0.5);

	// warna cat cel: lebih jenuh, hitam sedikit terangkat
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	col = col * 0.93 + 0.045;

	// garis kecepatan
	vec2 q = (SCREEN_UV - 0.5) * vec2(aspect, 1.0);
	float r = length(q);
	float ang = atan(q.y, q.x);
	float cell = floor(ang * 60.0 / 6.2832 * 3.0);
	float rnd = h21(vec2(cell, floor(TIME * 12.0)));
	float line = step(0.52, rnd) * smoothstep(0.3, 0.55, r) * speed_lines;
	col = mix(col, vec3(1.0), line * 0.9);

	// grain, bintik debu, dan goresan vertikal
	col += (h21(FRAGCOORD.xy + tick * 19.0) - 0.5) * grain;
	float dust = step(0.9993, h21(floor(FRAGCOORD.xy / 3.0) + tick * 3.0));
	col = mix(col, vec3(h21(vec2(tick, 9.0)) > 0.5 ? 1.0 : 0.1), dust * 0.7);
	float scratch = step(0.985, h21(vec2(floor(FRAGCOORD.x / 2.0), tick))) * step(0.97, h21(vec2(tick, 5.0)));
	col = mix(col, vec3(1.0), scratch * 0.25);

	// kedip kecerahan film
	col *= 0.985 + 0.03 * h21(vec2(tick, 7.0));

	// vignette lembut
	col *= 1.0 - 0.25 * dot(q, q);

	col = mix(col, vec3(1.0), clamp(flash, 0.0, 1.0));
	col = mix(col, vec3(1.0), fade_white);
	col *= 1.0 - fade_black;
	ALBEDO = col;
}
