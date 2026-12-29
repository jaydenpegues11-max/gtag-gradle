extends Node3D

var gold := 0
var pick_tier := 0
var pick_names := ["WOOD PICK (FREE)", "STONE PICK (50G)", "GOLD PICK (150G)", "CHROMA PICK (400G)"]
var pick_costs := [0, 50, 150, 400]
var pick_power := [1, 2, 4, 8]
var gun_tier := 0
var gun_names := ["PISTOL (FREE 25DMG)", "BURST (100G 40DMG)", "RAILGUN (300G 85DMG)"]
var gun_costs := [0, 100, 300]
var gun_dmgs := [25, 40, 85]
var ores := []
var monsters := []
var boss_hp := 500
var boss_node: Node3D
var boss_lbl: Label3D
var boss_respawn := 0.0
var shop_lbl1: Label3D
var shop_lbl2: Label3D
var cd := 0.0

func _ready():
	call_deferred("_build_expansion")

func _build_expansion():
	var s = get_tree().current_scene
	if s == null or s.find_child("ExpansionZone", true, false) != null: return
	var root := Node3D.new(); root.name = "ExpansionZone"; s.add_child(root)
	# Expansion Valley Floor (z = -16 to -68, x = -20 to 48)
	_box(root, Vector3(14, -0.5, -42), Vector3(68, 1, 52), Color(0.24, 0.48, 0.22))
	_box(root, Vector3(-20.5, 4, -42), Vector3(1, 9, 52), Color(0.45, 0.45, 0.5))
	_box(root, Vector3(14, 4, -68.5), Vector3(68, 9, 1), Color(0.45, 0.45, 0.5))
	_box(root, Vector3(48.5, 4, -42), Vector3(1, 9, 52), Color(0.35, 0.35, 0.4))
	# Cave Enclosure (x = 18 to 47, z = -22 to -60)
	_box(root, Vector3(32.5, 6.5, -41), Vector3(29, 0.8, 38), Color(0.1, 0.1, 0.15))
	_box(root, Vector3(18.5, 3, -27), Vector3(1, 6, 10), Color(0.14, 0.14, 0.2))
	_box(root, Vector3(18.5, 3, -53), Vector3(1, 6, 14), Color(0.14, 0.14, 0.2))
	_build_shops(root); _spawn_ores(root); _spawn_monsters(root); _spawn_boss(root)

func _build_shops(root: Node3D):
	# Shop 1: Pickaxes at (-10, 0, -24) | Shop 2: Guns at (6, 0, -24)
	_box(root, Vector3(-10, 0.5, -24), Vector3(3.2, 1.0, 1.4), Color(0.35, 0.22, 0.12))
	shop_lbl1 = Label3D.new(); shop_lbl1.position = Vector3(-10, 1.6, -24); shop_lbl1.pixel_size = 0.0022; root.add_child(shop_lbl1)
	_box(root, Vector3(6, 0.5, -24), Vector3(3.2, 1.0, 1.4), Color(0.15, 0.18, 0.24))
	shop_lbl2 = Label3D.new(); shop_lbl2.position = Vector3(6, 1.6, -24); shop_lbl2.pixel_size = 0.0022; root.add_child(shop_lbl2)

func _spawn_ores(root: Node3D):
	var spots = [Vector3(24,0.4,-28), Vector3(30,0.4,-25), Vector3(38,0.4,-29), Vector3(43,0.4,-36), Vector3(25,0.4,-42), Vector3(34,0.4,-45), Vector3(42,0.4,-50), Vector3(28,0.4,-55)]
	for pos in spots:
		var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.75, 0.75, 0.75); mi.mesh = bm; mi.position = pos; mi.rotation_degrees = Vector3(20, 35, 15); root.add_child(mi)
		var entry = {"node": mi, "pos": pos, "hp": 3, "val": 15, "respawn": 0.0}
		_roll_ore(entry); ores.append(entry)

func _roll_ore(o: Dictionary):
	var r = randf()
	var col = Color(0.85, 0.45, 0.2); o["val"] = 15; o["hp"] = 3
	if r > 0.88: col = Color(0.0, 0.95, 1.0); o["val"] = 150; o["hp"] = 8
	elif r > 0.68: col = Color(0.95, 0.15, 0.3); o["val"] = 75; o["hp"] = 6
	elif r > 0.40: col = Color(0.2, 0.95, 0.35); o["val"] = 35; o["hp"] = 4
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.emission_enabled = true; m.emission = col * 0.75
	o["node"].material_override = m; o["node"].visible = true

func _spawn_monsters(root: Node3D):
	var w = get_tree().current_scene.find_child("World", true, false)
	for pos in [Vector3(28, 0, -34), Vector3(39, 0, -42), Vector3(32, 0, -54)]:
		var m = w.monkey(pos, Color(0.08, 0.04, 0.12), true) if (w and w.has_method("monkey")) else Node3D.new()
		var lbl := Label3D.new(); lbl.position = Vector3(0, 1.5, 0); lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.pixel_size = 0.0022; lbl.modulate = Color(1, 0.2, 0.2); m.add_child(lbl)
		monsters.append({"node": m, "home": pos, "hp": 120, "respawn": 0.0, "lbl": lbl, "atk_cd": 0.0})

func _spawn_boss(root: Node3D):
	var w = get_tree().current_scene.find_child("World", true, false)
	boss_node = w.monkey(Vector3(-14, 0, -62), Color(0.12, 0.0, 0.04), true) if (w and w.has_method("monkey")) else Node3D.new()
	boss_node.scale = Vector3(1.6, 1.6, 1.6)
	boss_lbl = Label3D.new(); boss_lbl.position = Vector3(0, 1.6, 0); boss_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; boss_lbl.pixel_size = 0.0026; boss_lbl.modulate = Color(1, 0.1, 0.1); boss_node.add_child(boss_lbl)

func _process(d):
	cd = max(0.0, cd - d)
	if shop_lbl1: shop_lbl1.text = "PICKAXE SHOP (TOUCH TO BUY)\nGOLD: " + str(gold) + "G\nEQUIPPED: " + pick_names[pick_tier] + "\nNEXT: " + (pick_names[min(3, pick_tier + 1)] if pick_tier < 3 else "MAXED")
	if shop_lbl2: shop_lbl2.text = "GUN SHOP (TOUCH TO BUY)\nGOLD: " + str(gold) + "G\nEQUIPPED: " + gun_names[gun_tier] + "\nNEXT: " + (gun_names[min(2, gun_tier + 1)] if gun_tier < 2 else "MAXED")
	var gn = get_node_or_null("/root/GlobalNet")
	if gn: gn.gun_dmg = gun_dmgs[gun_tier]
	var lp = gn._get_hand_xf("left").origin if gn else Vector3.ZERO
	var rp = gn._get_hand_xf("right").origin if gn else Vector3.ZERO
	if cd <= 0.0 and (lp.distance_to(Vector3(-10, 1.1, -24)) < 1.2 or rp.distance_to(Vector3(-10, 1.1, -24)) < 1.2):
		if pick_tier < 3 and gold >= pick_costs[pick_tier + 1]:
			cd = 0.8; pick_tier += 1; gold -= pick_costs[pick_tier]
	if cd <= 0.0 and (lp.distance_to(Vector3(6, 1.1, -24)) < 1.2 or rp.distance_to(Vector3(6, 1.1, -24)) < 1.2):
		if gun_tier < 2 and gold >= gun_costs[gun_tier + 1]:
			cd = 0.8; gun_tier += 1; gold -= gun_costs[gun_tier]
	var l_tr = XRServer.get_tracker("left_hand"); var r_tr = XRServer.get_tracker("right_hand")
	var grip = (l_tr and float(l_tr.get_input("grip")) > 0.6) or (r_tr and float(r_tr.get_input("grip")) > 0.6)
	for o in ores:
		if not o["node"].visible:
			o["respawn"] -= d
			if o["respawn"] <= 0.0: _roll_ore(o)
		elif grip and cd <= 0.0 and (lp.distance_to(o["pos"]) < 1.1 or rp.distance_to(o["pos"]) < 1.1):
			cd = 0.35; o["hp"] -= pick_power[pick_tier]
			if o["hp"] <= 0:
				gold += o["val"]; o["node"].visible = false; o["respawn"] = randf_range(8.0, 16.0)
	var pl = get_tree().current_scene.find_child("VRPlayer", true, false) if get_tree().current_scene else null
	if pl == null: return
	for m in monsters:
		if not m["node"].visible:
			m["respawn"] -= d
			if m["respawn"] <= 0.0: m["hp"] = 120; m["node"].visible = true; m["node"].global_position = m["home"]
			continue
		m["lbl"].text = "CAVE STALKER (" + str(m["hp"]) + " HP)"
		var dist = m["node"].global_position.distance_to(pl.global_position)
		if dist < 14.0:
			m["node"].global_position = m["node"].global_position.move_toward(pl.global_position, 2.6 * d)
			m["node"].look_at(Vector3(pl.global_position.x, m["node"].global_position.y, pl.global_position.z), Vector3.UP)
			m["node"].rotate_y(PI)
		m["atk_cd"] = max(0.0, m["atk_cd"] - d)
		if dist < 1.2 and m["atk_cd"] <= 0.0 and gn:
			m["atk_cd"] = 1.0; gn._damage_local(30)
	if boss_node:
		if not boss_node.visible:
			boss_respawn -= d
			if boss_respawn <= 0.0: boss_hp = 500; boss_node.visible = true; boss_node.global_position = Vector3(-14, 0, -62)
		else:
			boss_lbl.text = "CORRUPTED MONKEY [" + str(boss_hp) + "/500 HP]\nTOUCH = GAME CRASH"
			var bd = boss_node.global_position.distance_to(pl.global_position)
			if bd < 22.0:
				boss_node.global_position = boss_node.global_position.move_toward(pl.global_position, 3.2 * d)
				boss_node.look_at(Vector3(pl.global_position.x, boss_node.global_position.y, pl.global_position.z), Vector3.UP)
				boss_node.rotate_y(PI)
			if bd < 1.35:
				get_tree().quit()

func hit_enemy(origin: Vector3, dir: Vector3, dmg: int) -> float:
	var best := 35.0
	for m in monsters:
		if not m["node"].visible: continue
		var p = m["node"].global_position + Vector3(0, 0.7, 0); var proj = (p - origin).dot(dir)
		if proj > 0.0 and proj < best and (origin + dir * proj).distance_to(p) < 0.65:
			best = proj; m["hp"] -= dmg
			if m["hp"] <= 0: m["node"].visible = false; m["respawn"] = 12.0; gold += 40
	if boss_node and boss_node.visible:
		var bp = boss_node.global_position + Vector3(0, 1.0, 0); var bproj = (bp - origin).dot(dir)
		if bproj > 0.0 and bproj < best and (origin + dir * bproj).distance_to(bp) < 1.0:
			best = bproj; boss_hp -= dmg
			if boss_hp <= 0: boss_node.visible = false; boss_respawn = 15.0; gold += 250
	return best

func _box(p: Node3D, pos: Vector3, sz: Vector3, col: Color):
	var sb := StaticBody3D.new(); sb.position = pos; var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = col; mi.material_override = m; sb.add_child(mi)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz; cs.shape = bs; sb.add_child(cs); p.add_child(sb)
