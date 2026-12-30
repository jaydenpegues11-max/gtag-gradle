extends Node3D
var rng := RandomNumberGenerator.new()
var gorilla_scene: PackedScene

func _ready():
	rng.seed = 666
	var d = DirAccess.open("res://assets/models/Gorilla")
	if d:
		d.list_dir_begin()
		var fn = d.get_next()
		while fn != "":
			var low = fn.to_lower()
			if low.ends_with(".glb") or low.ends_with(".gltf") or low.ends_with(".fbx"):
				gorilla_scene = load("res://assets/models/Gorilla/" + fn); break
			fn = d.get_next()
	_build_horror_world()

func tex_mat(c: Color, scale_uv := 4.0, rough := 0.88, glow := false) -> StandardMaterial3D:
	var n := FastNoiseLite.new(); n.noise_type = FastNoiseLite.TYPE_SIMPLEX; n.frequency = 0.06; n.fractal_octaves = 4
	var nt := NoiseTexture2D.new(); nt.noise = n; nt.width = 256; nt.height = 256; nt.seamless = true; nt.as_normal_map = true; nt.bump_strength = 6.0
	var at := NoiseTexture2D.new(); at.noise = n; at.width = 256; at.height = 256; at.seamless = true
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.albedo_texture = at; m.normal_enabled = true; m.normal_texture = nt
	m.roughness = rough; m.uv1_scale = Vector3(scale_uv, scale_uv, scale_uv)
	if glow: m.emission_enabled = true; m.emission = c * 1.15
	return m

func solid_box(sz: Vector3, pos: Vector3, mat: StandardMaterial3D, rot := Vector3.ZERO):
	var b := StaticBody3D.new(); b.position = pos; b.rotation_degrees = rot; add_child(b)
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = sz; c.shape = s; b.add_child(c)
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; mi.mesh = bm; mi.material_override = mat; b.add_child(mi)

func monkey(pos: Vector3, fur: Color, variant := 0) -> Node3D:
	var c := Node3D.new(); c.position = pos; add_child(c, true)
	var is_mon := variant > 0
	var col := Color(0.88, 0.85, 0.82) if variant == 4 else (Color(0.16, 0.01, 0.02) if is_mon else fur)
	if gorilla_scene:
		var inst = gorilla_scene.instantiate(); c.add_child(inst)
		var min_y := 999.0; var max_y := -999.0
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var aabb = mi.get_aabb(); min_y = min(min_y, aabb.position.y); max_y = max(max_y, aabb.end.y)
			var m := StandardMaterial3D.new(); m.albedo_color = col
			if is_mon: m.emission_enabled = true; m.emission = Color(0.6, 0.0, 0.03)
			mi.material_override = m
		var sc = 1.15 / max(0.01, max_y - min_y)
		inst.scale = Vector3(sc, sc * (1.4 if variant == 2 else (0.7 if variant == 3 else 1.0)), sc)
		inst.position.y = -min_y * inst.scale.y
		return c
	var fb := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = 0.22; cm.height = 0.9; fb.mesh = cm; fb.position.y = 0.55; fb.material_override = tex_mat(col, 2.0, 0.9, is_mon); c.add_child(fb)
	return c

func hand(_fur: Color) -> Node3D:
	var h := Node3D.new(); add_child(h); return h

func _arch_gate(z_pos: float, wall_mat: StandardMaterial3D, trim_mat: StandardMaterial3D):
	solid_box(Vector3(41, 14, 2.0), Vector3(-23.5, 7, z_pos), wall_mat)
	solid_box(Vector3(41, 14, 2.0), Vector3(23.5, 7, z_pos), wall_mat)
	solid_box(Vector3(6, 10, 2.0), Vector3(0, 9.2, z_pos), wall_mat)
	solid_box(Vector3(6.6, 0.45, 2.4), Vector3(0, 4.2, z_pos), trim_mat)
	var gl := OmniLight3D.new(); gl.position = Vector3(0, 3.8, z_pos + 1.8); gl.light_color = Color(1, 0.08, 0.08); gl.omni_range = 14.0; gl.light_energy = 1.8; add_child(gl)

func _build_horror_world():
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.04, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.2, 0.12, 0.16); env.ambient_light_energy = 0.85
	env.fog_enabled = true; env.fog_light_color = Color(0.05, 0.02, 0.03); env.fog_density = 0.02
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var moon := DirectionalLight3D.new(); moon.rotation_degrees = Vector3(-52, 28, 0); moon.light_color = Color(0.65, 0.45, 0.58); moon.light_energy = 0.8; add_child(moon)

	var grass_m = tex_mat(Color(0.09, 0.13, 0.09), 24.0, 0.95)
	var bark_m = tex_mat(Color(0.18, 0.11, 0.08), 6.0, 0.92)
	var stone_m = tex_mat(Color(0.13, 0.11, 0.13), 14.0, 0.9)
	var iron_m = tex_mat(Color(0.28, 0.04, 0.05), 4.0, 0.6, true)

	# Full 88m x 210m Textured Terrain + Perimeter Cliffs
	solid_box(Vector3(88, 1, 210), Vector3(0, -0.5, -88), grass_m)
	solid_box(Vector3(88, 16, 2), Vector3(0, 7.5, 17), stone_m)
	solid_box(Vector3(2, 16, 210), Vector3(-44, 7.5, -88), stone_m)
	solid_box(Vector3(2, 16, 210), Vector3(44, 7.5, -88), stone_m)
	solid_box(Vector3(88, 16, 2), Vector3(0, 7.5, -193), stone_m)

	# Hollow Rotting Stump Hub around Spawn (0,0,0)
	var l1 := OmniLight3D.new(); l1.position = Vector3(0, 3.6, 0); l1.light_color = Color(1.0, 0.2, 0.18); l1.omni_range = 15.0; l1.light_energy = 1.7; add_child(l1)
	solid_box(Vector3(1.2, 6, 10), Vector3(-5, 3, 0), bark_m); solid_box(Vector3(1.2, 6, 10), Vector3(5, 3, 0), bark_m)
	solid_box(Vector3(11, 6, 1.2), Vector3(0, 3, 5), bark_m)
	solid_box(Vector3(3.5, 6, 1.2), Vector3(-3.3, 3, -5), bark_m); solid_box(Vector3(3.5, 6, 1.2), Vector3(3.3, 3, -5), bark_m)
	solid_box(Vector3(4.2, 2.0, 1.2), Vector3(0, 5, -5), bark_m)

	# Gated Zone Entrances at z = -44 and z = -112 + Catacomb Pillars & Dead Pines
	_arch_gate(-44.0, stone_m, iron_m)
	_arch_gate(-112.0, stone_m, iron_m)
	for i in 30:
		var tp := Vector3(rng.randf_range(-39, 39), 0, rng.randf_range(-182, 10))
		if tp.length() > 8.5 and abs(tp.x) > 4.5:
			var h = rng.randf_range(5.5, 10.5)
			solid_box(Vector3(0.7, h, 0.7), tp + Vector3(0, h * 0.5, 0), bark_m)
			solid_box(Vector3(2.8, 0.3, 0.3), tp + Vector3(1.0, h * 0.75, 0), bark_m, Vector3(0, i * 45, 25))
	solid_box(Vector3(4.6, 0.04, 185), Vector3(0, 0.01, -96), tex_mat(Color(0.22, 0.04, 0.05), 18.0, 0.85))
