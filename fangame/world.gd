extends Node3D
var rng := RandomNumberGenerator.new()
const GORILLA_PATH = "res://assets/models/Gorilla/Gorilla.obj"
var gorilla_scene: PackedScene

func _ready():
	rng.seed = 666
	if GORILLA_PATH != "" and ResourceLoader.exists(GORILLA_PATH):
		gorilla_scene = load(GORILLA_PATH)
	_build_gtag_map()

func mat(c: Color, rough := 0.88, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough
	if glow: m.emission_enabled = true; m.emission = c * 1.15
	return m

func box(sz: Vector3, pos: Vector3, m: StandardMaterial3D, rot := Vector3.ZERO):
	var b := StaticBody3D.new(); b.position = pos; b.rotation_degrees = rot; add_child(b)
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = sz; c.shape = s; b.add_child(c)
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; mi.mesh = bm; mi.material_override = m; b.add_child(mi)

func cyl(r: float, h: float, pos: Vector3, m: StandardMaterial3D, rot := Vector3.ZERO):
	var b := StaticBody3D.new(); b.position = pos; b.rotation_degrees = rot; add_child(b)
	var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = r; s.height = h; c.shape = s; b.add_child(c)
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r * 0.85; cm.bottom_radius = r; cm.height = h; mi.mesh = cm; mi.material_override = m; b.add_child(mi)

func monkey(pos: Vector3, fur: Color, variant := 0) -> Node3D:
	var c := Node3D.new(); c.position = pos; add_child(c, true)
	var is_mon := variant > 0
	var col := Color(0.88, 0.85, 0.82) if variant == 4 else (Color(0.22, 0.01, 0.02) if is_mon else fur)
	if gorilla_scene:
		var inst = gorilla_scene.instantiate(); c.add_child(inst)
		var min_y := 999.0; var max_y := -999.0
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var aabb = mi.get_aabb(); min_y = min(min_y, aabb.position.y); max_y = max(max_y, aabb.end.y)
			var m := StandardMaterial3D.new(); m.albedo_color = col
			if is_mon: m.emission_enabled = true; m.emission = Color(0.65, 0.0, 0.03)
			mi.material_override = m
		var sc = 1.15 / max(0.01, max_y - min_y)
		inst.scale = Vector3(sc, sc * (1.4 if variant == 2 else (0.7 if variant == 3 else 1.0)), sc)
		inst.position.y = -min_y * inst.scale.y
		return c
	# Fallback GTag silhouette (never plain rectangle)
	var torso := MeshInstance3D.new(); var tm := CapsuleMesh.new(); tm.radius = 0.22; tm.height = 0.55; torso.mesh = tm; torso.position.y = 0.45; torso.material_override = mat(col, 0.9, is_mon); c.add_child(torso)
	var head := MeshInstance3D.new(); var hm := SphereMesh.new(); hm.radius = 0.21; hm.height = 0.42; head.mesh = hm; head.position.y = 0.92; head.material_override = mat(col, 0.9, is_mon); c.add_child(head)
	return c

func hand(fur: Color) -> Node3D:
	var h := Node3D.new(); add_child(h)
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.055; sm.height = 0.11; mi.mesh = sm
	mi.material_override = mat(fur); h.add_child(mi); return h

func _gtag_tree(pos: Vector3, h: float, bark: StandardMaterial3D, leaf: StandardMaterial3D):
	cyl(0.55, h, pos + Vector3(0, h * 0.5, 0), bark)
	for i in range(3):
		var ang = i * 120.0 + 25.0
		var bh = h * (0.45 + i * 0.18)
		var bx = cos(deg_to_rad(ang)) * 1.6; var bz = sin(deg_to_rad(ang)) * 1.6
		box(Vector3(3.4, 0.35, 0.7), pos + Vector3(bx, bh, bz), bark, Vector3(0, -ang, 18))
		box(Vector3(3.2, 0.6, 3.2), pos + Vector3(bx * 1.7, bh + 0.6, bz * 1.7), leaf)

func _build_gtag_map():
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.05, 0.02, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.24, 0.14, 0.18); env.ambient_light_energy = 0.95
	env.fog_enabled = true; env.fog_light_color = Color(0.06, 0.02, 0.04); env.fog_density = 0.016
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var moon := DirectionalLight3D.new(); moon.rotation_degrees = Vector3(-52, 28, 0); moon.light_color = Color(0.7, 0.45, 0.55); moon.light_energy = 0.9; add_child(moon)

	var grass = mat(Color(0.09, 0.16, 0.09), 0.95)
	var bark = mat(Color(0.20, 0.12, 0.08), 0.92)
	var leaf = mat(Color(0.06, 0.14, 0.07), 0.95)
	var cliff = mat(Color(0.14, 0.13, 0.15), 0.9)
	var wood = mat(Color(0.26, 0.16, 0.10), 0.88)
	var red_trim = mat(Color(0.45, 0.04, 0.05), 0.6, true)

	# Solid Floor (x: -45..45, z: 18..-195) + Perimeter Canyon Cliffs
	box(Vector3(90, 2, 215), Vector3(0, -1.0, -88), grass)
	box(Vector3(90, 18, 2), Vector3(0, 8, 18), cliff)
	box(Vector3(2, 18, 215), Vector3(-45, 8, -88), cliff)
	box(Vector3(2, 18, 215), Vector3(45, 8, -88), cliff)
	box(Vector3(90, 18, 2), Vector3(0, 8, -195), cliff)

	# Iconic GTag Spawn Stump (0,0,0) with Walk-Out Ramp & Red Lantern
	var l1 := OmniLight3D.new(); l1.position = Vector3(0, 3.8, 0); l1.light_color = Color(1.0, 0.22, 0.2); l1.omni_range = 16.0; l1.light_energy = 1.8; add_child(l1)
	box(Vector3(1.2, 6, 10), Vector3(-5, 3, 0), bark); box(Vector3(1.2, 6, 10), Vector3(5, 3, 0), bark)
	box(Vector3(11, 6, 1.2), Vector3(0, 3, 5), bark)
	box(Vector3(3.5, 6, 1.2), Vector3(-3.3, 3, -5), bark); box(Vector3(3.5, 6, 1.2), Vector3(3.3, 3, -5), bark)
	box(Vector3(4.2, 2.0, 1.2), Vector3(0, 5, -5), bark)
	box(Vector3(3.6, 0.5, 9), Vector3(-3.2, 5.8, 0), bark); box(Vector3(3.6, 0.5, 9), Vector3(3.2, 5.8, 0), bark)

	# GTag Forest Platforms, Sloped Ramps, Sky Bridges & Double Pinch-Climb Walls
	box(Vector3(8, 0.4, 7), Vector3(-14, 3.2, -16), wood)
	box(Vector3(2.4, 0.3, 7.5), Vector3(-14, 1.6, -9.5), wood, Vector3(26, 0, 0))
	box(Vector3(8, 0.4, 7), Vector3(14, 3.8, -18), wood)
	box(Vector3(22, 0.35, 2.2), Vector3(0, 3.5, -17), wood)
	box(Vector3(0.7, 7.5, 8), Vector3(22, 3.75, -14), cliff); box(Vector3(0.7, 7.5, 8), Vector3(19.8, 3.75, -14), cliff)

	# Gated Zone Entrances at z = -44 & z = -112 + Climbable GTag Trees + Straight Sprint Track
	for ez in [-44.0, -112.0]:
		box(Vector3(41, 15, 2), Vector3(-23.5, 7.5, ez), cliff); box(Vector3(41, 15, 2), Vector3(23.5, 7.5, ez), cliff)
		box(Vector3(6, 10, 2), Vector3(0, 10, ez), cliff); box(Vector3(6.6, 0.45, 2.4), Vector3(0, 4.4, ez), red_trim)
		var gl := OmniLight3D.new(); gl.position = Vector3(0, 4.0, ez + 1.8); gl.light_color = Color(1, 0.08, 0.08); gl.omni_range = 15.0; add_child(gl)
	for pos in [Vector3(-18,0,-28), Vector3(18,0,-30), Vector3(-22,0,-65), Vector3(22,0,-75), Vector3(-20,0,-135), Vector3(20,0,-148)]:
		_gtag_tree(pos, 10.5, bark, leaf)
	box(Vector3(4.6, 0.04, 185), Vector3(0, 0.01, -96), mat(Color(0.24, 0.04, 0.05), 0.85))
