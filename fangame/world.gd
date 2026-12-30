extends Node3D
var rng := RandomNumberGenerator.new()

func mat(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.88
	if glow: m.emission_enabled = true; m.emission = c * 1.1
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

func doorway(z_pos: float, width: float, wall_w: float, h: float, col: Color):
	var side_w = (wall_w - width) * 0.5
	solid(Vector3(side_w, h, 1.4), Vector3(-(width * 0.5 + side_w * 0.5), h * 0.5, z_pos), col)
	solid(Vector3(side_w, h, 1.4), Vector3(width * 0.5 + side_w * 0.5, h * 0.5, z_pos), col)
	solid(Vector3(width, h - 3.4, 1.4), Vector3(0, 3.4 + (h - 3.4) * 0.5, z_pos), col)
	solid(Vector3(width + 0.6, 0.35, 1.6), Vector3(0, 3.4, z_pos), Color(0.55, 0.02, 0.04), Vector3.ZERO, true)

func monkey(pos: Vector3, fur: Color, variant := 0) -> Node3D:
	var c := Node3D.new(); c.position = pos; add_child(c, true)
	var is_mon := variant > 0
	var skin := Color(0.08, 0.01, 0.02) if is_mon else Color(0.85, 0.68, 0.52)
	var neck_h := 0.75 if variant == 2 else (0.38 if not is_mon else 0.32)
	# Hunched GTag Torso + Exposed Ribs on Monsters
	var torso = part(c, box_m(Vector3(0.48, 0.54, 0.36)), Vector3(0, 0.52, 0), fur)
	if is_mon:
		torso.rotation_degrees = Vector3(18, 0, 0)
		for rb in range(3): part(c, box_m(Vector3(0.38, 0.04, 0.38)), Vector3(0, 0.42 + rb * 0.11, 0.03), Color(0.75, 0.7, 0.65))
	else:
		part(c, box_m(Vector3(0.34, 0.38, 0.08)), Vector3(0, 0.54, 0.16), skin)
	part(c, box_m(Vector3(0.13, neck_h, 0.13)), Vector3(0, 0.76 + neck_h * 0.5, 0.05), fur)
	var hy := 0.80 + neck_h
	var head = part(c, box_m(Vector3(0.44, 0.40, 0.42)), Vector3(0, hy, 0.07), fur)
	if is_mon: head.rotation_degrees = Vector3(10, 0, 14 if variant == 2 else -8)
	part(c, box_m(Vector3(0.36, 0.26, 0.08)), Vector3(0, hy - 0.03, 0.26), skin)
	part(c, box_m(Vector3(0.42, 0.08, 0.12)), Vector3(0, hy + 0.10, 0.27), fur)
	# Hollow black eye sockets with tiny glowing pinpoint pupils
	for x in [-1.0, 1.0]:
		part(c, box_m(Vector3(0.11, 0.10, 0.06)), Vector3(0.10 * x, hy + 0.03, 0.28), Color.BLACK)
		part(c, box_m(Vector3(0.028, 0.028, 0.07)), Vector3(0.10 * x, hy + 0.03, 0.29), Color(1.0, 0.05, 0.05) if is_mon else Color.WHITE, Vector3.ONE, true)
		part(c, box_m(Vector3(0.09, 0.15, 0.12)), Vector3(0.25 * x, hy, 0.04), fur)
	# Unhinged gaping jaw + razor teeth
	var jaw_h := 0.15 if is_mon else 0.09
	part(c, box_m(Vector3(0.30, jaw_h, 0.08)), Vector3(0, hy - 0.10, 0.28), Color(0.02, 0.0, 0.0))
	for t in range(-4, 5):
		part(c, box_m(Vector3(0.022, 0.045, 0.09)), Vector3(t * 0.03, hy - 0.06, 0.29), Color(0.95, 0.92, 0.85), Vector3.ONE, is_mon)
		if is_mon: part(c, box_m(Vector3(0.022, 0.045, 0.09)), Vector3(t * 0.03 + 0.01, hy - 0.14, 0.29), Color(0.95, 0.92, 0.85), Vector3.ONE, true)
	# Long dragging monster arms
	if is_mon:
		for x in [-1.0, 1.0]:
			part(c, box_m(Vector3(0.11, 0.95, 0.11)), Vector3(0.32 * x, 0.45, 0.14), fur).rotation_degrees = Vector3(22, 0, 12 * x)
			part(c, box_m(Vector3(0.13, 0.14, 0.16)), Vector3(0.40 * x, 0.04, 0.30), Color(0.5, 0.02, 0.04), Vector3.ONE, true)
	return c

func hand(fur: Color) -> Node3D:
	var h := Node3D.new(); add_child(h); part(h, box_m(Vector3(0.11, 0.08, 0.14)), Vector3.ZERO, fur); return h

func _sign(pos: Vector3, rot_y: float, txt: String):
	var l := Label3D.new(); l.text = txt; l.position = pos; l.rotation_degrees = Vector3(0, rot_y, 0)
	l.pixel_size = 0.0038; l.modulate = Color(1.0, 0.12, 0.12); add_child(l)

func _dead_tree(pos: Vector3, h: float):
	solid(Vector3(0.55, h, 0.55), pos + Vector3(0, h * 0.5, 0), Color(0.12, 0.08, 0.07))
	solid(Vector3(2.2, 0.25, 0.25), pos + Vector3(0.8, h * 0.75, 0), Color(0.12, 0.08, 0.07), Vector3(0, 0, 28))

func _ready():
	rng.seed = 666
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.08, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.28, 0.14, 0.18); env.ambient_light_energy = 0.95
	env.fog_enabled = true; env.fog_light_color = Color(0.09, 0.02, 0.04); env.fog_density = 0.017
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var moon := DirectionalLight3D.new(); moon.rotation_degrees = Vector3(-55, 30, 0); moon.light_color = Color(0.75, 0.35, 0.4); moon.light_energy = 0.85; add_child(moon)

	# ZONE 1: Hollow Spawn Stump + Dead Woods (x: -28..28, z: 16..-32)
	solid(Vector3(56, 1, 48), Vector3(0, -0.5, -8), Color(0.09, 0.11, 0.09))
	solid(Vector3(56, 12, 1), Vector3(0, 5.5, 16), Color(0.14, 0.07, 0.08))
	solid(Vector3(1, 12, 48), Vector3(-28, 5.5, -8), Color(0.14, 0.07, 0.08))
	solid(Vector3(1, 12, 48), Vector3(28, 5.5, -8), Color(0.14, 0.07, 0.08))
	# Hollow Stump Walls around Spawn (0,0,0) with North Doorway at z = -4.5
	solid(Vector3(1, 5.5, 9), Vector3(-4.5, 2.75, 0), Color(0.18, 0.10, 0.07))
	solid(Vector3(1, 5.5, 9), Vector3(4.5, 2.75, 0), Color(0.18, 0.10, 0.07))
	solid(Vector3(10, 5.5, 1), Vector3(0, 2.75, 4.5), Color(0.18, 0.10, 0.07))
	doorway(-4.5, 3.0, 9.0, 5.5, Color(0.18, 0.10, 0.07))
	solid(Vector3(3.4, 0.5, 9), Vector3(-3.2, 5.6, 0), Color(0.18, 0.10, 0.07))
	solid(Vector3(3.4, 0.5, 9), Vector3(3.2, 5.6, 0), Color(0.18, 0.10, 0.07))
	# Double Climb Walls + Dead Trees
	solid(Vector3(0.7, 7, 8), Vector3(11, 3.5, -14), Color(0.16, 0.08, 0.09))
	solid(Vector3(0.7, 7, 8), Vector3(8.8, 3.5, -14), Color(0.16, 0.08, 0.09))
	for i in 16:
		var p := Vector3(rng.randf_range(-24, 24), 0, rng.randf_range(-28, 12))
		if p.length() > 6.5 and abs(p.x) > 3.5: _dead_tree(p, rng.randf_range(4.5, 8.0))

	# ENTRANCE 1 -> ZONE 2: Blood Mines (x: -40..40, z: -32..-82)
	doorway(-32.0, 4.2, 56.0, 12.0, Color(0.14, 0.05, 0.06))
	solid(Vector3(80, 1, 50), Vector3(0, -0.5, -57), Color(0.07, 0.05, 0.06))
	solid(Vector3(1, 10, 50), Vector3(-40, 4.5, -57), Color(0.12, 0.05, 0.06))
	solid(Vector3(1, 10, 50), Vector3(40, 4.5, -57), Color(0.12, 0.05, 0.06))
	for mz in [-45, -58, -70]:
		solid(Vector3(24, 8, 1.2), Vector3(-22, 4, mz), Color(0.15, 0.05, 0.06))
		solid(Vector3(24, 8, 1.2), Vector3(22, 4, mz + 4), Color(0.15, 0.05, 0.06))

	# ENTRANCE 2 -> ZONE 3: Abyssal Core + Straight Sprint Track (z: -82..-150)
	doorway(-82.0, 4.5, 80.0, 12.0, Color(0.12, 0.04, 0.05))
	solid(Vector3(70, 1, 68), Vector3(0, -0.5, -116), Color(0.05, 0.04, 0.06))
	solid(Vector3(1, 16, 68), Vector3(-35, 7.5, -116), Color(0.1, 0.03, 0.05))
	solid(Vector3(1, 16, 68), Vector3(35, 7.5, -116), Color(0.1, 0.03, 0.05))
	solid(Vector3(70, 16, 1), Vector3(0, 7.5, -150), Color(0.1, 0.03, 0.05))
	# Red-lit 140m Straight Sprint Runway Strip down x = 0
	solid(Vector3(4.5, 0.04, 142), Vector3(0, 0.01, -76), Color(0.28, 0.03, 0.05))

	_sign(Vector3(0, 2.7, -3.7), 0, "ВХОД_В_ЛЕС // ОШИБКА_0xDEAD")
	_sign(Vector3(0, 2.7, -31.2), 0, "ВХОД_2: КРОВАВЫЕ_ШАХТЫ")
	_sign(Vector3(0, 2.7, -81.2), 0, "ВХОД_3: ЯДРО_ГНИЛИ")
