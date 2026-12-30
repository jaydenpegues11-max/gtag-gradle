extends Node3D
var rng := RandomNumberGenerator.new()

func mat(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.92
	if glow: m.emission_enabled = true; m.emission = c * 1.2
	return m

func part(parent: Node, mesh: Mesh, pos: Vector3, color: Color, s := Vector3.ONE, glow := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat(color, glow)
	mi.position = pos; mi.scale = s; mi.rotation_degrees = rot; parent.add_child(mi); return mi

func cap(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new(); m.radius = r; m.height = h; return m

func sph(r: float) -> SphereMesh:
	var m := SphereMesh.new(); m.radius = r; m.height = r * 2.0; return m

func solid_box(sz: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO, glow := false):
	var b := StaticBody3D.new(); b.position = pos; b.rotation_degrees = rot; add_child(b)
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = sz; c.shape = s; b.add_child(c)
	var bm := BoxMesh.new(); bm.size = sz; part(b, bm, Vector3.ZERO, color, Vector3.ONE, glow)

func solid_hill(r: float, pos: Vector3, color: Color, sy := 0.45):
	var b := StaticBody3D.new(); b.position = pos; add_child(b)
	var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = r; c.shape = s; c.scale = Vector3(1, sy, 1); b.add_child(c)
	part(b, sph(r), Vector3.ZERO, color, Vector3(1, sy, 1))

func gnarled_tree(pos: Vector3, h: float):
	var col := Color(0.09, 0.06, 0.06)
	var b := StaticBody3D.new(); b.position = pos + Vector3(0, h * 0.5, 0); add_child(b)
	var c := CollisionShape3D.new(); var cs := CylinderShape3D.new(); cs.radius = 0.35; cs.height = h; c.shape = cs; b.add_child(c)
	var cm := CylinderMesh.new(); cm.top_radius = 0.16; cm.bottom_radius = 0.45; cm.height = h; part(b, cm, Vector3.ZERO, col)
	for br in range(4):
		var ang = br * 90.0 + rng.randf_range(-20, 20)
		solid_box(Vector3(0.18, 2.6, 0.18), pos + Vector3(cos(deg_to_rad(ang)) * 0.9, h * 0.78, sin(deg_to_rad(ang)) * 0.9), col, Vector3(0, -ang, 48))

# variant: 0=Player, 1=Stalker, 2=Spire-Neck, 3=6-Limb Crawler, 4=Weeping Porcelain
func monkey(pos: Vector3, fur: Color, variant := 0) -> Node3D:
	var c := Node3D.new(); c.position = pos; add_child(c, true)
	var is_mon := variant > 0
	var base_c := Color(0.88, 0.85, 0.82) if variant == 4 else fur
	var skin := Color(0.05, 0.0, 0.01) if is_mon else Color(0.85, 0.68, 0.52)
	var neck_h := 1.05 if variant == 2 else (0.34 if not is_mon else 0.42)
	var ty := 0.25 if variant == 3 else 0.55
	var t_rot := Vector3(72, 0, 0) if variant == 3 else (Vector3(22, 0, 0) if is_mon else Vector3.ZERO)
	# Emaciated Sculpted Torso & Spine
	part(c, cap(0.21, 0.56), Vector3(0, ty, 0), base_c, Vector3(1.1, 1.0, 0.8), false, t_rot)
	if is_mon:
		for rb in range(4):
			part(c, cap(0.025, 0.36), Vector3(0, ty - 0.08 + rb * 0.09, 0.14), Color(0.7, 0.65, 0.6), Vector3.ONE, false, Vector3(0, 0, 90))
	else:
		part(c, sph(0.17), Vector3(0, ty + 0.02, 0.11), skin, Vector3(1, 1.25, 0.6))
	# Twisted Segmented Neck
	var ny := (0.35 if variant == 3 else 0.78) + neck_h * 0.45
	var nz := 0.32 if variant == 3 else 0.06
	part(c, cap(0.065, neck_h), Vector3(0, ny, nz), base_c, Vector3.ONE, false, Vector3(25 if variant == 3 else 8, 0, -10 if variant == 2 else 0))
	# Sculpted Cranium + Sunken Sockets + Unhinged Jaw
	var hy := (0.42 if variant == 3 else 0.80) + neck_h
	var hz := 0.44 if variant == 3 else 0.10
	var h_rot := Vector3(15, 0, 22 if variant == 2 else (-16 if variant == 4 else 0)) if is_mon else Vector3.ZERO
	part(c, sph(0.23), Vector3(0, hy, hz), base_c, Vector3(1.0, 1.05, 1.05), false, h_rot)
	part(c, sph(0.16), Vector3(0, hy - 0.04, hz + 0.13), skin, Vector3(1.15, 0.85, 0.7))
	for x in [-1.0, 1.0]:
		part(c, sph(0.062), Vector3(0.085 * x, hy + 0.04, hz + 0.17), Color.BLACK)
		part(c, sph(0.018), Vector3(0.085 * x, hy + 0.04, hz + 0.225), Color(1.0, 0.02, 0.02) if is_mon else Color.WHITE, Vector3.ONE, true)
		part(c, sph(0.085), Vector3(0.22 * x, hy + 0.02, hz - 0.02), base_c, Vector3(1, 1, 0.4))
	# Gaping Smile & Needle Teeth
	part(c, sph(0.11), Vector3(0, hy - 0.09, hz + 0.17), Color.BLACK, Vector3(1.3, 0.75 if is_mon else 0.4, 0.5))
	for t in range(-4, 5):
		part(c, cap(0.009, 0.05), Vector3(t * 0.024, hy - 0.06, hz + 0.21), Color(0.95, 0.9, 0.85), Vector3.ONE, is_mon)
		if is_mon: part(c, cap(0.009, 0.05), Vector3(t * 0.024 + 0.01, hy - 0.12, hz + 0.21), Color(0.95, 0.9, 0.85), Vector3.ONE, true)
	# Long Spindly Monster Arms & Claws
	if is_mon:
		var limbs = [-1.0, 1.0, -0.6, 0.6] if variant == 3 else [-1.0, 1.0]
		for lx in limbs:
			part(c, cap(0.055, 0.95), Vector3(0.32 * lx, 0.42, 0.16), base_c, Vector3.ONE, false, Vector3(28, 0, 18 * lx))
			part(c, sph(0.08), Vector3(0.45 * lx, 0.05, 0.36), Color(0.45, 0.0, 0.03), Vector3(1, 0.6, 1.5), true)
	return c

func hand(fur: Color) -> Node3D:
	var h := Node3D.new(); add_child(h); part(h, sph(0.068), Vector3.ZERO, fur, Vector3(1, 0.75, 1.2)); return h

func _ready():
	rng.seed = 666
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.03, 0.01, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.16, 0.08, 0.12); env.ambient_light_energy = 0.75
	env.fog_enabled = true; env.fog_light_color = Color(0.04, 0.01, 0.02); env.fog_density = 0.024
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var moon := DirectionalLight3D.new(); moon.rotation_degrees = Vector3(-55, 30, 0); moon.light_color = Color(0.55, 0.35, 0.48); moon.light_energy = 0.65; add_child(moon)

	# Sculpted Organic Ground + Perimeter Cliffs
	solid_box(Vector3(90, 1, 175), Vector3(0, -0.5, -70), Color(0.06, 0.08, 0.06))
	for hi in 22:
		var hp := Vector3(rng.randf_range(-38, 38), -0.4, rng.randf_range(-145, 10))
		if hp.length() > 9.0 and abs(hp.x) > 4.5: solid_hill(rng.randf_range(3.5, 7.5), hp, Color(0.07, 0.09, 0.07), 0.35)
	solid_box(Vector3(90, 14, 2), Vector3(0, 6.5, 17), Color(0.08, 0.05, 0.06))
	solid_box(Vector3(2, 14, 175), Vector3(-44, 6.5, -70), Color(0.08, 0.05, 0.06))
	solid_box(Vector3(2, 14, 175), Vector3(44, 6.5, -70), Color(0.08, 0.05, 0.06))
	solid_box(Vector3(90, 14, 2), Vector3(0, 6.5, -157), Color(0.08, 0.05, 0.06))

	# Hollow Rotting Stump Hub around Spawn (0,0,0) + Red Lantern Light
	var l1 := OmniLight3D.new(); l1.position = Vector3(0, 3.5, 0); l1.light_color = Color(1.0, 0.15, 0.15); l1.omni_range = 14.0; l1.light_energy = 1.6; add_child(l1)
	solid_box(Vector3(1.2, 5.5, 10), Vector3(-5, 2.75, 0), Color(0.14, 0.08, 0.06))
	solid_box(Vector3(1.2, 5.5, 10), Vector3(5, 2.75, 0), Color(0.14, 0.08, 0.06))
	solid_box(Vector3(11, 5.5, 1.2), Vector3(0, 2.75, 5), Color(0.14, 0.08, 0.06))
	solid_box(Vector3(3.6, 5.5, 1.2), Vector3(-3.4, 2.75, -5), Color(0.14, 0.08, 0.06))
	solid_box(Vector3(3.6, 5.5, 1.2), Vector3(3.4, 2.75, -5), Color(0.14, 0.08, 0.06))
	solid_box(Vector3(4.0, 1.8, 1.2), Vector3(0, 4.6, -5), Color(0.14, 0.08, 0.06))

	# Gated Zone Entrances + Gnarled Forest + Blood-Lit Straight Sprint Track
	for ez in [-36.0, -88.0]:
		solid_box(Vector3(38, 12, 1.5), Vector3(-22, 6, ez), Color(0.09, 0.04, 0.05))
		solid_box(Vector3(38, 12, 1.5), Vector3(22, 6, ez), Color(0.09, 0.04, 0.05))
		solid_box(Vector3(6, 8, 1.5), Vector3(0, 8, ez), Color(0.09, 0.04, 0.05))
		var gl := OmniLight3D.new(); gl.position = Vector3(0, 3.6, ez + 1.5); gl.light_color = Color(1, 0.05, 0.05); gl.omni_range = 12.0; add_child(gl)
	for ti in 26:
		var tp := Vector3(rng.randf_range(-38, 38), 0, rng.randf_range(-148, 12))
		if tp.length() > 7.5 and abs(tp.x) > 4.2: gnarled_tree(tp, rng.randf_range(5.0, 9.5))
	solid_box(Vector3(4.5, 0.04, 148), Vector3(0, 0.01, -78), Color(0.22, 0.02, 0.04))
