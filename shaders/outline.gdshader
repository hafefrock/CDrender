// Garis tepi "inverted hull": mesh digelembungkan lalu hanya sisi belakangnya digambar.
// Lebarnya dikali jarak kamera supaya tebal garis di layar selalu sama.
shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 outline_color : source_color = vec4(0.14, 0.09, 0.2, 1.0);
uniform float outline_width = 0.0026;
uniform bool box_mode = false; // true: mesh kotak (normal keras) dikembangkan lewat tanda posisi vertex

void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec3 dir = box_mode ? sign(VERTEX) : NORMAL;
	VERTEX += dir * outline_width * d;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
