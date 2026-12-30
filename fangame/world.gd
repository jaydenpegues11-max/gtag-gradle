extends Node3D
var rng := RandomNumberGenerator.new()

func mat(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9
	if glow: m.emission_enabled = true; m.emission = c * 0.95
	return m

func part(parent: Node, mesh: Mesh, pos: Vector3, color: Color, s := Vector3.ONE, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat(color, glow)
	mi.position = pos; mi.scale = s; parent.add_child(mi); return mi

func box_m(sz: Vector3) -> BoxMesh:
	var m := BoxMesh.new(); m.size = sz; return m

func solid(sz: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO, glow := false):
	var b := StaticBody3D.new(); b.position = pos; b.rotation_degrees = rot; add_child(b)
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = sz; c.shape = s; b.add_child(c)
	part(b, box_m(sz), Vector3.ZERO, color, Vector3.ONE, glow)

# Official-style legless GTag model with uncanny long neck & giant creepy smile
func monkey(pos: Vector3, fur: Color, variant := 0) -> Node3D:
	var c := Node3D.new(); c.position = pos; add_child(c, true)
	var is_mon := variant > 0
	var skin := Color(0.12, 0.02, 0.03) if is_mon else Color(0.85, 0.68, 0.52)
	var eye_c := Color(1.0, 0.0, 0.0) if is_mon else Color(1.0, 0.95, 0.85)
	var neck_h := 0.55 if variant == 2 else (0.36 if not is_mon else 0.28)
	# Legless GTag angled torso & chest plate
	part(c, box_m(Vector3(0.46, 0.52, 0.34)), Vector3(0, 0.52, 0), fur)
	part(c, box_m(Vector3(0.34, 0.38, 0.08)), Vector3(0, 0.54, 0.16), skin)
	# Uncanny elongated neck
	part(c, box_m(Vector3(0.14, neck_h, 0.14)), Vector3(0, 0.78 + neck_h * 0.5, 0.02), fur)
	# Flat-top GTag head
	var hy := 0.82 + neck_h
	part(c, box_m(Vector3(0.42, 0.38, 0.40)), Vector3(0, hy, 0.04), fur)
	part(c, box_m(Vector3(0.34, 0.24, 0.08)), Vector3(0, hy - 0.03, 0.23), skin)
	# Brow ridge & staring eyes
	part(c, box_m(Vector3(0.38, 0.07, 0.10)), Vector3(0, hy + 0.09, 0.24), fur)
	for x in [-1.0, 1.0]:
		part(c, box_m(Vector3(0.08, 0.07, 0.05)), Vector3(0.09 * x, hy + 0.03, 0.26), eye_c, Vector3.ONE, true)
		part(c, box_m(Vector3(0.03, 0.04, 0.06)), Vector3(0.09 * x, hy + 0.03, 0.27), Color.BLACK)
		part(c, box_m(Vector3(0.08, 0.14, 0.12)), Vector3(0.24 * x, hy, 0.02), fur)
	# Giant creepy smile + teeth
	part(c, box_m(Vector3(0.28, 0.09, 0.06)), Vector3(0, hy - 0.09, 0.26), Color(0.02, 0.0, 0.0))
	for t in range(-3, 4):
		part(c, box_m(Vector3(0.025, 0.04, 0.07)), Vector3(t * 0.036, hy - 0.07, 0.265), Color(0.95, 0.9, 0.8), Vector3.ONE, is_mon)
	if variant == 3:
		for extra in [-1.0, 1.0]:
			part(c, box_m(Vector3(0.11, 0.75, 0.11)), Vector3(0.35 * extra, 0.4, 0.1), fur, Vector3.ONE).rotation_degrees = Vector3(35, 0, 45 * extra)
	return c

func hand(fur: Color) -> Node3D:
	var h := Node3D.new(); add_child(h)
	part(h, box_m(Vector3(0.11, 0.08, 0.14)), Vector3.ZERO, fur)
	return h

func _sign(pos: Vector3, rot_y: float, txt: String):
	var l := Label3D.new(); l.text = txt; l.position = pos; l.rotation_degrees = Vector3(0, rot_y, 0)
	l.pixel_size = 0.004; l.modulate = Color(1.0, 0.08, 0.08); add_child(l)

func _dead_tree(pos: Vector3, h: float):
	solid(Vector3(0.55, h, 0.55), pos + Vector3(0, h * 0.5, 0), Color(0.07, 0.05, 0.05))
	solid(Vector3(2.2, 0.25, 0.25), pos + Vector3(0.8, h * 0.75, 0), Color(0.07, 0.05, 0.05), Vector3(0, 0, 28))

func _ready():
	rng.seed = 666
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.01, 0.0, 0.015)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.09, 0.02, 0.03); env.ambient_light_energy = 0.55
	env.fog_enabled = true; env.fog_light_color = Color(0.03, 0.0, 0.01); env.fog_density = 0.048
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

	# ZONE 1: Rotting Stump & Dead Woods (x: -25..25, z: 16..-30)
	solid(Vector3(50, 1, 46), Vector3(0, -0.5, -7), Color(0.05, 0.06, 0.05))
	solid(Vector3(50, 12, 1), Vector3(0, 5.5, 16), Color(0.08, 0.04, 0.05))
	solid(Vector3(1, 12, 46), Vector3(-25, 5.5, -7), Color(0.08, 0.04, 0.05))
	solid(Vector3(1, 12, 46), Vector3(25, 5.5, -7), Color(0.08, 0.04, 0.05))
	solid(Vector3(19, 12, 1), Vector3(-15.5, 5.5, -30), Color(0.08, 0.04, 0.05))
	solid(Vector3(19, 12, 1), Vector3(15.5, 5.5, -30), Color(0.08, 0.04, 0.05))
	# Rotting Stump Platform & Double Climb Walls
	solid(Vector3(6, 0.4, 5), Vector3(0, 2.6, -10), Color(0.11, 0.06, 0.05))
	solid(Vector3(1.8, 0.3, 5.2), Vector3(0, 1.3, -5.5), Color(0.11, 0.06, 0.05), Vector3(32, 0, 0))
	solid(Vector3(0.7, 6, 7), Vector3(10, 3, -6), Color(0.12, 0.05, 0.06))
	solid(Vector3(0.7, 6, 7), Vector3(7.8, 3, -6), Color(0.12, 0.05, 0.06))
	for i in 18:
		var p := Vector3(rng.randf_range(-21, 21), 0, rng.randf_range(-26, 12))
		if p.length() > 4.5: _dead_tree(p, rng.randf_range(4.0, 7.5))

	# ZONE 2: Blood Mines & Labyrinth (x: -40..40, z: -30..-80)
	solid(Vector3(80, 1, 50), Vector3(0, -0.5, -55), Color(0.04, 0.03, 0.04))
	solid(Vector3(80, 1, 50), Vector3(0, 8.5, -55), Color(0.03, 0.01, 0.02))
	solid(Vector3(1, 9, 50), Vector3(-40, 4, -55), Color(0.07, 0.03, 0.04))
	solid(Vector3(1, 9, 50), Vector3(40, 4, -55), Color(0.07, 0.03, 0.04))
	for mz in [-42, -55, -68]:
		solid(Vector3(26, 8, 1.2), Vector3(-18, 4, mz), Color(0.09, 0.03, 0.04))
		solid(Vector3(26, 8, 1.2), Vector3(18, 4, mz + 5), Color(0.09, 0.03, 0.04))
	for c_i in 10:
		solid(Vector3(0.8, 2.4, 0.8), Vector3(rng.randf_range(-34, 34), 1.0, rng.randf_range(-76, -34)), Color(0.9, 0.02, 0.08), Vector3(15, c_i * 35, -12), true)

	# ZONE 3: Abyssal Server Core (x: -35..35, z: -80..-125)
	solid(Vector3(70, 1, 45), Vector3(0, -0.5, -102.5), Color(0.02, 0.02, 0.03))
	solid(Vector3(1, 16, 45), Vector3(-35, 7.5, -102.5), Color(0.05, 0.01, 0.02))
	solid(Vector3(1, 16, 45), Vector3(35, 7.5, -102.5), Color(0.05, 0.01, 0.02))
	solid(Vector3(70, 16, 1), Vector3(0, 7.5, -125), Color(0.05, 0.01, 0.02))
	for m_i in 8:
		solid(Vector3(2.2, 9.0, 2.2), Vector3(-24 + m_i * 7, 5.5, -95 - (m_i % 3) * 8), Color(0.65, 0.0, 0.05), Vector3(0, m_i * 20, 8), true)

	# Corrupted Russian Coderot Warnings
	_sign(Vector3(0, 2.2, -4.5), 0, "БЕГИ_ПОКА_МОЖЕШЬ // ОШИБКА_0xDEAD\nКАСАНИЕ = СБОЙ_СИСТЕМЫ")
	_sign(Vector3(-4.2, 2.0, -29.3), 0, "ЗОНА_2: КРОВАВЫЕ_ШАХТЫ\nОНИ_СЛЫШАТ_ТЕБЯ")
	_sign(Vector3(0, 3.2, -79.5), 0, "ЯДРО_ГНИЛИ // НЕ_ОБОРАЧИВАЙСЯ\n[КОД_ПОВРЕЖДЕН]")
	_sign(Vector3(14, 2.0, 0), -90, "ПАМЯТЬ_УТЕКЛА: 0xFFFF0000\nНЕТ_ВЫХОДА")
