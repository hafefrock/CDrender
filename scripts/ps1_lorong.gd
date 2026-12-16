extends Node3D
## "Lorong Terakhir" - horor bergaya PlayStation 1 + kaset VHS, 15 detik.
## Kamera tetap ala game survival-horror lama. Ada efek suara yang dibuat lewat kode.
##
##   0-4.2 dtk   Kamera sudut atap: pria berjalan di lorong. Lampu berkedip, sosok muncul di ujung.
##   4.2-8 dtk   Kamera mengikuti dari belakang; sosok makin dekat tiap lampu berkedip.
##   8-11 dtk    Dari balik bahu: pria mundur, sosok bertopeng menjulang.
##   11-12.8 dtk Close-up samping wajahnya yang ketakutan.
##   12.8-15 dtk Sosok tepat di depannya, lampu mati, layar jadi static.

const DURATION := 15.0
const MIX := 22050.0
const MAN_X := 0.3
const OFFS := [
	[0.9, 0.95], [2.2, 2.5], [4.6, 4.8], [6.2, 6.45], [7.4, 7.65],
	[8.8, 9.0], [10.4, 10.6], [12.6, 12.85], [13.4, 99.0],
]

var t := 0.0
var shader: Shader
var cam: Camera3D
var post_mat: ShaderMaterial
var lamps: Array[OmniLight3D] = []
var lamp_mats: Array[ShaderMaterial] = []
var red_light: OmniLight3D

var man: Node3D
var man_head: Node3D
var man_leg_l: Node3D
var man_leg_r: Node3D
var man_arm_l: Node3D
var man_arm_r: Node3D
var man_eyes: Array[MeshInstance3D] = []
var man_mouth: MeshInstance3D

var thing: Node3D
var thing_head: Node3D
var thing_arm_l: Node3D
var thing_arm_r: Node3D

var label_time: Label3D
var audio_pb: AudioStreamGeneratorPlayback


func _ready() -> void:
	# Untuk uji: godot ... -- story=ps1_lorong start=5.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("start="):
			t = float(a.substr(6))
	shader = load("res://shaders/ps1.gdshader")
	_build_environment()
	_build_corridor()
	_build_man()
	_build_thing()
	_build_camera()
	_build_audio()
	_update(t)


func _process(delta: float) -> void:
	var t0 := t
	t += delta
	_update(t)
	_push_audio(t0, delta)
	if t >= DURATION:
		get_tree().quit()


# ---------------------------------------------------------------- helper

func _mat(color: Color, pattern := 0, emit := 0.0, emit_color := Color.BLACK) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("pattern", pattern)
	m.set_shader_parameter("emission_color", emit_color)
	m.set_shader_parameter("emission_energy", emit)
	return m


func _add(parent: Node, mesh: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _box(parent: Node, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	# banyak subdivisi supaya pencahayaan per-vertex terlihat benar (seperti game PS1)
	b.subdivide_width = clampi(int(size.x), 0, 20)
	b.subdivide_height = clampi(int(size.y), 0, 20)
	b.subdivide_depth = clampi(int(size.z), 0, 20)
	return _add(parent, b, pos, m)


func _sphere(parent: Node, radius: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 8
	s.rings = 4
	return _add(parent, s, pos, m)


func _capsule(parent: Node, radius: float, height: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	c.radial_segments = 6
	c.rings = 2
	return _add(parent, c, pos, m)


func _lights_on(tt: float) -> bool:
	for w in OFFS:
		if tt >= w[0] and tt < w[1]:
			return false
	return true


func _thing_z(tt: float) -> float:
	if tt < 2.35:
		return 999.0
	if tt < 4.7:
		return -9.2
	if tt < 6.325:
		return -7.6
	if tt < 7.525:
		return -5.9
	if tt < 8.9:
		return -4.7
	if tt < 10.5:
		return -3.9
	if tt < 12.725:
		return -3.3
	return -2.95


func _man_z(tt: float) -> float:
	var z := 6.0 - 9.2 * clampf((tt - 0.4) / 5.6, 0.0, 1.0)
	return z + 0.8 * smoothstep(8.8, 10.8, tt)


# ---------------------------------------------------------------- dunia

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.13, 0.17, 0.17)
	env.ambient_light_energy = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.05, 0.045)
	env.fog_density = 0.045
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _build_corridor() -> void:
	var floor_m := _mat(Color(0.55, 0.58, 0.52), 1)
	var wall_m := _mat(Color(0.78, 0.76, 0.62), 2)
	var ceil_m := _mat(Color(0.5, 0.5, 0.46), 3)
	var door_m := _mat(Color(0.3, 0.2, 0.14), 3)
	var plate_m := _mat(Color(0.8, 0.8, 0.7), 0)

	_box(self, Vector3(3.6, 0.2, 18.4), Vector3(0, -0.1, -0.9), floor_m)
	_box(self, Vector3(0.2, 3.2, 18.4), Vector3(-1.7, 1.5, -0.9), wall_m)
	_box(self, Vector3(0.2, 3.2, 18.4), Vector3(1.7, 1.5, -0.9), wall_m)
	_box(self, Vector3(3.6, 0.2, 18.4), Vector3(0, 3.1, -0.9), ceil_m)
	_box(self, Vector3(3.6, 3.2, 0.2), Vector3(0, 1.5, -10.1), wall_m)
	_box(self, Vector3(3.6, 3.2, 0.2), Vector3(0, 1.5, 8.4), wall_m)

	# pintu ujung lorong + tanda keluar
	_box(self, Vector3(1.2, 2.2, 0.12), Vector3(0, 1.1, -9.95), door_m)
	_box(self, Vector3(0.2, 2.3, 0.14), Vector3(-0.7, 1.15, -9.95), _mat(Color(0.2, 0.2, 0.2)))
	_box(self, Vector3(0.2, 2.3, 0.14), Vector3(0.7, 1.15, -9.95), _mat(Color(0.2, 0.2, 0.2)))
	_box(self, Vector3(0.5, 0.18, 0.06), Vector3(0, 2.7, -9.95), _mat(Color(0.1, 0.5, 0.2), 0, 1.4, Color(0.2, 1.0, 0.4)))

	# pintu-pintu samping
	for z in [3.0, -1.0, -6.0]:
		_box(self, Vector3(0.08, 2.1, 0.95), Vector3(-1.58, 1.05, z), door_m)
		_box(self, Vector3(0.05, 0.16, 0.26), Vector3(-1.54, 1.7, z), plate_m)
	for z in [5.0, 1.0, -3.0, -7.5]:
		_box(self, Vector3(0.08, 2.1, 0.95), Vector3(1.58, 1.05, z), door_m)
		_box(self, Vector3(0.05, 0.16, 0.26), Vector3(1.54, 1.7, z), plate_m)

	# lampu neon di langit-langit
	for z in [5.5, 1.5, -2.5, -6.5]:
		var lm := _mat(Color(0.9, 1.0, 0.9), 0, 1.5, Color(0.85, 1.0, 0.85))
		_box(self, Vector3(0.3, 0.06, 1.0), Vector3(0, 2.97, z), lm)
		lamp_mats.append(lm)
		var l := OmniLight3D.new()
		l.position = Vector3(0, 2.6, z)
		l.light_color = Color(0.8, 1.0, 0.85)
		l.omni_range = 7.5
		l.light_energy = 1.6
		add_child(l)
		lamps.append(l)

	# lampu darurat merah dekat pintu
	red_light = OmniLight3D.new()
	red_light.position = Vector3(0, 2.4, -9.2)
	red_light.light_color = Color(1.0, 0.15, 0.1)
	red_light.omni_range = 5.0
	red_light.light_energy = 0.9
	add_child(red_light)


# ---------------------------------------------------------------- karakter

func _build_man() -> void:
	var jacket := _mat(Color(0.3, 0.36, 0.26))
	var pants := _mat(Color(0.16, 0.17, 0.24))
	var skin := _mat(Color(0.82, 0.64, 0.52))
	var hair := _mat(Color(0.1, 0.08, 0.07))
	var black := _mat(Color(0.02, 0.02, 0.02))
	var shoe := _mat(Color(0.08, 0.07, 0.07))

	man = Node3D.new()
	add_child(man)
	_box(man, Vector3(0.46, 0.62, 0.26), Vector3(0, 1.21, 0), jacket)

	man_head = Node3D.new()
	man_head.position = Vector3(0, 1.62, 0)
	man.add_child(man_head)
	_sphere(man_head, 0.15, Vector3(0, 0.1, 0), skin)
	_box(man_head, Vector3(0.3, 0.1, 0.3), Vector3(0, 0.22, 0.02), hair)
	for sx in [-1.0, 1.0]:
		var e := _box(man_head, Vector3(0.035, 0.035, 0.02), Vector3(0.055 * sx, 0.12, -0.145), black)
		man_eyes.append(e)
	man_mouth = _box(man_head, Vector3(0.07, 0.015, 0.02), Vector3(0, 0.04, -0.145), black)

	man_arm_l = _make_man_arm(-1.0, jacket, skin)
	man_arm_r = _make_man_arm(1.0, jacket, skin)
	man_leg_l = _make_man_leg(-1.0, pants, shoe)
	man_leg_r = _make_man_leg(1.0, pants, shoe)


func _make_man_arm(sx: float, jacket: Material, skin: Material) -> Node3D:
	var arm := Node3D.new()
	arm.position = Vector3(0.3 * sx, 1.45, 0)
	man.add_child(arm)
	_box(arm, Vector3(0.1, 0.5, 0.1), Vector3(0, -0.25, 0), jacket)
	_box(arm, Vector3(0.09, 0.09, 0.09), Vector3(0, -0.55, 0), skin)
	return arm


func _make_man_leg(sx: float, pants: Material, shoe: Material) -> Node3D:
	var leg := Node3D.new()
	leg.position = Vector3(0.12 * sx, 0.9, 0)
	man.add_child(leg)
	_box(leg, Vector3(0.16, 0.85, 0.16), Vector3(0, -0.43, 0), pants)
	_box(leg, Vector3(0.17, 0.08, 0.26), Vector3(0, -0.86, -0.04), shoe)
	return leg


func _build_thing() -> void:
	var dark := _mat(Color(0.05, 0.05, 0.07))
	var mask := _mat(Color(0.88, 0.88, 0.82), 0, 0.25, Color(0.8, 0.8, 0.75))
	var black := _mat(Color(0.0, 0.0, 0.0))

	thing = Node3D.new()
	thing.rotation.y = PI # menghadap +Z (ke arah pria)
	add_child(thing)
	for sx in [-1.0, 1.0]:
		_capsule(thing, 0.05, 1.3, Vector3(0.1 * sx, 0.65, 0), dark)
	_capsule(thing, 0.15, 0.95, Vector3(0, 1.6, 0), dark)

	thing_head = Node3D.new()
	thing_head.position = Vector3(0, 2.4, 0)
	thing.add_child(thing_head)
	_capsule(thing_head, 0.04, 0.4, Vector3(0, -0.22, 0), dark)
	var skull := _sphere(thing_head, 0.17, Vector3.ZERO, dark)
	skull.scale = Vector3(0.85, 1.2, 0.9)
	var face := _sphere(thing_head, 0.155, Vector3(0, 0.0, -0.1), mask)
	face.scale = Vector3(0.9, 1.15, 0.5)
	for sx in [-1.0, 1.0]:
		_box(thing_head, Vector3(0.05, 0.08, 0.03), Vector3(0.055 * sx, 0.06, -0.165), black)
	_box(thing_head, Vector3(0.12, 0.018, 0.03), Vector3(0, -0.1, -0.165), black)

	thing_arm_l = _make_thing_arm(-1.0, dark)
	thing_arm_r = _make_thing_arm(1.0, dark)


func _make_thing_arm(sx: float, m: Material) -> Node3D:
	var arm := Node3D.new()
	arm.position = Vector3(0.22 * sx, 2.05, 0)
	thing.add_child(arm)
	_capsule(arm, 0.04, 1.5, Vector3(0, -0.75, 0), m)
	for i in range(3):
		_box(arm, Vector3(0.02, 0.2, 0.02), Vector3((i - 1) * 0.035, -1.55, 0), m)
	return arm


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	cam.make_current()

	# teks ala kaset VHS (dirender di 3D supaya ikut menjadi piksel besar)
	var l1 := Label3D.new()
	l1.text = "PLAY >"
	l1.font_size = 40
	l1.pixel_size = 0.0021
	l1.shaded = false
	l1.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l1.modulate = Color(0.85, 1.0, 0.85)
	l1.outline_size = 8
	l1.outline_modulate = Color(0, 0, 0)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l1.position = Vector3(-0.7, 0.5, -1.0)
	cam.add_child(l1)

	label_time = Label3D.new()
	label_time.font_size = 40
	label_time.pixel_size = 0.0021
	label_time.shaded = false
	label_time.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label_time.modulate = Color(0.85, 1.0, 0.85)
	label_time.outline_size = 8
	label_time.outline_modulate = Color(0, 0, 0)
	label_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label_time.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label_time.position = Vector3(0.7, -0.5, -1.0)
	cam.add_child(label_time)

	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var post := MeshInstance3D.new()
	post.mesh = q
	post.extra_cull_margin = 16384.0
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ps1_post.gdshader")
	m.render_priority = 100
	post.material_override = m
	post_mat = m
	cam.add_child(post)
	post.position = Vector3(0, 0, -1)


# ---------------------------------------------------------------- suara

func _build_audio() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX
	gen.buffer_length = 0.5
	var p := AudioStreamPlayer.new()
	p.stream = gen
	add_child(p)
	p.play()
	audio_pb = p.get_stream_playback() as AudioStreamGeneratorPlayback


func _push_audio(t0: float, dt: float) -> void:
	if audio_pb == null:
		return
	var n := mini(roundi(MIX * dt), audio_pb.get_frames_available())
	var buf := PackedVector2Array()
	buf.resize(n)
	for i in range(n):
		var s := _sample(t0 + float(i) / MIX)
		buf[i] = Vector2(s, s)
	audio_pb.push_buffer(buf)


func _sample(tt: float) -> float:
	var s := 0.0
	var fadein := clampf(tt / 1.5, 0.0, 1.0)
	# dengung rendah (dua nada yang saling berdenyut) + desis ruangan
	s += (sin(TAU * 46.0 * tt) * 0.1 + sin(TAU * 48.3 * tt) * 0.08) * fadein
	s += (randf() - 0.5) * 0.02
	# lampu neon berdengung hanya saat menyala
	if _lights_on(tt) and tt < 13.4:
		s += sin(TAU * 100.0 * tt) * 0.03 + sin(TAU * 300.0 * tt) * 0.012
	# klik setiap lampu berganti
	for w in OFFS:
		for edge in [w[0], w[1]]:
			var dc: float = tt - edge
			if dc >= 0.0 and dc < 0.03:
				s += (randf() - 0.5) * 0.5 * exp(-dc * 150.0)
	# langkah kaki
	if tt >= 0.4 and tt < 6.0:
		var k := floorf((tt - 0.4) / 0.56)
		var d := tt - (0.4 + k * 0.56)
		s += sin(TAU * 68.0 * d) * exp(-d * 22.0) * 0.35 + (randf() - 0.5) * exp(-d * 40.0) * 0.2
	elif tt >= 8.8 and tt < 10.8:
		var k2 := floorf((tt - 8.8) / 0.9)
		var d2 := tt - (8.8 + k2 * 0.9)
		s += sin(TAU * 60.0 * d2) * exp(-d2 * 22.0) * 0.25
	# detak jantung
	if tt >= 8.0 and tt < 12.85:
		var p := fmod(tt - 8.0, 0.66)
		s += sin(TAU * 55.0 * p) * exp(-p * 18.0) * 0.28
		var p2 := p - 0.2
		if p2 > 0.0:
			s += sin(TAU * 50.0 * p2) * exp(-p2 * 18.0) * 0.2
	# kejutan saat sosok tiba di depan pria
	var ds := tt - 12.85
	if ds >= 0.0 and ds < 0.9:
		s += (randf() - 0.5) * 1.4 * exp(-ds * 5.0)
		s += sin(TAU * (400.0 * ds - 300.0 * ds * ds)) * exp(-ds * 3.0) * 0.5
	# static TV
	if tt >= 13.4 and tt < 14.6:
		s += (randf() - 0.5) * 0.8
	return clampf(s, -1.0, 1.0)


# ---------------------------------------------------------------- animasi

func _update(time: float) -> void:
	var on := _lights_on(time)
	for i in range(lamps.size()):
		var flick := 0.88 + 0.12 * sin(floorf(time * 24.0) * 12.9898 + i * 78.233)
		lamps[i].light_energy = (1.6 * flick) if on else 0.0
		lamp_mats[i].set_shader_parameter("emission_energy", (1.5 * flick) if on else 0.0)
	red_light.light_energy = 0.9 + 0.2 * sin(time * 5.0)

	# --- pria
	var z := _man_z(time)
	man.position = Vector3(MAN_X, 0, z)
	var walking := time >= 0.4 and time < 6.0
	var backing := time >= 8.8 and time < 10.8
	var phase := time * 6.0
	var swing := 0.0
	if walking:
		swing = 0.55
	elif backing:
		swing = 0.3
		phase = -time * 4.0
	man_leg_l.rotation.x = sin(phase) * swing
	man_leg_r.rotation.x = -sin(phase) * swing
	var fear := smoothstep(6.45, 7.6, time)
	var arm_swing := 0.45 if walking else 0.0
	man_arm_l.rotation.x = -sin(phase) * arm_swing + fear * 0.9
	man_arm_r.rotation.x = sin(phase) * arm_swing + fear * 0.9
	var panic := smoothstep(10.4, 11.5, time)
	man_arm_l.rotation.x += panic * 0.3
	man_arm_r.rotation.x += panic * 0.3
	man_head.rotation.y = 0.25 * sin(time * 2.0) * smoothstep(5.8, 6.4, time) * (1.0 - panic)
	var eye_s := lerpf(1.0, 2.4, fear) + panic * 0.6
	for e in man_eyes:
		e.scale = Vector3(eye_s, eye_s, 1.0)
	man_mouth.scale = Vector3(1.0 + panic * 0.3, 1.0 + panic * 6.0, 1.0)
	if time >= 11.0 and time < 13.4:
		man.position += Vector3(sin(time * 60.0), 0, 0) * 0.012

	# --- sosok bertopeng
	var tz := _thing_z(time)
	thing.visible = on and tz < 900.0 and time < 13.4
	thing.position = Vector3(MAN_X, 0, tz)
	var jerk := floorf(time * 6.0)
	thing_head.rotation.z = 0.4 * sin(jerk * 1.7)
	thing_head.rotation.x = 0.0
	if time >= 12.85:
		thing_head.rotation.x = 0.5
		thing_head.rotation.z = 0.2
	thing_arm_l.rotation.z = -0.05 + 0.03 * sin(time * 1.3)
	thing_arm_r.rotation.z = 0.05 - 0.03 * sin(time * 1.1)
	thing.scale = Vector3.ONE

	# --- kamera tetap: 5 sudut
	var shake := Vector3.ZERO
	if time < 4.2:
		cam.position = Vector3(1.35, 2.75, 7.6)
		cam.look_at(Vector3(0.0, 1.2, -3.0))
	elif time < 8.0:
		cam.position = Vector3(-0.55, 1.5, maxf(z + 2.6, -0.6))
		cam.look_at(Vector3(0.1, 1.45, z - 4.0))
	elif time < 11.0:
		var u := smoothstep(8.0, 11.0, time)
		cam.position = Vector3(0.85, 1.72, z + 1.5 - 0.25 * u)
		cam.look_at(Vector3(MAN_X, 2.05, tz))
	elif time < 12.6:
		cam.position = Vector3(1.6, 2.0, z + 0.1)
		cam.look_at(Vector3(MAN_X, 1.75, z - 0.5))
		shake = Vector3(sin(time * 70.0), cos(time * 63.0), 0) * 0.01
	else:
		cam.position = Vector3(MAN_X, 2.15, tz + 1.3)
		cam.look_at(Vector3(MAN_X, 2.3, tz))
		shake = Vector3(sin(time * 80.0), cos(time * 71.0), 0) * 0.02
	cam.position += shake

	# --- teks kaset
	label_time.text = "OCT.31.1998\n23:47:%02d" % int(time + 10.0)

	# --- efek layar
	var near_edge := false
	for w in OFFS:
		if absf(time - w[0]) < 0.12 or absf(time - w[1]) < 0.12:
			near_edge = true
	post_mat.set_shader_parameter("glitch", 1.0 if near_edge else 0.1)
	post_mat.set_shader_parameter("static_amt", smoothstep(13.3, 13.6, time) * 0.85)
	post_mat.set_shader_parameter("fade", maxf(1.0 - smoothstep(0.0, 0.5, time), smoothstep(14.5, 14.9, time)))
