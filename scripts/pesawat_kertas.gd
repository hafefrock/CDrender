extends Node3D
## "Pesawat Kertas" - animasi 3D gaya ilustrasi anime, 15 detik.
## Semua objek (termasuk karakter) dibuat lewat kode.
##
##   0-4.5 dtk   Gadis berdiri di atap gedung saat matahari terbenam, memegang pesawat kertas.
##   4.5-8 dtk   Close-up wajah, ia tersenyum, lalu melempar pesawat.
##   8-12.3 dtk  Kamera mengikuti pesawat terbang melintasi kota.
##   12.3-15 dtk Gadis melambai dengan senang, layar memudar.

const DURATION := 15.0
const GIRL_POS := Vector3(0, 0, -1.5)
const RELEASE_T := 8.0
const FLIGHT := 6.4
const HAND := 0.47
const SKIN := Color(0.97, 0.79, 0.68)

var t := 0.0
var toon_shader: Shader
var outline_mat: ShaderMaterial
var outline_box_mat: ShaderMaterial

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
var mouth: MeshInstance3D
var plane: MeshInstance3D
var trail: Array[MeshInstance3D] = []
var plane_p0: Vector3
var cam: Camera3D
var fade: ColorRect


func _ready() -> void:
	# Untuk uji: godot ... -- start=5.0 (mulai dari detik tertentu)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("start="):
			t = float(a.substr(6))
	toon_shader = load("res://shaders/toon.gdshader")
	outline_mat = ShaderMaterial.new()
	outline_mat.shader = load("res://shaders/outline.gdshader")
	outline_box_mat = ShaderMaterial.new()
	outline_box_mat.shader = outline_mat.shader
	outline_box_mat.set_shader_parameter("box_mode", true)

	# titik awal pesawat = posisi tangan kanan saat dilepas
	var a8 := lerpf(deg_to_rad(-70.0), deg_to_rad(150.0), smoothstep(7.7, 8.05, RELEASE_T))
	plane_p0 = GIRL_POS + Vector3(0.22, 1.12, 0.0) + HAND * Vector3(0.0, -cos(a8), -sin(a8))

	_build_environment()
	_build_roof()
	_build_city()
	_build_clouds()
	_build_girl()
	_build_plane()
	_build_camera()
	_build_post()
	_update(t)


func _process(delta: float) -> void:
	t += delta
	_update(t)
	if t >= DURATION:
		get_tree().quit()


# ---------------------------------------------------------------- helper

func _mat(color: Color, _rough := 0.7, emit := 0.0, emit_color := Color.BLACK, outline := false, box := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = toon_shader
	m.set_shader_parameter("albedo_color", color)
	m.set_shader_parameter("emission_color", emit_color)
	m.set_shader_parameter("emission_energy", emit)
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


func _capsule(parent: Node, radius: float, height: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	return _add(parent, c, pos, m)


func _sphere(parent: Node, radius: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	return _add(parent, s, pos, m)


func _cylinder(parent: Node, radius: float, height: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	return _add(parent, c, pos, m)


# ---------------------------------------------------------------- dunia

func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.35, 0.7)
	sky_mat.sky_horizon_color = Color(1.0, 0.62, 0.5)
	sky_mat.ground_horizon_color = Color(1.0, 0.62, 0.5)
	sky_mat.ground_bottom_color = Color(0.45, 0.3, 0.45)
	sky_mat.sun_angle_max = 25.0
	sky_mat.sun_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.58, 0.86)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Matahari rendah di depan gadis (arah -Z), menyinari wajahnya dari depan
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-8, 205, 0)
	sun.light_color = Color(1.0, 0.72, 0.52)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)


func _build_roof() -> void:
	var concrete := _mat(Color(0.8, 0.76, 0.82), 0.9, 0.0, Color.BLACK, true, true)
	_box(self, Vector3(16, 0.4, 11), Vector3(0, -0.2, 0), concrete)

	var metal := _mat(Color(0.3, 0.33, 0.48), 0.5)
	for i in range(-8, 9):
		_box(self, Vector3(0.05, 1.1, 0.05), Vector3(i * 0.9, 0.55, -3.4), metal)
	_box(self, Vector3(16, 0.05, 0.05), Vector3(0, 1.1, -3.4), metal)
	_box(self, Vector3(16, 0.04, 0.04), Vector3(0, 0.55, -3.4), metal)

	# tangki air
	var tank := _mat(Color(0.7, 0.72, 0.82), 0.6, 0.0, Color.BLACK, true)
	_cylinder(self, 0.9, 1.5, Vector3(6.4, 1.5, -1.6), tank)
	for lx in [-0.6, 0.6]:
		for lz in [-0.6, 0.6]:
			_cylinder(self, 0.05, 0.75, Vector3(6.4 + lx, 0.375, -1.6 + lz), metal)

	# rumah tangga + pintu
	_box(self, Vector3(2.4, 2.7, 2.2), Vector3(-4.8, 1.35, 2.0), _mat(Color(0.9, 0.78, 0.7), 0.85, 0.0, Color.BLACK, true, true))
	_box(self, Vector3(0.9, 1.9, 0.06), Vector3(-4.8, 0.95, 0.89), _mat(Color(0.25, 0.42, 0.5), 0.5))

	# pot tanaman
	_cylinder(self, 0.22, 0.3, Vector3(-2.4, 0.15, -2.7), _mat(Color(0.85, 0.5, 0.38), 0.8, 0.0, Color.BLACK, true))
	_sphere(self, 0.32, Vector3(-2.4, 0.58, -2.7), _mat(Color(0.4, 0.68, 0.5), 0.9, 0.0, Color.BLACK, true))


func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var near_col: Array[Color] = [
		Color(0.62, 0.45, 0.66), Color(0.5, 0.46, 0.74), Color(0.78, 0.5, 0.62), Color(0.46, 0.52, 0.74),
	]
	var haze := Color(0.98, 0.66, 0.62)
	for layer in range(7):
		var z := -14.0 - layer * 11.0
		var k := float(layer) / 6.0
		var x := -70.0
		while x < 70.0:
			var w := rng.randf_range(5.0, 10.0)
			var top := rng.randf_range(-12.0, -2.0) + layer * 1.0
			if layer >= 3 and rng.randf() < 0.25:
				top += rng.randf_range(4.0, 10.0) + layer * 2.0
			var h := top + 45.0
			var col: Color = near_col[rng.randi() % near_col.size()].lerp(haze, pow(k, 0.8) * 0.8)
			var m := _mat(col, 0.9, 0.0, Color.BLACK, true, true)
			m.set_shader_parameter("window_grid", Vector2(float(int(w / 1.7)), float(int(h / 2.4))))
			m.set_shader_parameter("window_dark", Color(0.4, 0.42, 0.65).lerp(haze, k * 0.7))
			m.set_shader_parameter("window_lit_ratio", 0.22 - k * 0.1)
			_box(self, Vector3(w, h, 8.0), Vector3(x + w * 0.5, top - h * 0.5, z), m)
			x += w + rng.randf_range(0.3, 1.5)
	# dasar kota (supaya celah antar gedung tidak kosong)
	_box(self, Vector3(500, 1, 400), Vector3(0, -45.5, -100), _mat(Color(0.55, 0.4, 0.55), 1.0))


func _build_clouds() -> void:
	var cloud := _mat(Color(1.0, 0.86, 0.84), 0.9, 0.9, Color(1.0, 0.8, 0.78))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in range(10):
		var cx := rng.randf_range(-80.0, 80.0)
		var cy := rng.randf_range(8.0, 30.0)
		var cz := rng.randf_range(-150.0, -105.0)
		for j in range(5):
			var s := _sphere(self, rng.randf_range(4.0, 7.0), Vector3(cx + j * 4.5, cy + rng.randf_range(-1.0, 1.0), cz), cloud)
			s.scale = Vector3(1.8, 0.5, 0.8)
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- karakter

func _build_girl() -> void:
	var skin := _mat(SKIN, 0.6, 0.0, Color.BLACK, true)
	var shirt := _mat(Color(0.97, 0.97, 1.0), 0.6, 0.0, Color.BLACK, true)
	var skirt_m := _mat(Color(0.27, 0.32, 0.64), 0.7, 0.0, Color.BLACK, true)
	var hair_m := _mat(Color(0.22, 0.18, 0.4), 0.5, 0.0, Color.BLACK, true)
	var ribbon_m := _mat(Color(0.92, 0.25, 0.32), 0.5, 0.0, Color.BLACK, true)
	var shoe_m := _mat(Color(0.5, 0.3, 0.25), 0.6, 0.0, Color.BLACK, true, true)
	var iris_m := _mat(Color(0.26, 0.4, 0.68))
	var lash_m := _mat(Color(0.14, 0.09, 0.22))
	var shine := _mat(Color.WHITE, 0.3, 1.5, Color.WHITE)
	var blush := _mat(Color(1.0, 0.55, 0.62), 0.5, 0.4, Color(1.0, 0.5, 0.6))
	var mouth_m := _mat(Color(0.78, 0.28, 0.34))

	var girl := Node3D.new()
	girl.position = GIRL_POS + Vector3(0, 0.015, 0)
	add_child(girl)

	upper = Node3D.new()
	upper.position = Vector3(0, 0.62, 0)
	girl.add_child(upper)
	_capsule(upper, 0.17, 0.56, Vector3(0, 0.3, 0), shirt)
	_cylinder(upper, 0.05, 0.12, Vector3(0, 0.62, 0), skin)
	# pita di dada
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
		var lash := _box(head, Vector3(0.14, 0.014, 0.02), Vector3(0.115 * sx, 0.08, -0.287), lash_m)
		lash.rotation_degrees = Vector3(0, 0, 12.0 * sx)
		_sphere(head, 0.02, Vector3(0.115 * sx + 0.02, 0.03, -0.31), shine)
		_sphere(head, 0.01, Vector3(0.115 * sx - 0.018, -0.04, -0.308), shine)
		var cheek := _sphere(head, 0.045, Vector3(0.18 * sx, -0.075, -0.245), blush)
		cheek.scale = Vector3(1.2, 0.6, 0.3)
	mouth = _box(head, Vector3(0.05, 0.012, 0.01), Vector3(0, -0.12, -0.28), mouth_m)

	# kuncir
	pony = Node3D.new()
	pony.position = Vector3(0, 0.14, 0.27)
	head.add_child(pony)
	_capsule(pony, 0.06, 0.5, Vector3(0, -0.25, 0), hair_m)
	_sphere(pony, 0.055, Vector3.ZERO, ribbon_m)

	# lengan
	arm_l = _make_arm(-1.0, shirt, skin)
	arm_r = _make_arm(1.0, shirt, skin)

	# kaki
	var sock_m := _mat(Color(0.97, 0.97, 1.0), 0.6, 0.0, Color.BLACK, true)
	leg_l = _make_leg(-1.0, girl, skin, sock_m, shoe_m)
	leg_r = _make_leg(1.0, girl, skin, sock_m, shoe_m)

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


func _make_leg(sx: float, girl: Node3D, skin: Material, sock: Material, shoe: Material) -> Node3D:
	var leg := Node3D.new()
	leg.position = Vector3(0.09 * sx, 0.62, 0)
	girl.add_child(leg)
	_capsule(leg, 0.05, 0.6, Vector3(0, -0.3, 0), skin)
	_capsule(leg, 0.056, 0.3, Vector3(0, -0.47, 0), sock)
	_box(leg, Vector3(0.13, 0.07, 0.22), Vector3(0, -0.6, -0.04), shoe)
	return leg


func _build_plane() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := Vector3(0, 0.0, -0.45)
	var b := Vector3(0, 0.04, 0.25)
	var l := Vector3(-0.3, -0.02, 0.25)
	var r := Vector3(0.3, -0.02, 0.25)
	var k := Vector3(0, -0.13, 0.22)
	var tris := [[n, l, b], [n, b, r], [n, k, b]]
	for tri in tris:
		st.add_vertex(tri[0])
		st.add_vertex(tri[1])
		st.add_vertex(tri[2])
		st.add_vertex(tri[0])
		st.add_vertex(tri[2])
		st.add_vertex(tri[1])
	st.generate_normals()
	plane = MeshInstance3D.new()
	plane.mesh = st.commit()
	plane.material_override = _mat(Color(0.99, 0.98, 1.0), 0.6)
	plane.scale = Vector3(1.4, 1.4, 1.4)
	add_child(plane)

	var spark := _mat(Color(1.0, 0.95, 0.8), 0.5, 1.4, Color(1.0, 0.92, 0.7))
	for i in range(16):
		var s := _sphere(self, 0.012 + 0.05 * (1.0 - float(i) / 18.0), Vector3.ZERO, spark)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trail.append(s)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 52.0
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fade)


func _build_post() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var post := MeshInstance3D.new()
	post.mesh = q
	post.extra_cull_margin = 16384.0
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/post.gdshader")
	m.render_priority = 100
	post.material_override = m
	cam.add_child(post)
	post.position = Vector3(0, 0, -1)


# ---------------------------------------------------------------- animasi

func _plane_pos(tt: float) -> Vector3:
	var u := (tt - RELEASE_T) / FLIGHT
	return plane_p0 + Vector3(5.0 * sin(u * 2.6), 5.5 * sin(u * PI * 0.9), -52.0 * u)


func _update(time: float) -> void:
	# --- lengan kanan: pegang pesawat, ayun ke belakang, lempar, turun, lalu melambai
	var arm_x := lerpf(deg_to_rad(60.0), deg_to_rad(-70.0), smoothstep(6.9, 7.7, time))
	arm_x = lerpf(arm_x, deg_to_rad(150.0), smoothstep(7.7, 8.05, time))
	arm_x = lerpf(arm_x, 0.0, smoothstep(8.6, 9.6, time))
	var wave := smoothstep(12.6, 13.1, time) * (1.0 - smoothstep(14.4, 14.9, time))
	arm_r.rotation.x = arm_x * (1.0 - wave)
	arm_r.rotation.z = wave * deg_to_rad(125.0 + sin((time - 12.6) * 10.0) * 20.0)
	arm_l.rotation.x = sin(time * 1.5) * 0.03
	arm_l.rotation.z = 0.05

	# --- kepala: menunduk melihat pesawat, lalu menengadah mengikuti pesawat
	var pitch := lerpf(-0.3, 0.1, smoothstep(2.5, 4.5, time))
	pitch = lerpf(pitch, 0.25, smoothstep(8.0, 8.8, time))
	head.rotation.x = pitch
	head.rotation.y = 0.12 * sin(time * 0.9)

	# --- ekspresi: berkedip, tersenyum, lalu mata menyipit senang
	var happy := smoothstep(12.6, 13.2, time)
	var smile := maxf(smoothstep(5.5, 6.5, time) * 0.5, happy)
	var blink := 0.1 if fmod(time, 3.4) < 0.12 else 1.0
	for e in irises:
		e.scale.y = lerpf(1.3, 0.5, happy) * blink
	mouth.scale = Vector3(lerpf(1.0, 1.9, smile), lerpf(1.0, 1.6, smile), 1.0)

	# --- angin: kuncir, helai rambut, dan rok bergerak
	pony.rotation.x = -(0.9 + 0.12 * sin(time * 3.1) + 0.06 * sin(time * 7.3))
	pony.rotation.z = 0.08 * sin(time * 2.3)
	for i in range(locks.size()):
		locks[i].rotation.x = -(0.45 + 0.1 * sin(time * 3.4 + i * 1.7))
		locks[i].rotation.z = 0.06 * sin(time * 2.7 + i)
	skirt.scale = Vector3(1.0 + 0.02 * sin(time * 4.0), 1.0, 1.0 + 0.02 * sin(time * 4.7))

	# --- pesawat kertas
	if time < RELEASE_T:
		plane.position = arm_r.to_global(Vector3(0, -HAND, 0)) + Vector3(0, 0.03, 0)
		plane.rotation = Vector3(0.3, 0, 0)
	else:
		var p := _plane_pos(time)
		plane.position = p
		plane.look_at(_plane_pos(time + 0.05))
		plane.rotate_object_local(Vector3(0, 0, 1), sin(time * 2.0) * 0.25)
	for i in range(trail.size()):
		var tt := time - (i + 1) * 0.07
		trail[i].visible = tt >= RELEASE_T
		if trail[i].visible:
			trail[i].position = _plane_pos(tt) + Vector3(0, -0.02, 0.1)

	# --- kamera: 4 shot
	if time < 4.5:
		var u := smoothstep(0.0, 4.5, time)
		cam.position = Vector3(4.2, 1.5, 3.2).lerp(Vector3(2.6, 1.45, 1.0), u)
		cam.look_at(Vector3(0.0, 1.4, -2.2))
	elif time < RELEASE_T:
		var u2 := smoothstep(4.5, RELEASE_T, time)
		cam.position = Vector3(0.7, 1.62, -3.0).lerp(Vector3(0.35, 1.6, -2.55), u2)
		cam.look_at(Vector3(0.0, 1.55, -1.5))
	elif time < 12.3:
		var c := time - 0.6 * smoothstep(RELEASE_T, 9.5, time)
		cam.position = _plane_pos(c) + Vector3(2.0, 0.9, 4.5)
		cam.look_at(_plane_pos(time) + Vector3(-0.8, -0.2, 0.0))
	else:
		var u3 := smoothstep(12.3, 15.0, time)
		cam.position = Vector3(0.9, 0.85, -3.3).lerp(Vector3(0.4, 1.25, -2.9), u3)
		cam.look_at(Vector3(0.0, 1.45, -1.5))

	# --- fade masuk dan keluar
	fade.color.a = maxf(1.0 - smoothstep(0.0, 0.6, time), smoothstep(14.2, 15.0, time))
