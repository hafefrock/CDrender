extends Node3D
## "Kabut" - horor bergaya PlayStation 2 (Silent Hill / Fatal Frame), 15 detik.
## Jalan kota berkabut, senter, radio yang berderak makin keras saat sosok mendekat.
## Semua objek dan suara dibuat lewat kode.
##
##   0-4.5 dtk   Dari belakang bahu: pria bersenter berjalan di jalan berkabut.
##   4.5-8.2 dtk Dari samping: lampu senter berkedip, sosok wanita berambut panjang muncul di kabut.
##   8.2-10.8    Sudut pandang pria: sosok makin dekat tiap senter berkedip.
##   10.8-12.8   Close-up wajah pria.
##   12.8-15     Sosok tepat di depan, senter mati, layar jadi static.

const DURATION := 15.0
const MIX := 22050.0
const MAN_X := 0.3
const OFFS := [
	[3.0, 3.12], [4.6, 4.9], [6.5, 6.7], [7.6, 8.0], [8.8, 9.1],
	[10.2, 10.7], [12.0, 12.35], [12.75, 12.95], [14.0, 99.0],
]

var t := 0.0
var ps2: Shader
var cam: Camera3D
var post_mat: ShaderMaterial
var beam_mats: Array[ShaderMaterial] = []
var spot: SpotLight3D
var beams: Array[MeshInstance3D] = []
var fill: OmniLight3D
var lamps: Array[OmniLight3D] = []
var lamp_mats: Array[ShaderMaterial] = []

var man: Node3D
var man_head: Node3D
var man_leg_l: Node3D
var man_leg_r: Node3D
var man_arm_l: Node3D
var man_arm_r: Node3D
var man_pupils: Array[MeshInstance3D] = []
var man_mouth: MeshInstance3D

var ghost: Node3D
var ghost_head: Node3D
var ghost_arm_l: Node3D
var ghost_arm_r: Node3D

var audio_pb: AudioStreamGeneratorPlayback
var lp_wind := 0.0
var lp_static := 0.0


func _ready() -> void:
	# Untuk uji: godot ... -- story=ps2_kabut start=5.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("start="):
			t = float(a.substr(6))
	ps2 = load("res://shaders/ps2.gdshader")
	_build_environment()
	_build_street()
	_build_man()
	_build_ghost()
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

func _mat(color: Color, pattern := 0, rough := 0.7, emit := 0.0, emit_color := Color.BLACK) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ps2
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("pattern", pattern)
	m.set_shader_parameter("rough", rough)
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
	return _add(parent, b, pos, m)


func _sphere(parent: Node, radius: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 20
	s.rings = 10
	return _add(parent, s, pos, m)


func _capsule(parent: Node, radius: float, height: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	c.radial_segments = 14
	c.rings = 4
	return _add(parent, c, pos, m)


func _cylinder(parent: Node, top: float, bottom: float, height: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 18
	return _add(parent, c, pos, m)


func _step(edge: float, x: float) -> float:
	return 1.0 if x >= edge else 0.0


func _flash_on(tt: float) -> bool:
	for w in OFFS:
		if tt >= w[0] and tt < w[1]:
			return false
	return true


func _ghost_z(tt: float) -> float:
	if tt < 4.75:
		return 999.0
	if tt < 6.6:
		return -22.0
	if tt < 7.8:
		return -19.0
	if tt < 8.95:
		return -16.5
	if tt < 10.45:
		return -14.0
	if tt < 12.175:
		return -11.5
	if tt < 12.85:
		return -10.0
	return -8.8


func _man_z(tt: float) -> float:
	var z := 6.0 - 14.0 * clampf((tt - 0.4) / 5.8, 0.0, 1.0)
	return z + 0.8 * smoothstep(8.8, 10.8, tt)


# ---------------------------------------------------------------- dunia

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.3, 0.33, 0.36)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.2, 0.23, 0.28)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.3, 0.33, 0.36)
	env.fog_density = 0.075
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _build_street() -> void:
	var asphalt := _mat(Color(0.2, 0.21, 0.22), 1, 0.7)
	var walk := _mat(Color(0.42, 0.42, 0.4), 3, 0.8)
	var brick := _mat(Color(0.35, 0.26, 0.22), 2, 0.9)
	var brick2 := _mat(Color(0.3, 0.3, 0.33), 2, 0.9)
	var metal := _mat(Color(0.18, 0.2, 0.22), 3, 0.5)

	_box(self, Vector3(6.4, 0.2, 70.0), Vector3(0, -0.1, -18.0), asphalt)
	_box(self, Vector3(3.2, 0.3, 70.0), Vector3(-4.8, -0.05, -18.0), walk)
	_box(self, Vector3(3.2, 0.3, 70.0), Vector3(4.8, -0.05, -18.0), walk)

	# gedung di kedua sisi, memudar di kabut
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var z := 12.0
	while z > -48.0:
		var h := rng.randf_range(6.0, 13.0)
		_box(self, Vector3(8.0, h, 7.0), Vector3(-10.4, h * 0.5, z), brick if rng.randf() < 0.5 else brick2)
		var h2 := rng.randf_range(6.0, 13.0)
		_box(self, Vector3(8.0, h2, 7.0), Vector3(10.4, h2 * 0.5, z), brick if rng.randf() < 0.5 else brick2)
		z -= 7.4

	# lampu jalan
	var pole_m := _mat(Color(0.12, 0.13, 0.14), 3, 0.5)
	var k := 0
	for lz in [10.0, 1.0, -8.0, -17.0, -26.0, -35.0]:
		_cylinder(self, 0.06, 0.07, 5.6, Vector3(3.6, 2.8, lz), pole_m)
		_box(self, Vector3(0.9, 0.06, 0.06), Vector3(3.15, 5.5, lz), pole_m)
		var lm := _mat(Color(1.0, 0.8, 0.5), 0, 0.5, 2.2, Color(1.0, 0.72, 0.4))
		_sphere(self, 0.2, Vector3(2.7, 5.4, lz), lm)
		lamp_mats.append(lm)
		var l := OmniLight3D.new()
		l.position = Vector3(2.7, 5.2, lz)
		l.light_color = Color(1.0, 0.72, 0.4)
		l.omni_range = 10.0
		l.light_energy = 2.6
		add_child(l)
		lamps.append(l)
		k += 1

	# mobil terbengkalai
	var car := _mat(Color(0.28, 0.12, 0.1), 3, 0.5)
	_box(self, Vector3(1.9, 0.75, 4.3), Vector3(1.7, 0.6, -3.5), car)
	_box(self, Vector3(1.6, 0.6, 2.2), Vector3(1.7, 1.25, -3.8), _mat(Color(0.08, 0.09, 0.1), 0, 0.15))
	for wx in [0.8, 2.6]:
		for wz in [-2.2, -4.8]:
			_cylinder(self, 0.36, 0.36, 0.25, Vector3(wx, 0.36, wz), _mat(Color(0.04, 0.04, 0.04), 0, 0.9)).rotation_degrees = Vector3(0, 0, 90)

	# pagar besi dan tiang rambu
	for fz in range(-30, 10, 2):
		_box(self, Vector3(0.04, 1.2, 0.04), Vector3(-3.3, 0.6, fz), metal)
	_box(self, Vector3(0.04, 0.05, 40.0), Vector3(-3.3, 1.15, -10.0), metal)
	_box(self, Vector3(0.04, 0.05, 40.0), Vector3(-3.3, 0.6, -10.0), metal)
	_cylinder(self, 0.04, 0.04, 2.6, Vector3(-3.9, 1.3, -6.0), metal)
	_box(self, Vector3(0.7, 0.7, 0.04), Vector3(-3.9, 2.4, -6.0), _mat(Color(0.5, 0.15, 0.1), 3, 0.5))


# ---------------------------------------------------------------- karakter

func _build_man() -> void:
	var jacket := _mat(Color(0.17, 0.2, 0.16), 4, 0.85)
	var pants := _mat(Color(0.12, 0.13, 0.17), 4, 0.9)
	var skin := _mat(Color(0.78, 0.6, 0.5), 0, 0.6)
	var hair := _mat(Color(0.07, 0.06, 0.05), 0, 0.5)
	var white := _mat(Color(0.9, 0.9, 0.88), 0, 0.3)
	var black := _mat(Color(0.02, 0.02, 0.02), 0, 0.3)
	var shoe := _mat(Color(0.06, 0.05, 0.05), 0, 0.5)
	var metal := _mat(Color(0.2, 0.2, 0.22), 0, 0.3)

	man = Node3D.new()
	add_child(man)
	_capsule(man, 0.21, 0.78, Vector3(0, 1.17, 0), jacket)

	man_head = Node3D.new()
	man_head.position = Vector3(0, 1.62, 0)
	man.add_child(man_head)
	_cylinder(man, 0.05, 0.06, 0.14, Vector3(0, 1.58, 0), skin)
	var skull := _sphere(man_head, 0.115, Vector3(0, 0.1, 0), skin)
	skull.scale = Vector3(1.0, 1.12, 1.0)
	var cap := _sphere(man_head, 0.12, Vector3(0, 0.15, 0.025), hair)
	cap.scale = Vector3(1.0, 0.85, 1.0)
	for sx in [-1.0, 1.0]:
		_sphere(man_head, 0.02, Vector3(0.04 * sx, 0.11, -0.1), white)
		var p := _sphere(man_head, 0.012, Vector3(0.04 * sx, 0.11, -0.118), black)
		man_pupils.append(p)
		var brow := _box(man_head, Vector3(0.05, 0.012, 0.015), Vector3(0.042 * sx, 0.15, -0.105), hair)
		brow.rotation_degrees = Vector3(0, 0, -8.0 * sx)
	_sphere(man_head, 0.018, Vector3(0, 0.075, -0.115), skin)
	man_mouth = _box(man_head, Vector3(0.05, 0.01, 0.015), Vector3(0, 0.03, -0.1), black)

	man_arm_l = _make_man_arm(-1.0, jacket, skin)
	man_arm_r = _make_man_arm(1.0, jacket, skin)
	# senter di tangan kanan (searah lengan)
	_cylinder(man_arm_r, 0.032, 0.032, 0.24, Vector3(0, -0.62, 0), metal)
	man_leg_l = _make_man_leg(-1.0, pants, shoe)
	man_leg_r = _make_man_leg(1.0, pants, shoe)

	# lampu senter + berkas
	spot = SpotLight3D.new()
	spot.position = Vector3(0.3, 1.3, -0.62)
	spot.rotation_degrees = Vector3(-4, 0, 0)
	spot.light_color = Color(1.0, 0.95, 0.8)
	spot.light_energy = 6.0
	spot.spot_range = 26.0
	spot.spot_angle = 26.0
	spot.spot_attenuation = 0.8
	man.add_child(spot)

	for i in range(3):
		var cone := CylinderMesh.new()
		cone.top_radius = 4.4 * (1.0 - i * 0.3)
		cone.bottom_radius = 0.03
		cone.height = 9.0
		cone.radial_segments = 24
		cone.cap_top = false
		cone.cap_bottom = false
		var b := MeshInstance3D.new()
		b.mesh = cone
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.position = Vector3(0.3, 1.3, -0.62 - 4.5)
		b.rotation_degrees = Vector3(-90 - 4, 0, 0)
		var bm := ShaderMaterial.new()
		bm.shader = load("res://shaders/beam.gdshader")
		bm.set_shader_parameter("length_m", 9.0)
		bm.set_shader_parameter("density", 0.07)
		b.material_override = bm
		man.add_child(b)
		beams.append(b)
		beam_mats.append(bm)


func _make_man_arm(sx: float, jacket: Material, skin: Material) -> Node3D:
	var arm := Node3D.new()
	arm.position = Vector3(0.3 * sx, 1.5, 0)
	man.add_child(arm)
	_capsule(arm, 0.06, 0.6, Vector3(0, -0.3, 0), jacket)
	_sphere(arm, 0.065, Vector3(0, -0.6, 0), skin)
	return arm


func _make_man_leg(sx: float, pants: Material, shoe: Material) -> Node3D:
	var leg := Node3D.new()
	leg.position = Vector3(0.12 * sx, 0.9, 0)
	man.add_child(leg)
	_capsule(leg, 0.085, 0.92, Vector3(0, -0.45, 0), pants)
	_box(leg, Vector3(0.14, 0.09, 0.28), Vector3(0, -0.88, -0.05), shoe)
	return leg


func _build_ghost() -> void:
	var dress := _mat(Color(0.82, 0.8, 0.74), 4, 0.9)
	var skin := _mat(Color(0.8, 0.78, 0.76), 0, 0.6)
	var hair := _mat(Color(0.025, 0.025, 0.03), 0, 0.4)
	var eye := _mat(Color(1.0, 1.0, 1.0), 0, 0.3, 1.6, Color(1.0, 1.0, 0.95))

	ghost = Node3D.new()
	ghost.rotation.y = PI # menghadap +Z (ke arah pria)
	add_child(ghost)
	_cylinder(ghost, 0.14, 0.4, 1.15, Vector3(0, 0.95, 0), dress)
	_capsule(ghost, 0.13, 0.6, Vector3(0, 1.55, 0), dress)
	for sx in [-1.0, 1.0]:
		_capsule(ghost, 0.03, 0.45, Vector3(0.09 * sx, 0.22, 0), skin)

	ghost_head = Node3D.new()
	ghost_head.position = Vector3(0, 1.93, 0)
	ghost.add_child(ghost_head)
	_sphere(ghost_head, 0.115, Vector3.ZERO, skin)
	var dome := _sphere(ghost_head, 0.135, Vector3(0, 0.02, 0.015), hair)
	dome.scale = Vector3(1.04, 1.1, 1.04)
	for i in range(22):
		var a := float(i) / 22.0 * TAU
		var front_bias := 1.0
		var px := cos(a) * 0.125
		var pz := sin(a) * 0.125 * front_bias
		var h := 0.9 + 0.25 * sin(float(i) * 2.3)
		var strand := _capsule(ghost_head, 0.016, h, Vector3(px, -h * 0.5 + 0.03, pz), hair)
		strand.rotation_degrees = Vector3(sin(a) * 4.0, 0, -cos(a) * 4.0)
	for i in range(8):
		var sx2 := (i - 3.5) * 0.028
		var hf := 0.7 + 0.2 * sin(float(i) * 3.1)
		_capsule(ghost_head, 0.014, hf, Vector3(sx2, -hf * 0.5 + 0.06, -0.14), hair)
	for sx in [-1.0, 1.0]:
		_sphere(ghost_head, 0.011, Vector3(0.032 * sx, 0.0, -0.148), eye)

	ghost_arm_l = _make_ghost_arm(-1.0, skin)
	ghost_arm_r = _make_ghost_arm(1.0, skin)


func _make_ghost_arm(sx: float, m: Material) -> Node3D:
	var arm := Node3D.new()
	arm.position = Vector3(0.2 * sx, 1.78, 0)
	ghost.add_child(arm)
	_capsule(arm, 0.032, 0.95, Vector3(0, -0.47, 0), m)
	for i in range(4):
		_capsule(arm, 0.008, 0.16, Vector3((i - 1.5) * 0.016, -1.0, 0), m)
	return arm


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	cam.make_current()
	fill = OmniLight3D.new()
	fill.light_color = Color(0.7, 0.8, 1.0)
	fill.omni_range = 5.0
	fill.light_energy = 0.0
	cam.add_child(fill)

	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var post := MeshInstance3D.new()
	post.mesh = q
	post.extra_cull_margin = 16384.0
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ps2_post.gdshader")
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
	var fadein := clampf(tt / 1.2, 0.0, 1.0)

	# angin di jalan kosong (noise yang disaring ke frekuensi rendah)
	var n := randf() - 0.5
	lp_wind += (n - lp_wind) * 0.015
	s += lp_wind * (1.6 + 0.7 * sin(tt * 0.7)) * 0.9 * fadein

	# langkah kaki di aspal basah
	if tt >= 0.4 and tt < 6.2:
		var k := floorf((tt - 0.4) / 0.5)
		var d := tt - (0.4 + k * 0.5)
		s += sin(TAU * 75.0 * d) * exp(-d * 24.0) * 0.28 + (randf() - 0.5) * exp(-d * 45.0) * 0.22
	elif tt >= 8.8 and tt < 10.8:
		var k2 := floorf((tt - 8.8) / 0.85)
		var d2 := tt - (8.8 + k2 * 0.85)
		s += sin(TAU * 65.0 * d2) * exp(-d2 * 24.0) * 0.2

	# radio berderak: makin keras saat sosok mendekat
	var gz := _ghost_z(tt)
	var dist := 99.0
	if gz < 900.0:
		dist = _man_z(tt) - gz
	var level := pow(clampf(1.0 - dist / 17.0, 0.0, 1.0), 1.4)
	var r := randf() - 0.5
	lp_static += (r - lp_static) * 0.35
	var gate := 0.55 + 0.45 * _step(0.35, fmod(tt * 7.3, 1.0))
	s += (r - lp_static) * level * 1.1 * gate

	# klik senter
	for w in OFFS:
		for edge in [w[0], w[1]]:
			var dc: float = tt - edge
			if dc >= 0.0 and dc < 0.03 and edge < 90.0:
				s += (randf() - 0.5) * 0.45 * exp(-dc * 140.0)

	# detak jantung
	if tt >= 9.5 and tt < 12.95:
		var p := fmod(tt - 9.5, 0.62)
		s += sin(TAU * 52.0 * p) * exp(-p * 17.0) * 0.3
		var p2 := p - 0.19
		if p2 > 0.0:
			s += sin(TAU * 46.0 * p2) * exp(-p2 * 17.0) * 0.22

	# kejutan saat sosok tiba di depan pria
	var ds := tt - 12.95
	if ds >= 0.0 and ds < 1.0:
		s += (randf() - 0.5) * 1.5 * exp(-ds * 4.0)
		s += sin(TAU * (300.0 * ds + 500.0 * ds * ds)) * exp(-ds * 3.5) * 0.45
	# static penuh sampai layar hitam
	if tt >= 14.0 and tt < 14.8:
		s += (randf() - 0.5) * 0.85
	return clampf(s, -1.0, 1.0)


# ---------------------------------------------------------------- animasi

func _update(time: float) -> void:
	var flash := _flash_on(time)
	var dead := time >= 14.0
	spot.light_energy = 6.0 if (flash and not dead) else 0.0
	for bm in beam_mats:
		bm.set_shader_parameter("amount", 1.0 if (flash and not dead) else 0.0)

	# lampu jalan: satu berkedip liar saat sosok dekat, satu mati
	for i in range(lamps.size()):
		var e := 2.6
		if i == 3 and time > 4.5:
			e *= 0.55 + 0.45 * _step(0.4, fmod(time * 9.1 + i, 1.0))
		if i == 4:
			e = 0.0
		lamps[i].light_energy = e
		lamp_mats[i].set_shader_parameter("emission_energy", 2.2 * e / 2.6)

	# --- pria
	var z := _man_z(time)
	man.position = Vector3(MAN_X, 0, z)
	var walking := time >= 0.4 and time < 6.2
	var backing := time >= 8.8 and time < 10.8
	var phase := time * 5.2
	var swing := 0.0
	if walking:
		swing = 0.5
	elif backing:
		swing = 0.28
		phase = -time * 3.5
	man_leg_l.rotation.x = sin(phase) * swing
	man_leg_r.rotation.x = -sin(phase) * swing
	man_arm_r.rotation.x = lerpf(1.25, 0.5, smoothstep(10.7, 11.0, time) * (1.0 - smoothstep(12.7, 12.9, time))) + 0.03 * sin(time * 1.7)
	var fear := smoothstep(6.5, 7.8, time)
	man_arm_l.rotation.x = -sin(phase) * (0.4 if walking else 0.0) + fear * 0.15
	man_head.rotation.y = 0.2 * sin(time * 1.8) * smoothstep(5.8, 6.4, time) * (1.0 - smoothstep(10.0, 10.8, time))
	var panic := smoothstep(10.4, 11.5, time)
	for p in man_pupils:
		p.scale = Vector3.ONE * (1.0 + 0.0 * fear)
	man_mouth.scale = Vector3(1.0 + panic * 0.4, 1.0 + panic * 7.0, 1.0)
	var tremble := 0.0
	if time >= 10.8 and time < 14.0:
		tremble = 0.008
	man.position += Vector3(sin(time * 55.0), 0.0, 0.0) * tremble
	# gemetar tangan membuat berkas senter ikut bergoyang
	spot.rotation_degrees = Vector3(-4.0 + 1.5 * sin(time * 4.0) * (1.0 + fear * 3.0), 1.2 * sin(time * 3.1) * (1.0 + fear * 3.0), 0)

	# --- sosok wanita berambut panjang
	var gz := _ghost_z(time)
	ghost.visible = flash and gz < 900.0 and not dead
	ghost.position = Vector3(MAN_X, 0, gz)
	var jerk := floorf(time * 5.0)
	ghost_head.rotation.z = 0.45 * sin(jerk * 2.1)
	ghost_head.rotation.x = 0.1 * sin(jerk * 1.3)
	if time >= 12.85:
		ghost_head.rotation.z = 0.25
		ghost_head.rotation.x = 0.45
	ghost_arm_l.rotation.z = -0.06 + 0.04 * sin(time * 1.4)
	ghost_arm_r.rotation.z = 0.06 - 0.04 * sin(time * 1.2)
	ghost_arm_l.rotation.x = 0.1 + 0.05 * sin(time * 0.9)
	ghost_arm_r.rotation.x = 0.1 + 0.05 * sin(time * 1.1)

	# --- kamera
	var pov := false
	var shake := Vector3.ZERO
	fill.light_energy = 0.0
	if time < 4.5:
		cam.position = Vector3(0.95, 1.75, z + 2.3)
		cam.look_at(Vector3(0.0, 1.4, z - 4.0))
	elif time < 8.2:
		cam.position = Vector3(3.2, 1.35, maxf(z, -8.0) - 0.3)
		cam.look_at(Vector3(0.0, 1.35, maxf(z, -8.0) - 1.3))
	elif time < 10.8:
		pov = true
		cam.position = Vector3(MAN_X, 1.66, z - 0.15)
		cam.look_at(Vector3(MAN_X + 0.05, 1.5, z - 10.0))
		shake = Vector3(sin(time * 9.0), cos(time * 7.0), 0) * 0.008
	elif time < 12.8:
		cam.position = Vector3(MAN_X, 1.62, z - 1.4)
		cam.look_at(Vector3(MAN_X, 1.62, z))
		fill.light_energy = 0.5
		shake = Vector3(sin(time * 40.0), cos(time * 33.0), 0) * 0.004
	else:
		pov = true
		cam.position = Vector3(MAN_X, 1.66, z - 0.15)
		cam.look_at(Vector3(MAN_X, 1.8, gz))
		shake = Vector3(sin(time * 45.0), cos(time * 39.0), 0) * 0.012
	cam.position += shake
	for b in beams:
		b.visible = not pov and not (time >= 10.8 and time < 12.8)

	# --- efek layar
	var near_edge := 0.0
	for w in OFFS:
		if absf(time - w[0]) < 0.1 or (w[1] < 90.0 and absf(time - w[1]) < 0.1):
			near_edge = 1.0
	var gd := 99.0
	if gz < 900.0:
		gd = z - gz
	var radio := pow(clampf(1.0 - gd / 17.0, 0.0, 1.0), 1.4)
	post_mat.set_shader_parameter("glitch", maxf(near_edge, radio * 0.8))
	post_mat.set_shader_parameter("static_amt", maxf(smoothstep(14.0, 14.2, time) * 0.9, radio * 0.07 * _step(0.5, fmod(time * 11.0, 1.0))))
	post_mat.set_shader_parameter("fade", maxf(1.0 - smoothstep(0.0, 0.6, time), smoothstep(14.6, 14.95, time)))
