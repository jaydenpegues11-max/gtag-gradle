extends Node3D

func _ready():
	call_deferred("_build_world")

func _build_world():
	var s = get_tree().current_scene
	if s == null or s.find_child("ChromaWorld", true, false) != null: return
	var w = Node3D.new(); w.name = "ChromaWorld"; s.add_child(w)
	var g = _m(Color(0.14, 0.42, 0.18)); var b = _m(Color(0.26, 0.16, 0.09))
	var st = _m(Color(0.22, 0.24, 0.28)); var cv = _m(Color(0.08, 0.08, 0.13))
	_bx(w, Vector3(0, -0.5, -20), Vector3(80, 1, 80), g)
	_bx(w, Vector3(-40, 8, -20), Vector3(2, 18, 80), st); _bx(w, Vector3(40, 8, -20), Vector3(2, 18, 80), st)
	_bx(w, Vector3(0, 8, 20), Vector3(80, 18, 2), st); _bx(w, Vector3(0, 8, -60), Vector3(80, 18, 2), st)
	_bx(w, Vector3(-4.5, 2.5, 0), Vector3(1, 5, 10), b); _bx(w, Vector3(4.5, 2.5, 0), Vector3(1, 5, 10), b)
	_bx(w, Vector3(0, 2.5, 4.5), Vector3(10, 5, 1), b); _bx(w, Vector3(-3, 2.5, -4.5), Vector3(4, 5, 1), b)
	_bx(w, Vector3(3, 2.5, -4.5), Vector3(4, 5, 1), b); _bx(w, Vector3(0, 4.3, -4.5), Vector3(3, 1.4, 1), b)
	_bx(w, Vector3(-3.2, 5.2, 0), Vector3(3.6, 0.6, 10), b); _bx(w, Vector3(3.2, 5.2, 0), Vector3(3.6, 0.6, 10), b)
	_bx(w, Vector3(-12, 1.5, -14), Vector3(8, 0.6, 12), b, Vector3(18, 0, 0)); _bx(w, Vector3(-12, 3.4, -24), Vector3(10, 0.8, 10), b)
	_bx(w, Vector3(12, 2.2, -18), Vector3(8, 0.6, 12), b, Vector3(22, 0, 0)); _bx(w, Vector3(12, 4.5, -28), Vector3(10, 0.8, 10), b)
	_bx(w, Vector3(0, 4.0, -26), Vector3(16, 0.5, 3.2), b)
	_bx(w, Vector3(-24, 5, -18), Vector3(0.8, 10, 8), st); _bx(w, Vector3(-21.8, 5, -18), Vector3(0.8, 10, 8), st)
	_bx(w, Vector3(28, 3.5, -18), Vector3(20, 7, 18), cv)
	var cols = [Color(0, 0.95, 1), Color(1, 0.15, 0.75), Color(0.25, 1, 0.35), Color(1, 0.85, 0.1)]
	for i in range(8):
		_bx(w, Vector3(21 + (i % 4) * 4.2, 1.4, -12 - int(i / 4) * 10), Vector3(0.9, 2.8, 0.9), _m(cols[i % 4], true), Vector3(12, i * 25, -10))

func _bx(p: Node3D, pos: Vector3, sz: Vector3, mat: StandardMaterial3D, rot = Vector3.ZERO):
	var sb = StaticBody3D.new(); sb.position = pos; sb.rotation_degrees = rot
	var mi = MeshInstance3D.new(); var bm = BoxMesh.new(); bm.size = sz; mi.mesh = bm; mi.material_override = mat
	var cs = CollisionShape3D.new(); var bs = BoxShape3D.new(); bs.size = sz; cs.shape = bs
	sb.add_child(mi); sb.add_child(cs); p.add_child(sb)

func _m(c: Color, glow = false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new(); m.albedo_color = c
	if glow: m.emission_enabled = true; m.emission = c * 0.85
	return m
