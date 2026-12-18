extends Node3D
## "Gadis Bintang" - gaya anime TV klasik 90-an (gadis penyihir), 15 detik.
## Ciri gayanya: karakter digerakkan hemat frame (8 fps) sementara latar bergulir mulus,
## warna cel datar dengan bayangan satu tingkat, garis tepi tipis berwarna, langit bercat,
## garis kecepatan, kilat putih, grain film, dan musik jingle sederhana buatan kode.
##
##   0-4.5 dtk   Gadis berlari ke sekolah sambil menggigit roti, latar bergulir.
##   4.5-6.7     Bintang jatuh melintas di langit; ia terkejut.
##   6.7-11      Bintang masuk ke tangannya: transformasi gadis penyihir.
##   11-15       Pose akhir dengan garis kecepatan, judul muncul, "Bersambung...".

const DURATION := 15.0
const MIX := 22050.0
const RUN_SPEED := 4.5
const CAM_X_END := RUN_SPEED * 4.5
const GX := CAM_X_END + 0.8
const HAND := 0.47

var t := 0.0
var toon_shader: Shader
var outline_mat: ShaderMaterial
var outline_box_mat: ShaderMaterial

var scenery: Node3D
var petals: Array[MeshInstance3D] = []

var girl: Node3D
var upper: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var skirt: MeshInstance3D
var pony: Node3D
var locks: Array[Node3D] = []
var irises: Array[MeshInstance3D] = []
var shines: Array[MeshInstance3D] = []
var mouth: MeshInstance3D
var bread: Node3D
var bread_drop: Node3D
var extras: Array[Node3D] = []
var rings: Array[MeshInstance3D] = []
var sparkles: Array[MeshInstance3D] = []
var hair_m: ShaderMaterial
var skirt_m: ShaderMaterial
var shirt_m: ShaderMaterial
var ribbon_m: ShaderMaterial
var shoe_m: ShaderMaterial

var star: MeshInstance3D
var star_trail: Array[MeshInstance3D] = []
var bg_quad: MeshInstance3D
var exclaim: Label3D
var title: Label3D
var end_label: Label3D
var cam: Camera3D
var post_mat: ShaderMaterial
var sun: DirectionalLight3D
var audio_pb: AudioStreamGeneratorPlayback
var lp_noise := 0.0


func _ready() -> void:
	# Untuk uji: godot ... -- story=anime90_bintang start=5.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("start="):
			t = float(a.substr(6))
	toon_shader = load("res://shaders/toon.gdshader")
	outline_mat = ShaderMaterial.new()
	outline_mat.shader = load("res://shaders/outline.gdshader")
	outline_mat.set_shader_parameter("outline_color", Color(0.24, 0.11, 0.15))
	outline_mat.set_shader_parameter("outline_width", 0.0021)
	outline_box_mat = ShaderMaterial.new()
	outline_box_mat.shader = outline_mat.shader
	outline_box_mat.set_shader_parameter("box_mode", true)
	outline_box_mat.set_shader_parameter("outline_color", Color(0.24, 0.11, 0.15))
	outline_box_mat.set_shader_parameter("outline_width", 0.0021)

	_build_environment()
	_build_scenery()
	_build_girl()
	_build_magic()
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

func _mat(color: Color, outline := false, box := false, emit := 0.0, emit_color := Color.BLACK) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = toon_shader
	m.set_shader_parameter("albedo_color", color)
	m.set_shader_parameter("emission_color", emit_color)
	m.set_shader_parameter("emission_energy", emit)
	m.set_shader_parameter("softness", 0.012)
	m.set_shader_parameter("rim_strength", 0.0)
	if outline:
		m.next_pass = outline_box_mat if box else outline_mat
	return m


func _add(parent: Node, mesh: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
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
	return _add(parent, s, pos, m)


func _capsule(parent: Node, radius: float, height: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	return _add(parent, c, pos, m)


func _cylinder(parent: Node, top: float, bottom: float, height: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	return _add(parent, c, pos, m)


func _star_mesh(points: int, outer: float, inner: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points * 2
	for i in range(n):
		var a0 := float(i) / n * TAU
		var a1 := float(i + 1) / n * TAU
		var r0 := outer if i % 2 == 0 else inner
		var r1 := outer if (i + 1) % 2 == 0 else inner
		var p0 := Vector3(cos(a0) * r0, sin(a0) * r0, 0)
		var p1 := Vector3(cos(a1) * r1, sin(a1) * r1, 0)
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(p0)
		st.add_vertex(p1)
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(p1)
		st.add_vertex(p0)
	st.generate_normals()
	return st.commit()


func _tri(tt: float, center: float, half: float) -> float:
	return clampf(1.0 - absf(tt - center) / half, 0.0, 1.0)


func _hash(x: float) -> float:
	return fposmod(sin(x * 127.1) * 43758.5453, 1.0)


func _star_pos(tt: float) -> Vector3:
	var a := Vector3(GX - 18.0, 16.0, -20.0)
	var m := Vector3(GX + 14.0, 9.0, -16.0)
	if tt < 6.7:
		return a.lerp(m, clampf((tt - 4.6) / 1.3, 0.0, 1.0))
	var hand := Vector3(GX, 2.05, 0.35)
	return Vector3(GX + 1.5, 8.0, 2.0).lerp(hand, smoothstep(6.7, 7.3, tt))


# ---------------------------------------------------------------- dunia

func _build_environment() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 22, 0)
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky90.gdshader")
	sky_mat.set_shader_parameter("sun_dir", sun.basis.z)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.82, 0.95)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _build_scenery() -> void:
	scenery = Node3D.new()
	add_child(scenery)
	var road := _mat(Color(0.5, 0.52, 0.6))
	var walk := _mat(Color(0.9, 0.87, 0.82))
	var grass := _mat(Color(0.5, 0.78, 0.4))
	var white := _mat(Color(0.97, 0.97, 0.95))
	_box(scenery, Vector3(160, 0.2, 18), Vector3(30, -0.1, 4.5), road)
	_box(scenery, Vector3(160, 0.25, 3.0), Vector3(30, -0.05, -4.5), walk)
	_box(scenery, Vector3(160, 0.2, 6.0), Vector3(30, -0.1, -9.0), grass)
	for i in range(-6, 24):
		_box(scenery, Vector3(1.6, 0.02, 0.18), Vector3(i * 3.0, 0.01, 3.0), white)

	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	var wall_cols: Array[Color] = [
		Color(0.98, 0.9, 0.78), Color(0.8, 0.92, 0.98), Color(0.98, 0.82, 0.84), Color(0.85, 0.96, 0.8),
	]
	var roof_cols: Array[Color] = [Color(0.8, 0.3, 0.3), Color(0.3, 0.45, 0.75), Color(0.45, 0.35, 0.3)]
	var x := -14.0
	while x < 62.0:
		var h := rng.randf_range(4.5, 6.5)
		var wcol: Color = wall_cols[rng.randi() % wall_cols.size()]
		_box(scenery, Vector3(7.5, h, 6.0), Vector3(x + 3.75, h * 0.5, -13.0), _mat(wcol, true, true))
		var prism := PrismMesh.new()
		prism.size = Vector3(8.4, 2.4, 6.4)
		_add(scenery, prism, Vector3(x + 3.75, h + 1.2, -13.0), _mat(roof_cols[rng.randi() % roof_cols.size()], true))
		var win := _mat(Color(0.65, 0.85, 1.0))
		for wx in [1.6, 5.8]:
			_box(scenery, Vector3(1.2, 1.3, 0.06), Vector3(x + wx, 3.2, -9.98), win)
		_box(scenery, Vector3(1.1, 2.1, 0.08), Vector3(x + 3.75, 1.05, -9.98), _mat(Color(0.55, 0.35, 0.25)))
		x += 9.0

	# pohon sakura di depan rumah
	var trunk := _mat(Color(0.45, 0.3, 0.25))
	var blossom := _mat(Color(1.0, 0.74, 0.82), true)
	var bx := -8.0
	while bx < 62.0:
		_cylinder(scenery, 0.18, 0.25, 3.2, Vector3(bx, 1.6, -6.6), trunk)
		for k in range(5):
			var ox := rng.randf_range(-1.1, 1.1)
			var oy := rng.randf_range(3.2, 4.6)
			var oz := rng.randf_range(-0.8, 0.8)
			_sphere(scenery, rng.randf_range(0.9, 1.4), Vector3(bx + ox, oy, -6.6 + oz), blossom)
		bx += rng.randf_range(6.5, 8.5)

	# tiang listrik + kabel
	var pole := _mat(Color(0.5, 0.45, 0.4), true)
	var px := 2.0
	while px < 62.0:
		_cylinder(scenery, 0.1, 0.12, 7.5, Vector3(px, 3.75, -3.6), pole)
		_box(scenery, Vector3(2.0, 0.12, 0.12), Vector3(px, 7.0, -3.6), pole)
		px += 14.0
	_box(scenery, Vector3(160, 0.03, 0.03), Vector3(30, 6.9, -3.6), _mat(Color(0.2, 0.2, 0.25)))

	# pagar semak
	_box(scenery, Vector3(160, 0.8, 0.8), Vector3(30, 0.4, -8.0), _mat(Color(0.35, 0.7, 0.35), true, true))

	# gunung jauh
	var mt := _mat(Color(0.6, 0.72, 0.88))
	for i in range(8):
		var pm := PrismMesh.new()
		pm.size = Vector3(40.0, rng.randf_range(14.0, 24.0), 12.0)
		_add(scenery, pm, Vector3(-20.0 + i * 32.0, pm.size.y * 0.5, -75.0), mt)

	# kelopak sakura melayang
	var petal := _mat(Color(1.0, 0.8, 0.88), false, false, 0.3, Color(1.0, 0.8, 0.88))
	for i in range(34):
		var p := _box(self, Vector3(0.08, 0.012, 0.05), Vector3.ZERO, petal)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.set_meta("seed", float(i))
		petals.append(p)


# ---------------------------------------------------------------- karakter

func _build_girl() -> void:
	var skin := _mat(Color(1.0, 0.82, 0.72), true)
	shirt_m = _mat(Color(0.98, 0.98, 1.0), true)
	skirt_m = _mat(Color(0.25, 0.32, 0.7), true)
	hair_m = _mat(Color(0.2, 0.17, 0.4), true)
	ribbon_m = _mat(Color(0.95, 0.25, 0.3), true)
	shoe_m = _mat(Color(0.5, 0.3, 0.25), true, true)
	var iris_m := _mat(Color(0.25, 0.5, 0.95))
	var lash_m := _mat(Color(0.15, 0.08, 0.2))
	var pupil_m := _mat(Color(0.1, 0.1, 0.35))
	var shine := _mat(Color.WHITE, false, false, 1.2, Color.WHITE)
	var blush := _mat(Color(1.0, 0.55, 0.62), false, false, 0.3, Color(1.0, 0.5, 0.6))
	var mouth_m := _mat(Color(0.85, 0.3, 0.35))
	var sock_m := _mat(Color(0.98, 0.98, 1.0), true)
	var gold := _mat(Color(1.0, 0.85, 0.25), true, false, 0.4, Color(1.0, 0.8, 0.2))
	var pink_bow := _mat(Color(1.0, 0.45, 0.7), true)
	var gem := _mat(Color(1.0, 0.2, 0.35), false, false, 1.0, Color(1.0, 0.2, 0.3))

	girl = Node3D.new()
	add_child(girl)

	upper = Node3D.new()
	upper.position = Vector3(0, 0.62, 0)
	girl.add_child(upper)
	_capsule(upper, 0.17, 0.56, Vector3(0, 0.3, 0), shirt_m)
	_cylinder(upper, 0.05, 0.05, 0.12, Vector3(0, 0.62, 0), skin)
	var bow_l := _sphere(upper, 0.05, Vector3(-0.055, 0.5, -0.155), ribbon_m)
	bow_l.scale = Vector3(1.2, 0.8, 0.6)
	var bow_r := _sphere(upper, 0.05, Vector3(0.055, 0.5, -0.155), ribbon_m)
	bow_r.scale = Vector3(1.2, 0.8, 0.6)
	_sphere(upper, 0.03, Vector3(0, 0.5, -0.165), ribbon_m)

	# kepala
	head = Node3D.new()
	head.position = Vector3(0, 0.92, 0)
	upper.add_child(head)
	var skull := _sphere(head, 0.3, Vector3.ZERO, skin)
	skull.scale = Vector3(1.0, 0.95, 0.95)
	_sphere(head, 0.32, Vector3(0, 0.045, 0.05), hair_m)
	for i in range(5):
		var bx := (i - 2) * 0.09
		var bang := _capsule(head, 0.05, 0.2, Vector3(bx, 0.15, -0.275 + absf(bx) * 0.25), hair_m)
		bang.rotation_degrees = Vector3(-12.0, 0.0, -bx * 120.0)
	for sx in [-1.0, 1.0]:
		var lock := Node3D.new()
		lock.position = Vector3(0.275 * sx, 0.12, -0.02)
		head.add_child(lock)
		_capsule(lock, 0.05, 0.36, Vector3(0, -0.16, 0), hair_m)
		locks.append(lock)
		var iris := _sphere(head, 0.058, Vector3(0.115 * sx, -0.01, -0.285), iris_m)
		iris.scale = Vector3(0.85, 1.3, 0.42)
		irises.append(iris)
		var pupil := _sphere(head, 0.03, Vector3(0.115 * sx, -0.018, -0.296), pupil_m)
		pupil.scale = Vector3(0.8, 1.3, 0.4)
		irises.append(pupil)
		var lash := _box(head, Vector3(0.14, 0.014, 0.02), Vector3(0.115 * sx, 0.08, -0.287), lash_m)
		lash.rotation_degrees = Vector3(0, 0, 12.0 * sx)
		var sh := _sphere(head, 0.02, Vector3(0.115 * sx + 0.02, 0.03, -0.31), shine)
		shines.append(sh)
		_sphere(head, 0.01, Vector3(0.115 * sx - 0.018, -0.04, -0.308), shine)
		var cheek := _sphere(head, 0.045, Vector3(0.18 * sx, -0.075, -0.245), blush)
		cheek.scale = Vector3(1.2, 0.6, 0.3)
	mouth = _box(head, Vector3(0.05, 0.012, 0.01), Vector3(0, -0.12, -0.28), mouth_m)

	# roti di mulut
	bread = Node3D.new()
	bread.position = Vector3(0, -0.12, -0.3)
	head.add_child(bread)
	_box(bread, Vector3(0.17, 0.13, 0.025), Vector3.ZERO, _mat(Color(1.0, 0.86, 0.55), true, true))
	_box(bread, Vector3(0.13, 0.09, 0.03), Vector3.ZERO, _mat(Color(0.98, 0.95, 0.82)))
	bread_drop = Node3D.new()
	add_child(bread_drop)
	_box(bread_drop, Vector3(0.17, 0.13, 0.025), Vector3.ZERO, _mat(Color(1.0, 0.86, 0.55), true, true))
	_box(bread_drop, Vector3(0.13, 0.09, 0.03), Vector3.ZERO, _mat(Color(0.98, 0.95, 0.82)))
	bread_drop.visible = false

	# kuncir
	pony = Node3D.new()
	pony.position = Vector3(0, 0.14, 0.27)
	head.add_child(pony)
	_capsule(pony, 0.06, 0.5, Vector3(0, -0.25, 0), hair_m)
	_sphere(pony, 0.055, Vector3.ZERO, ribbon_m)

	# aksesori penyihir (muncul setelah transformasi)
	var tiara := Node3D.new()
	head.add_child(tiara)
	_sphere(tiara, 0.035, Vector3(0, 0.17, -0.285), gem)
	for sx in [-1.0, 1.0]:
		var wing := _capsule(tiara, 0.015, 0.14, Vector3(0.08 * sx, 0.17, -0.27), gold)
		wing.rotation_degrees = Vector3(0, 0, 60.0 * sx)
	tiara.visible = false
	extras.append(tiara)
	var back_bow := Node3D.new()
	upper.add_child(back_bow)
	for sx in [-1.0, 1.0]:
		var lobe := _sphere(back_bow, 0.1, Vector3(0.1 * sx, 0.12, 0.2), pink_bow)
		lobe.scale = Vector3(1.3, 0.8, 0.5)
	_sphere(back_bow, 0.045, Vector3(0, 0.12, 0.2), pink_bow)
	back_bow.visible = false
	extras.append(back_bow)
	var brooch := _add(upper, _star_mesh(5, 0.07, 0.03), Vector3(0, 0.38, -0.185), _mat(Color(1.0, 0.85, 0.3), false, false, 1.0, Color(1.0, 0.8, 0.3)))
	brooch.visible = false
	extras.append(brooch)

	# lengan
	arm_l = _make_arm(-1.0, shirt_m, skin)
	arm_r = _make_arm(1.0, shirt_m, skin)

	# kaki
	leg_l = _make_leg(-1.0, skin, sock_m)
	leg_r = _make_leg(1.0, skin, sock_m)

	# rok
	var sk := CylinderMesh.new()
	sk.top_radius = 0.19
	sk.bottom_radius = 0.36
	sk.height = 0.36
	skirt = _add(girl, sk, Vector3(0, 0.62, 0), skirt_m)


func _make_arm(sx: float, shirt: Material, skin: Material) -> Node3D:
	var arm := Node3D.new()
	arm.position = Vector3(0.22 * sx, 0.5, 0)
	upper.add_child(arm)
	_capsule(arm, 0.055, 0.42, Vector3(0, -0.2, 0), shirt)
	_sphere(arm, 0.06, Vector3(0, -0.45, 0), skin)
	return arm


func _make_leg(sx: float, skin: Material, sock: Material) -> Node3D:
	var leg := Node3D.new()
	leg.position = Vector3(0.09 * sx, 0.62, 0)
	girl.add_child(leg)
	_capsule(leg, 0.05, 0.6, Vector3(0, -0.3, 0), skin)
	_capsule(leg, 0.056, 0.3, Vector3(0, -0.47, 0), sock)
	_box(leg, Vector3(0.13, 0.07, 0.22), Vector3(0, -0.6, -0.04), shoe_m)
	return leg


func _build_magic() -> void:
	# bintang jatuh + ekor
	var star_m := _mat(Color(1.0, 0.95, 0.5), false, false, 1.6, Color(1.0, 0.95, 0.5))
	star = _add(self, _star_mesh(5, 0.5, 0.22), Vector3.ZERO, star_m)
	star.visible = false
	for i in range(14):
		var s := _add(self, _star_mesh(4, 0.28 * (1.0 - i / 16.0), 0.07), Vector3.ZERO, star_m)
		s.visible = false
		star_trail.append(s)

	# cincin cahaya dan kilau saat transformasi
	var ring_cols: Array[Color] = [Color(1.0, 0.5, 0.75), Color(0.45, 0.85, 1.0), Color(1.0, 0.9, 0.35)]
	for i in range(3):
		var tor := TorusMesh.new()
		tor.inner_radius = 0.72
		tor.outer_radius = 0.77
		var r := _add(self, tor, Vector3.ZERO, _mat(ring_cols[i], false, false, 1.4, ring_cols[i]))
		r.visible = false
		rings.append(r)
	var sp_cols: Array[Color] = [Color(1, 1, 1), Color(1.0, 0.95, 0.5), Color(1.0, 0.7, 0.85)]
	for i in range(34):
		var c: Color = sp_cols[i % 3]
		var s := _add(self, _star_mesh(4, 0.12, 0.03), Vector3.ZERO, _mat(c, false, false, 1.5, c))
		s.visible = false
		s.set_meta("ph", float(i) * 1.37)
		sparkles.append(s)

	# tanda seru
	exclaim = Label3D.new()
	exclaim.text = "!"
	exclaim.font_size = 200
	exclaim.pixel_size = 0.0045
	exclaim.shaded = false
	exclaim.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	exclaim.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	exclaim.modulate = Color(1.0, 0.95, 0.3)
	exclaim.outline_size = 30
	exclaim.outline_modulate = Color(0.85, 0.15, 0.2)
	exclaim.visible = false
	add_child(exclaim)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 35.0
	add_child(cam)
	cam.make_current()

	# latar pusaran sihir (di belakang gadis saat transformasi)
	var q0 := QuadMesh.new()
	q0.size = Vector2(60, 60)
	bg_quad = MeshInstance3D.new()
	bg_quad.mesh = q0
	var bgm := ShaderMaterial.new()
	bgm.shader = load("res://shaders/magic_bg.gdshader")
	bg_quad.material_override = bgm
	bg_quad.position = Vector3(0, 0, -14)
	bg_quad.visible = false
	cam.add_child(bg_quad)

	title = Label3D.new()
	title.text = "GADIS\nBINTANG"
	title.font_size = 110
	title.pixel_size = 0.0019
	title.shaded = false
	title.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	title.modulate = Color(1.0, 0.92, 0.25)
	title.outline_size = 26
	title.outline_modulate = Color(0.72, 0.1, 0.38)
	title.line_spacing = -10.0
	title.position = Vector3(0.0, 0.24, -1.0)
	title.visible = false
	cam.add_child(title)

	end_label = Label3D.new()
	end_label.text = "BERSAMBUNG..."
	end_label.font_size = 56
	end_label.pixel_size = 0.0014
	end_label.shaded = false
	end_label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	end_label.modulate = Color(1, 1, 1)
	end_label.outline_size = 14
	end_label.outline_modulate = Color(0.2, 0.1, 0.3)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	end_label.position = Vector3(0.0, -0.36, -1.0)
	end_label.visible = false
	cam.add_child(end_label)

	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var post := MeshInstance3D.new()
	post.mesh = q
	post.extra_cull_margin = 16384.0
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/anime90_post.gdshader")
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


func _note(semi: float) -> float:
	return 523.25 * pow(2.0, semi / 12.0)


func _bell(f: float, d: float, decay: float) -> float:
	return (sin(TAU * f * d) + 0.45 * sin(TAU * f * 2.01 * d) + 0.2 * sin(TAU * f * 3.02 * d)) * exp(-d * decay)


func _sample(tt: float) -> float:
	var s := 0.0
	var pent: Array[int] = [0, 2, 4, 7, 9]

	# jingle riang saat berlari: arpeggio pentatonik + bas
	if tt < 6.0:
		var step := floorf(tt * 6.0)
		var d := tt - step / 6.0
		var seq: Array[int] = [0, 4, 7, 9, 7, 4, 12, 9]
		var semi := float(seq[int(step) % 8])
		var f := _note(semi)
		s += (sin(TAU * f * d) + 0.3 * sin(TAU * f * 2.0 * d)) * exp(-d * 5.0) * 0.11
		if int(step) % 4 == 0:
			s += sin(TAU * _note(semi - 24.0) * d) * exp(-d * 4.0) * 0.12
	# langkah kaki ringan
	if tt >= 0.4 and tt < 4.5:
		var dd := fposmod(tt - 0.4, 0.25)
		s += sin(TAU * 190.0 * dd) * exp(-dd * 45.0) * 0.1

	# bintang jatuh: desir naik
	if tt >= 4.6 and tt < 6.0:
		var u := (tt - 4.6) / 1.4
		var n := randf() - 0.5
		lp_noise += (n - lp_noise) * (0.05 + 0.5 * u)
		s += lp_noise * sin(u * PI) * 0.5
		s += sin(TAU * (700.0 + 1400.0 * u) * (tt - 4.6)) * sin(u * PI) * 0.06
	# "!" terkejut
	if tt >= 5.5 and tt < 5.8:
		var d2 := tt - 5.5
		s += sin(TAU * (520.0 + 900.0 * d2) * d2) * exp(-d2 * 6.0) * 0.22

	# transformasi: arpeggio menanjak + lonceng berkilau + dengung
	if tt >= 7.3 and tt < 11.0:
		var k := floorf((tt - 7.3) * 11.0)
		var d3 := (tt - 7.3) - k / 11.0
		var semi2 := float(pent[int(k) % 5] + 12 * (int(k) / 5 % 3))
		s += _bell(_note(semi2 + 12.0), d3, 7.0) * 0.1
		var cell := floorf(tt * 14.0)
		if _hash(cell) > 0.55:
			var d4 := tt - cell / 14.0
			s += _bell(_note(float(pent[int(_hash(cell + 9.0) * 5.0) % 5] + 24)), d4, 9.0) * 0.07
		s += sin(TAU * 392.0 * tt) * (0.5 + 0.5 * sin(tt * 40.0)) * 0.03
	# desau kilat
	for c in [7.3, 9.1, 11.0]:
		var df: float = tt - c
		if df >= 0.0 and df < 0.5:
			s += (randf() - 0.5) * exp(-df * 9.0) * 0.45

	# akord kemenangan di pose akhir
	if tt >= 11.0 and tt < 13.5:
		var d5 := tt - 11.0
		for semi3 in [0.0, 4.0, 7.0, 12.0]:
			s += _bell(_note(semi3), d5, 1.8) * 0.06
	# judul muncul
	if tt >= 12.3 and tt < 13.5:
		s += _bell(_note(19.0), tt - 12.3, 3.0) * 0.1
	# penutup lembut
	if tt >= 14.2:
		s += _bell(_note(24.0), tt - 14.2, 3.0) * 0.07
	return clampf(s, -1.0, 1.0)


# ---------------------------------------------------------------- animasi

func _update(time: float) -> void:
	var fi := int(floorf(time * 8.0))
	var ta := float(fi) / 8.0 # animasi karakter 8 fps (hemat frame)
	var cam_x := RUN_SPEED * minf(time, 4.5)

	# --- adegan: jalan sirna saat transformasi
	var magic := time >= 7.3 and time < 11.0
	scenery.visible = not magic
	bg_quad.visible = magic

	# --- pose dasar (diisi per fase)
	var yaw := PI
	var gx := GX
	var yoff := 0.0
	var l_leg := 0.0
	var r_leg := 0.0
	var l_arm_x := 0.0
	var r_arm_x := 0.0
	var l_arm_z := 0.05
	var r_arm_z := -0.05
	var leg_spread := 0.0
	var head_pitch := 0.0
	var lean := 0.0
	var wind := 0.9
	var mouth_open := 1.0
	var sparkle_eyes := false

	if time < 4.5:
		# berlari ke kanan: siklus 4 pose pada 8 fps
		var f := fi % 4
		var swing: float = [0.9, 0.0, -0.9, 0.0][f]
		yaw = -PI * 0.5
		gx = cam_x + 0.8
		yoff = [0.0, 0.06, 0.0, 0.06][f]
		l_leg = swing
		r_leg = -swing
		l_arm_x = -swing * 0.9
		r_arm_x = swing * 0.9
		l_arm_z = 0.15
		r_arm_z = -0.15
		lean = -0.16
		wind = 1.25 + 0.12 * float(f % 2)
		head_pitch = 0.05
	elif time < 6.7:
		var shock := smoothstep(5.5, 5.7, time)
		head_pitch = 0.25 * smoothstep(4.6, 5.0, time)
		l_arm_x = 0.3 * shock
		r_arm_x = 0.3 * shock
		l_arm_z = 0.05 + 0.5 * shock
		r_arm_z = -0.05 - 0.5 * shock
		sparkle_eyes = time >= 5.5
		mouth_open = 1.0 + 4.0 * shock
		wind = 0.5
	elif time < 7.3:
		var up := smoothstep(6.7, 7.0, time)
		l_arm_x = 2.7 * up
		r_arm_x = 2.7 * up
		head_pitch = 0.35
		sparkle_eyes = true
		mouth_open = 3.0
		wind = 0.6
	elif time < 11.0:
		var spin := PI + TAU * 3.0 * smoothstep(7.3, 10.5, time)
		yaw = floorf(spin / (TAU / 16.0)) * (TAU / 16.0)
		yoff = 0.55 * smoothstep(7.3, 8.0, time) * (1.0 - smoothstep(10.2, 10.9, time))
		var open := smoothstep(7.3, 7.8, time) * (1.0 - smoothstep(10.3, 10.8, time))
		l_arm_z = -0.05 - 2.0 * open
		r_arm_z = 0.05 + 2.0 * open
		l_arm_x = 0.3 * open
		r_arm_x = 0.3 * open
		l_leg = 0.25 * open
		r_leg = 0.25 * open
		head_pitch = 0.15
		sparkle_eyes = true
		mouth_open = 1.0 + 2.0 * open
		wind = 0.4 + 0.8 * open
	else:
		# pose akhir: menunjuk ke kamera, kaki melebar, rambut tertiup angin
		var pose := smoothstep(11.0, 11.3, time)
		r_arm_x = 1.75 * pose
		r_arm_z = -0.05 - 0.15 * pose
		l_arm_z = -0.05 - 0.55 * pose
		leg_spread = 0.2 * pose
		head_pitch = 0.1
		sparkle_eyes = true
		mouth_open = 1.0 + 4.0 * smoothstep(11.2, 11.5, time) * (1.0 - smoothstep(13.2, 13.5, time))
		wind = 1.2 + 0.12 * float(fi % 2)
		yaw = PI

	girl.position = Vector3(gx, 0.015 + yoff, 0.0)
	girl.rotation.y = yaw
	upper.rotation.x = lean
	leg_l.rotation.x = l_leg
	leg_r.rotation.x = r_leg
	leg_l.rotation.z = -leg_spread
	leg_r.rotation.z = leg_spread
	arm_l.rotation.x = l_arm_x
	arm_r.rotation.x = r_arm_x
	arm_l.rotation.z = l_arm_z
	arm_r.rotation.z = r_arm_z
	head.rotation.x = head_pitch
	pony.rotation.x = -wind
	pony.rotation.z = 0.06 * sin(ta * 9.0)
	for i in range(locks.size()):
		locks[i].rotation.x = -(0.3 + wind * 0.35)
		locks[i].rotation.z = 0.05 * sin(ta * 7.0 + i)
	skirt.scale = Vector3(1.0 + 0.04 * sin(ta * 11.0), 1.0, 1.0 + 0.04 * sin(ta * 9.0))
	mouth.scale = Vector3(1.0 + (mouth_open - 1.0) * 0.5, mouth_open, 1.0)
	var blink := 0.1 if fposmod(ta, 3.2) < 0.13 else 1.0
	for e in irises:
		e.scale.y = (1.3 if not sparkle_eyes else 1.55) * blink
	for sh in shines:
		sh.scale = Vector3.ONE * (3.0 if sparkle_eyes else 1.0)

	# --- roti: digigit saat berlari, lalu jatuh
	bread.visible = time < 5.5
	bread_drop.visible = time >= 5.5
	if bread_drop.visible:
		var fall := clampf((time - 5.5) / 0.55, 0.0, 1.0)
		bread_drop.position = Vector3(GX + 0.1, lerpf(1.45, 0.1, fall * fall), 0.3)
		bread_drop.rotation = Vector3(fall * 5.0, fall * 3.0, fall * 2.0)

	# --- penampilan penyihir setelah kilat kedua
	var changed := time >= 9.1
	hair_m.set_shader_parameter("albedo_color", Color(1.0, 0.82, 0.3) if changed else Color(0.2, 0.17, 0.4))
	skirt_m.set_shader_parameter("albedo_color", Color(1.0, 0.35, 0.55) if changed else Color(0.25, 0.32, 0.7))
	shirt_m.set_shader_parameter("albedo_color", Color(1.0, 0.92, 0.96) if changed else Color(0.98, 0.98, 1.0))
	ribbon_m.set_shader_parameter("albedo_color", Color(0.3, 0.55, 1.0) if changed else Color(0.95, 0.25, 0.3))
	shoe_m.set_shader_parameter("albedo_color", Color(0.95, 0.25, 0.3) if changed else Color(0.5, 0.3, 0.25))
	for ex in extras:
		ex.visible = changed

	# --- bintang jatuh dan ekornya
	var star_on := time >= 4.6 and time < 7.3
	star.visible = star_on
	if star_on:
		star.position = _star_pos(time)
		star.rotation.z = time * 3.0
		star.scale = Vector3.ONE * (3.0 if time < 6.7 else 0.7)
	for i in range(star_trail.size()):
		var tt := time - (i + 1) * 0.045
		star_trail[i].visible = star_on and tt >= 4.6
		if star_trail[i].visible:
			star_trail[i].position = _star_pos(tt)
			star_trail[i].rotation.z = tt * 3.0
			star_trail[i].scale = Vector3.ONE * (3.0 if tt < 6.7 else 0.7)

	# --- cincin dan kilau di sekitar gadis
	var body := Vector3(GX, 1.0 + yoff, 0.0)
	for i in range(rings.size()):
		var ro := rings[i]
		ro.visible = magic
		ro.position = body
		ro.rotation = Vector3(0.9 * (i + 1) * 0.6, time * (2.0 + i), 0.5 * i + time * 1.3)
	for i in range(sparkles.size()):
		var sp := sparkles[i]
		var show := magic or time >= 11.0
		sp.visible = show
		if show:
			var ph: float = sp.get_meta("ph")
			var ang := ph + time * (0.8 + 0.1 * float(i % 4))
			var rad := 0.55 + 0.9 * _hash(ph)
			sp.position = body + Vector3(cos(ang) * rad, sin(ph * 3.0 + time * 1.5) * 1.0, sin(ang) * rad * 0.6 + 0.4)
			sp.rotation.z = time * 2.0 + ph
			var pulse := 0.5 + 0.5 * sin(time * 6.0 + ph * 2.0)
			sp.scale = Vector3.ONE * (0.4 + 1.2 * pulse)

	# --- tanda seru
	exclaim.visible = time >= 5.5 and time < 6.7
	exclaim.position = Vector3(GX + 0.45, 2.35 + 0.03 * sin(time * 30.0), 0.3)
	exclaim.scale = Vector3.ONE * (0.2 + 0.8 * smoothstep(5.5, 5.62, time))

	# --- judul dan penutup
	title.visible = time >= 12.3
	var pop := smoothstep(12.3, 12.55, time)
	var settle := 1.0 + 0.25 * sin(clampf((time - 12.3) / 0.4, 0.0, 1.0) * PI)
	title.scale = Vector3.ONE * pop * settle
	end_label.visible = time >= 14.0

	# --- kamera
	if time < 4.5:
		cam.fov = 34.0
		cam.position = Vector3(cam_x, 0.95, 5.0)
		cam.look_at(Vector3(cam_x + 0.15, 0.85, 0.0))
	elif time < 6.0:
		cam.fov = 55.0
		cam.position = Vector3(GX, 1.2, 4.0)
		cam.look_at(Vector3(GX + 1.0, 8.0, -18.0))
	elif time < 6.7:
		cam.fov = 30.0
		cam.position = Vector3(GX, 1.55, 3.0)
		cam.look_at(Vector3(GX, 1.55, 0.0))
	elif time < 11.0:
		cam.fov = 36.0
		cam.position = Vector3(GX, 1.25, lerpf(5.4, 4.5, smoothstep(6.7, 11.0, time)))
		cam.look_at(Vector3(GX, 1.2 + 0.4 * yoff, 0.0))
	else:
		cam.fov = 48.0
		cam.position = Vector3(GX + 0.4, 0.45, 2.9)
		cam.look_at(Vector3(GX, 2.4, 0.0))

	# --- kelopak sakura melayang
	for p in petals:
		var sd: float = p.get_meta("seed")
		var px := cam.position.x - 9.0 + fposmod(sd * 4.7 - time * 0.9, 18.0)
		var py := 5.5 - fposmod(sd * 1.9 + time * 0.8, 6.0)
		var pz := 2.0 - fposmod(sd * 2.3, 9.0) + 0.5 * sin(time * 1.5 + sd)
		p.position = Vector3(px, py, pz)
		p.rotation = Vector3(time * 2.0 + sd, time * 1.3, sd)
		p.visible = not magic

	# --- efek layar
	var flash := maxf(_tri(time, 7.3, 0.2), maxf(_tri(time, 9.1, 0.15), _tri(time, 11.0, 0.25)))
	post_mat.set_shader_parameter("flash", flash)
	post_mat.set_shader_parameter("speed_lines", 1.0 if (time >= 11.2 and time < 14.2) else 0.0)
	post_mat.set_shader_parameter("fade_white", smoothstep(14.4, 15.0, time))
	post_mat.set_shader_parameter("fade_black", 1.0 - smoothstep(0.0, 0.4, time))
