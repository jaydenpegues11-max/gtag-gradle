extends Node3D
var rng := RandomNumberGenerator.new()

func mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m

func part(parent: Node, mesh: Mesh, pos: Vector3, color: Color, s := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color)
	mi.position = pos
	mi.scale = s
	parent.add_child(mi)
	return mi

func ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	m.radial_segments = 24
	m.rings = 12
	return m

func solid(mesh: Mesh, shape: Shape3D, pos: Vector3, color: Color, rot := Vector3.ZERO):
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation = rot
	add_child(b)
	var c := CollisionShape3D.new()
	c.shape = shape
	b.add_child(c)
	part(b, mesh, Vector3.ZERO, color)

func box(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO):
	var m := BoxMesh.new()
	m.size = size
	var s := BoxShape3D.new()
	s.size = size
	solid(m, s, pos, color, rot)

func trunk(pos: Vector3, r: float, h: float):
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	solid(m, s, pos + Vector3(0, h / 2, 0), Color(0.36, 0.22, 0.12))
	part(self, ball(r * 4), pos + Vector3(0, h + r * 3, 0), Color(0.15, 0.5, 0.25))

func monkey(pos: Vector3, fur: Color) -> Node3D:
	var c := Node3D.new()
	c.name = "Monkey"
	c.position = pos
	add_child(c, true)
	var skin := Color(0.93, 0.74, 0.55)
	var black := Color(0.04, 0.03, 0.03)
	part(c, ball(0.24), Vector3(0, 0.55, 0), fur, Vector3(1, 1.25, 0.9))
	part(c, ball(0.17), Vector3(0, 0.52, 0.11), skin, Vector3(1, 1.3, 0.8))
	part(c, ball(0.23), Vector3(0, 1.02, 0), fur)
	part(c, ball(0.14), Vector3(0, 0.95, 0.13), skin, Vector3(1.25, 0.9, 1))
	part(c, ball(0.025), Vector3(0, 0.98, 0.27), black, Vector3(1.6, 0.8, 1))
	part(c, ball(0.04), Vector3(0, 0.9, 0.255), black, Vector3(1.8, 0.35, 0.5))
	for x in [-1.0, 1.0]:
		part(c, ball(0.08), Vector3(0.07 * x, 1.07, 0.16), skin)
		part(c, ball(0.042), Vector3(0.075 * x, 1.08, 0.225), Color.WHITE)
		part(c, ball(0.022), Vector3(0.075 * x, 1.08, 0.262), black)
		part(c, ball(0.11), Vector3(0.25 * x, 1.06, 0), fur, Vector3(1, 1, 0.45))
		part(c, ball(0.07), Vector3(0.26 * x, 1.06, 0.035), skin, Vector3(1, 1, 0.45))
		part(c, ball(0.075), Vector3(0.28 * x, 0.55, 0.03), fur, Vector3(1, 3.2, 1)).rotation.z = 0.3 * x
		part(c, ball(0.085), Vector3(0.36 * x, 0.3, 0.06), skin, Vector3(1, 0.8, 1.1))
		part(c, ball(0.09), Vector3(0.12 * x, 0.23, 0), fur, Vector3(1, 2.1, 1))
		part(c, ball(0.09), Vector3(0.13 * x, 0.06, 0.07), skin, Vector3(1, 0.65, 1.5))
	for i in 14:
		var a := i * 0.38
		var r := 0.22 - i * 0.008
		part(c, ball(0.045), Vector3(0, 0.62 - r * cos(a), -0.3 - r * sin(a)), fur)
	return c

func hand(fur: Color) -> Node3D:
	var h := Node3D.new()
	add_child(h)
	part(h, ball(0.06), Vector3.ZERO, fur, Vector3(1, 0.7, 1.15))
	for i in 3:
		part(h, ball(0.022), Vector3((i - 1) * 0.038, 0, -0.085), fur, Vector3(1, 1, 2))
	return h

func _ready():
	rng.seed = 7
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.85)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	add_child(sun)
	var grass := Color(0.3, 0.6, 0.25)
	var stone := Color(0.55, 0.55, 0.62)
	var wood := Color(0.6, 0.4, 0.2)
	box(Vector3(0, -0.5, 0), Vector3(30, 1, 30), grass)
	for s in [-1, 1]:
		box(Vector3(15.5 * s, 3, 0), Vector3(1, 7, 32), stone)
		box(Vector3(0, 3, 15.5 * s), Vector3(30, 7, 1), stone)
	box(Vector3(0, 2.5, -9), Vector3(5, 0.3, 4), wood)
	for x in [-2.3, 2.3]:
		for z in [-10.8, -7.2]:
			trunk(Vector3(x, 0, z), 0.25, 4.5)
	box(Vector3(0, 1.2, -5.05), Vector3(1.6, 0.2, 4.7), wood, Vector3(0.56, 0, 0))
	box(Vector3(9, 2, -3), Vector3(0.6, 4, 5), stone)
	for i in 5:
		box(Vector3(-9 + i * 0.3, 0.3 + i * 0.3, -4 + i * 1.8), Vector3(1.3, 0.6 + i * 0.6, 1.3), Color(0.8, 0.5, 0.3))
	for i in 12:
		var r := rng.randf_range(0.3, 0.8)
		var s := SphereShape3D.new()
		s.radius = r
		solid(ball(r), s, Vector3(rng.randf_range(-12, 12), r * 0.3, rng.randf_range(4, 13)), stone)
	for i in 22:
		var p := Vector3(rng.randf_range(-13, 13), 0, rng.randf_range(-13, 13))
		if p.length() > 4 and not (abs(p.x) < 4 and p.z < -2):
			trunk(p, rng.randf_range(0.2, 0.4), rng.randf_range(2.5, 5))
	monkey(Vector3(-1.5, 0, -3), Color(0.45, 0.25, 0.1))
	monkey(Vector3(1.5, 2.65, -9), Color(0.9, 0.55, 0.12))
	monkey(Vector3(6, 0, 3), Color(0.25, 0.3, 0.75))
