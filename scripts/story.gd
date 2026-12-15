extends Node3D
## "Kurir Kecil" - animasi 3D modern 15 detik. Semua objek dibuat lewat kode.
##
## Alur cerita:
##   0-5 dtk   Robot kurir berjalan membawa paket menyusuri jalan kota sore hari.
##   5-10 dtk  Robot tiba di depan pintu, membungkuk, meletakkan paket.
##   10-15 dtk Lampu rumah menyala, robot menoleh ke kamera dan melambai.

const DURATION := 15.0
const DOOR_X := 6.0
const SIDEWALK_Y := 0.08
const ROBOT_Z := -2.4
const PLACE_POS := Vector3(6.0, 0.29, -3.05)

var t := 0.0
var robot: Node3D
var upper: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var package: Node3D
var car: Node3D
var wheels: Array[Node3D] = []
var cam: Camera3D
var fade: ColorRect
var window_mat: ShaderMaterial
var door_light: OmniLight3D
var win_dark: ShaderMaterial
var win_lit: ShaderMaterial
var toon_shader: Shader
var outline_mat: ShaderMaterial
var outline_box_mat: ShaderMaterial
var eyes: Array[MeshInstance3D] = []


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
	win_dark = _mat(Color(0.42, 0.52, 0.68), 0.2)
	win_lit = _mat(Color(1.0, 0.85, 0.55), 0.5, 1.2, Color(1.0, 0.8, 0.45))
	_build_environment()
	_build_street()
	_build_city()
	_build_house()
	_build_robot()
	_build_clouds()
	_build_car()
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
	sky_mat.sky_top_color = Color(0.25, 0.45, 0.75)
	sky_mat.sky_horizon_color = Color(1.0, 0.72, 0.5)
	sky_mat.ground_horizon_color = Color(1.0, 0.72, 0.5)
	sky_mat.ground_bottom_color = Color(0.3, 0.3, 0.35)
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# ambient ungu-biru -> bayangan berwarna seperti ilustrasi anime
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.6, 0.86)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Matahari sore: hangat, rendah, menyinari bagian depan gedung
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-14, 35, 0)
	sun.light_color = Color(1.0, 0.78, 0.55)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _build_street() -> void:
	_box(self, Vector3(90, 0.2, 40), Vector3(0, -0.1, 0), _mat(Color(0.38, 0.4, 0.5), 0.9))
	_box(self, Vector3(90, SIDEWALK_Y, 2.5), Vector3(0, SIDEWALK_Y * 0.5, -2.75), _mat(Color(0.6, 0.6, 0.63), 0.85, 0.0, Color.BLACK, true, true))
	var white := _mat(Color(0.95, 0.93, 0.85), 0.8)
	for i in range(-16, 16):
		_box(self, Vector3(1.4, 0.02, 0.12), Vector3(i * 3.0, 0.01, 2.0), white)

	var pole_mat := _mat(Color(0.2, 0.22, 0.27), 0.5)
	var lamp_mat := _mat(Color(1.0, 0.9, 0.7), 0.5, 0.6, Color(1.0, 0.85, 0.6))
	for x in [-10.0, -2.0, 11.0, 17.0]:
		_cylinder(self, 0.06, 4.2, Vector3(x, 2.1, -1.8), pole_mat)
		_sphere(self, 0.2, Vector3(x, 4.3, -1.8), lamp_mat)

	var trunk_mat := _mat(Color(0.4, 0.3, 0.25), 0.9)
	var leaf_mat := _mat(Color(0.35, 0.58, 0.42), 0.9)
	for x in [-7.0, 1.0, 13.0]:
		_cylinder(self, 0.1, 1.4, Vector3(x, 0.7, -3.4), trunk_mat)
		_sphere(self, 0.85, Vector3(x, 2.0, -3.4), leaf_mat)


func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var pal: Array[Color] = [
		Color(0.85, 0.72, 0.6), Color(0.45, 0.58, 0.75), Color(0.3, 0.4, 0.55),
		Color(0.8, 0.5, 0.42), Color(0.88, 0.82, 0.74), Color(0.5, 0.65, 0.6),
	]
	var x := -22.0
	while x < 26.0:
		var w := rng.randf_range(3.6, 6.0)
		if x < 3.4 and x + w > 3.3:
			w = 3.25 - x
			if w < 1.2:
				x = 8.6
				continue
		elif x >= 3.4 and x < 8.6:
			x = 8.6
			continue
		var h := rng.randf_range(5.0, 11.0)
		_make_building(x + w * 0.5, w, h, pal[rng.randi() % pal.size()], rng)
		x += w + 0.15

	# Siluet gedung jauh
	var far := _mat(Color(0.55, 0.62, 0.75), 1.0)
	for i in range(12):
		var h2 := rng.randf_range(10.0, 20.0)
		_box(self, Vector3(4.0, h2, 4.0), Vector3(-26.0 + i * 5.0, h2 * 0.5, -16.0), far)


func _make_building(cx: float, w: float, h: float, color: Color, rng: RandomNumberGenerator) -> void:
	_box(self, Vector3(w, h, 6.0), Vector3(cx, h * 0.5, -7.0), _mat(color, 0.85, 0.0, Color.BLACK, true, true))
	var cols := int(w / 1.3)
	var y := 2.0
	while y < h - 0.8:
		for c in range(cols):
			var wx := cx - w * 0.5 + (c + 0.5) * w / cols
			var m := win_lit if rng.randf() < 0.25 else win_dark
			var win := _box(self, Vector3(0.7, 0.9, 0.06), Vector3(wx, y, -3.98), m)
			win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		y += 1.8


func _build_house() -> void:
	_box(self, Vector3(5.0, 6.5, 6.0), Vector3(DOOR_X, 3.25, -7.0), _mat(Color(0.92, 0.82, 0.66), 0.85, 0.0, Color.BLACK, true, true))
	_box(self, Vector3(1.1, 2.1, 0.12), Vector3(DOOR_X, 1.05, -3.95), _mat(Color(0.2, 0.38, 0.42), 0.5))
	_sphere(self, 0.05, Vector3(DOOR_X + 0.38, 1.0, -3.86), _mat(Color(0.9, 0.75, 0.3), 0.3))
	_box(self, Vector3(1.8, 0.08, 0.9), Vector3(DOOR_X, 2.4, -3.55), _mat(Color(0.95, 0.5, 0.2), 0.6))

	# Jendela di atas pintu: menyala saat paket sampai
	window_mat = _mat(Color(0.14, 0.2, 0.3), 0.2, 0.0, Color(1.0, 0.8, 0.45))
	_box(self, Vector3(1.4, 1.0, 0.06), Vector3(DOOR_X, 3.6, -3.97), window_mat)
	_box(self, Vector3(1.0, 0.9, 0.06), Vector3(DOOR_X - 1.6, 4.6, -3.97), win_dark)
	_box(self, Vector3(1.0, 0.9, 0.06), Vector3(DOOR_X + 1.6, 4.6, -3.97), win_dark)

	door_light = OmniLight3D.new()
	door_light.position = Vector3(DOOR_X, 2.0, -3.0)
	door_light.light_color = Color(1.0, 0.8, 0.5)
	door_light.omni_range = 7.0
	door_light.light_energy = 0.0
	add_child(door_light)


func _build_robot() -> void:
	var white := _mat(Color(0.96, 0.95, 0.98), 0.35, 0.0, Color.BLACK, true)
	var dark := _mat(Color(0.22, 0.24, 0.34), 0.5, 0.0, Color.BLACK, true)
	var face := _mat(Color(0.1, 0.12, 0.22), 0.3, 0.0, Color.BLACK, true)
	var eye_mat := _mat(Color(0.1, 0.1, 0.1), 0.3, 2.2, Color(0.35, 0.95, 1.0))
	var shine := _mat(Color.WHITE, 0.3, 1.5, Color.WHITE)
	var blush := _mat(Color(1.0, 0.55, 0.65), 0.5, 0.5, Color(1.0, 0.5, 0.6))
	var orange := _mat(Color(0.98, 0.55, 0.15), 0.5, 0.0, Color.BLACK, true)
	var orange_box := _mat(Color(0.98, 0.55, 0.15), 0.5, 0.0, Color.BLACK, true, true)

	robot = Node3D.new()
	add_child(robot)

	upper = Node3D.new()
	upper.position = Vector3(0, 0.7, 0)
	robot.add_child(upper)
	_capsule(upper, 0.28, 0.8, Vector3(0, 0.32, 0), white)
	_box(upper, Vector3(0.3, 0.16, 0.04), Vector3(0, 0.38, -0.27), orange_box)

	# Kepala besar (proporsi chibi) dengan layar wajah, mata besar, dan pipi merona
	_sphere(upper, 0.42, Vector3(0, 1.12, 0), white)
	var plate := _sphere(upper, 0.34, Vector3(0, 1.1, -0.27), face)
	plate.scale = Vector3(1.0, 0.85, 0.5)
	for sx in [-1.0, 1.0]:
		var eye := _sphere(upper, 0.07, Vector3(0.13 * sx, 1.12, -0.44), eye_mat)
		eye.scale = Vector3(0.85, 1.25, 0.45)
		eyes.append(eye)
		_sphere(upper, 0.022, Vector3(0.115 * sx, 1.17, -0.465), shine)
		var cheek := _sphere(upper, 0.05, Vector3(0.22 * sx, 1.04, -0.41), blush)
		cheek.scale = Vector3(1.2, 0.7, 0.3)
		var ear := _cylinder(upper, 0.14, 0.08, Vector3(0.43 * sx, 1.12, 0), orange)
		ear.rotation_degrees = Vector3(0, 0, 90)
	_cylinder(upper, 0.015, 0.22, Vector3(0, 1.64, 0), dark)
	_sphere(upper, 0.05, Vector3(0, 1.77, 0), eye_mat)

	arm_l = Node3D.new()
	arm_l.position = Vector3(-0.4, 0.55, 0)
	upper.add_child(arm_l)
	_capsule(arm_l, 0.075, 0.6, Vector3(0, -0.3, 0), white)
	_sphere(arm_l, 0.095, Vector3(0, -0.56, 0), orange)
	arm_r = Node3D.new()
	arm_r.position = Vector3(0.4, 0.55, 0)
	upper.add_child(arm_r)
	_capsule(arm_r, 0.075, 0.6, Vector3(0, -0.3, 0), white)
	_sphere(arm_r, 0.095, Vector3(0, -0.56, 0), orange)

	leg_l = Node3D.new()
	leg_l.position = Vector3(-0.17, 0.7, 0)
	robot.add_child(leg_l)
	_capsule(leg_l, 0.09, 0.7, Vector3(0, -0.35, 0), dark)
	_box(leg_l, Vector3(0.2, 0.1, 0.32), Vector3(0, -0.66, -0.05), orange_box)
	leg_r = Node3D.new()
	leg_r.position = Vector3(0.17, 0.7, 0)
	robot.add_child(leg_r)
	_capsule(leg_r, 0.09, 0.7, Vector3(0, -0.35, 0), dark)
	_box(leg_r, Vector3(0.2, 0.1, 0.32), Vector3(0, -0.66, -0.05), orange_box)

	# Paket (dikontrol dari _update, bukan anak robot)
	package = Node3D.new()
	add_child(package)
	_box(package, Vector3(0.62, 0.42, 0.42), Vector3.ZERO, orange_box)
	var ribbon := _mat(Color(0.98, 0.95, 0.9), 0.5, 0.0, Color.BLACK, true, true)
	_box(package, Vector3(0.1, 0.44, 0.44), Vector3.ZERO, ribbon)
	_box(package, Vector3(0.64, 0.44, 0.1), Vector3.ZERO, ribbon)


func _build_clouds() -> void:
	var cloud := _mat(Color(1.0, 0.92, 0.9), 0.9, 0.9, Color(1.0, 0.88, 0.85))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(8):
		var cx := rng.randf_range(-45.0, 45.0)
		var cy := rng.randf_range(10.0, 20.0)
		var cz := rng.randf_range(-70.0, -45.0)
		for j in range(4):
			var s := _sphere(self, rng.randf_range(3.0, 5.0), Vector3(cx + j * 3.4, cy + rng.randf_range(-0.8, 0.8), cz), cloud)
			s.scale = Vector3(1.6, 0.55, 0.8)
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_car() -> void:
	var body := _mat(Color(0.25, 0.42, 0.68), 0.35)
	var glass := _mat(Color(0.08, 0.1, 0.14), 0.15)
	var tire := _mat(Color(0.2, 0.2, 0.27), 0.9)
	var head := _mat(Color(1, 1, 1), 0.3, 1.5, Color(1.0, 0.95, 0.8))
	var tail := _mat(Color(0.8, 0.1, 0.1), 0.3, 1.2, Color(1.0, 0.1, 0.1))
	car = Node3D.new()
	car.position = Vector3(18.0, 0.0, -0.2)
	add_child(car)
	_box(car, Vector3(3.6, 0.6, 1.6), Vector3(0, 0.55, 0), body)
	_box(car, Vector3(1.9, 0.5, 1.4), Vector3(0.2, 1.1, 0), glass)
	for sx in [-1.0, 1.0]:
		_box(car, Vector3(0.04, 0.14, 0.3), Vector3(-1.81, 0.6, 0.5 * sx), head)
		_box(car, Vector3(0.04, 0.14, 0.3), Vector3(1.81, 0.6, 0.5 * sx), tail)
		for sz in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(1.1 * sx, 0.32, 0.82 * sz)
			car.add_child(pivot)
			var wheel := _cylinder(pivot, 0.32, 0.25, Vector3.ZERO, tire)
			wheel.rotation_degrees = Vector3(90, 0, 0)
			wheels.append(pivot)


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

func _update(time: float) -> void:
	# --- posisi robot di jalan (konstan, lalu melambat di depan pintu)
	var v := 14.0 / 4.5
	var rx := DOOR_X
	var walk := 0.0
	if time < 4.0:
		rx = -8.0 + v * time
		walk = 1.0
	elif time < 5.0:
		var tau := time - 4.0
		rx = -8.0 + v * 4.0 + v * (tau - tau * tau * 0.5)
		walk = 1.0 - tau
	var phase := (rx + 8.0) * 3.2
	var bob := absf(sin(phase)) * 0.04 * walk

	# --- arah hadap: jalan ke kanan, menghadap pintu, lalu menghadap kamera
	var yaw := lerpf(-PI * 0.5, 0.0, smoothstep(5.0, 6.0, time))
	yaw = lerpf(yaw, PI, smoothstep(10.0, 10.9, time))

	# --- meletakkan paket: e1 = membungkuk, e2 = berdiri lagi
	var e1 := smoothstep(6.4, 8.2, time)
	var e2 := smoothstep(8.4, 9.2, time)
	var c := e1 * (1.0 - e2)
	var hip := lerpf(0.7, 0.45, c)

	robot.position = Vector3(rx, SIDEWALK_Y + bob, ROBOT_Z)
	robot.rotation.y = yaw
	upper.position.y = hip
	upper.rotation.x = -0.8 * c
	leg_l.position.y = hip
	leg_r.position.y = hip
	var swing := sin(phase) * 0.55 * walk
	leg_l.rotation.x = swing + 0.87 * c
	leg_r.rotation.x = -swing - 0.87 * c

	# --- lengan: membawa paket, menurunkan, lalu melambai
	var carry := lerpf(deg_to_rad(80.0), deg_to_rad(5.0), e1)
	carry = lerpf(carry, 0.0, e2)
	var wave := smoothstep(10.9, 11.4, time) * (1.0 - smoothstep(13.3, 13.9, time))
	arm_l.rotation.x = carry
	arm_r.rotation.x = carry * (1.0 - wave)
	arm_r.rotation.z = wave * deg_to_rad(125.0 + sin((time - 10.9) * 11.0) * 20.0)

	# --- ekspresi mata: berkedip, dan menyipit senang saat melambai
	var blink := 0.1 if fmod(time, 3.2) < 0.12 else 1.0
	var eye_y := lerpf(1.25, 0.45, wave) * blink
	for e in eyes:
		e.scale.y = eye_y

	# --- paket
	var held := robot.to_global(Vector3(0, 1.15, -0.54))
	package.position = held.lerp(PLACE_POS, e1)
	package.rotation.y = yaw * (1.0 - e1)

	# --- lampu rumah menyala
	var on := smoothstep(9.8, 10.6, time)
	window_mat.set_shader_parameter("emission_energy", 1.2 * on)
	door_light.light_energy = 2.2 * on

	# --- mobil lewat di depan kamera pada shot 1
	car.position.x = 18.0 - 7.0 * time
	for w in wheels:
		w.rotation.z = (7.0 * time) / 0.32

	# --- kamera: 3 shot
	if time < 5.0:
		var base := Vector3(rx, 0.0, ROBOT_Z)
		cam.position = base + Vector3(2.6, 1.0 + 0.2 * time / 5.0, 6.2)
		cam.look_at(base + Vector3(0.4, 1.0, 0.0))
	elif time < 10.0:
		var u := smoothstep(5.0, 10.0, time)
		cam.position = Vector3(10.6, 1.5, 1.3).lerp(Vector3(9.3, 1.3, 0.5), u)
		cam.look_at(Vector3(6.0, 1.05, -2.8))
	else:
		var u2 := smoothstep(10.0, 15.0, time)
		cam.position = Vector3(6.6, 1.3, 2.6).lerp(Vector3(9.6, 2.6, 7.2), u2)
		cam.look_at(Vector3(6.0, 1.3, -2.6).lerp(Vector3(6.0, 2.0, -2.6), u2))

	# --- fade masuk dan keluar
	fade.color.a = maxf(1.0 - smoothstep(0.0, 0.6, time), smoothstep(14.2, 15.0, time))
