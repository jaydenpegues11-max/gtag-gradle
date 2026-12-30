extends Node3D

var gold := 0
var speed_lvl := 0
var speed_cost := 5
var monsters := []
var statues := []
var active_event := {}
var ev_lbl: Label3D
var spd_lbl: Label3D
var cd := 0.0
var jumpscare_t := 0.0
var scare_mesh: MeshInstance3D
var pending_ban := false

func _ready():
	if FileAccess.file_exists("user://ban.txt"):
		var until = int(FileAccess.open("user://ban.txt", FileAccess.READ).get_as_text())
		if int(Time.get_unix_time_from_system()) < until:
			call_deferred("_show_ban_screen", until)
			return
	call_deferred("_setup_all")

func _show_ban_screen(until: int):
	var s = get_tree().current_scene; if s == null: return
	for c in s.get_children():
		if c.name != "VRPlayer": c.queue_free()
	var lbl := Label3D.new(); lbl.position = Vector3(0, 1.3, -2.5); lbl.pixel_size = 0.004; lbl.modulate = Color(1, 0.05, 0.05); s.add_child(lbl)
	while int(Time.get_unix_time_from_system()) < until:
		var rem = until - int(Time.get_unix_time_from_system())
		lbl.text = "YOU ARE BANNED FOR ONE MINUTE. HAHAHAHAH!!!\nОСТАЛОСЬ: " + str(rem) + " СЕК."
		await get_tree().create_timer(0.5).timeout
	DirAccess.remove_absolute("user://ban.txt")
	get_tree().reload_current_scene()

func _setup_all():
	var s = get_tree().current_scene
	if s == null or s.find_child("HorrorDirector", true, false) != null: return
	var root := Node3D.new(); root.name = "HorrorDirector"; s.add_child(root)
	var w = s.find_child("World", true, false)

	# Speed Upgrade Board Behind Spawn at (0, 1.1, 3.7)
	var sb := StaticBody3D.new(); sb.position = Vector3(0, 1.1, 3.7); var sm := MeshInstance3D.new(); var sbx := BoxMesh.new(); sbx.size = Vector3(2.2, 1.3, 0.25); sm.mesh = sbx
	var dmat := StandardMaterial3D.new(); dmat.albedo_color = Color(0.14, 0.03, 0.04); sm.material_override = dmat; sb.add_child(sm); root.add_child(sb)
	spd_lbl = Label3D.new(); spd_lbl.position = Vector3(0, 1.15, 3.55); spd_lbl.rotation_degrees = Vector3(0, 180, 0); spd_lbl.pixel_size = 0.0022; spd_lbl.modulate = Color(1, 0.25, 0.25); root.add_child(spd_lbl)

	# 2 Summon Statues in Courtyard (Run Rabbit Run + GTag Ghost Ban)
	_make_statue(root, w, Vector3(-7.5, 0, -10), "FEARING GORILLA\n[RUN RABBIT RUN]", 10, 1200, 5, false)
	_make_statue(root, w, Vector3(7.5, 0, -10), "GHOST BAN\n[ПРИЗРАК БАНА]", 15, 1500, 6, true)

	# 2 Default + 1 Unique Monster per Map (No Nametags!)
	var specs = [
		[Vector3(-16, 0, -18), 200, 3.2, 16.0, 1.0, 1, 1, Color(0.12, 0.02, 0.03)],
		[Vector3(16, 0, -22), 200, 3.2, 16.0, 1.0, 1, 1, Color(0.12, 0.02, 0.03)],
		[Vector3(-18, 0, -27), 450, 3.8, 20.0, 1.35, 2, 2, Color(0.05, 0.0, 0.02)],
		[Vector3(-28, 0, -50), 200, 3.4, 17.0, 1.0, 1, 1, Color(0.15, 0.01, 0.02)],
		[Vector3(28, 0, -62), 200, 3.4, 17.0, 1.0, 1, 1, Color(0.15, 0.01, 0.02)],
		[Vector3(0, 0, -65), 600, 4.5, 22.0, 1.15, 3, 3, Color(0.22, 0.0, 0.06)],
		[Vector3(-22, 0, -100), 200, 3.6, 18.0, 1.0, 1, 1, Color(0.18, 0.0, 0.0)],
		[Vector3(22, 0, -108), 200, 3.6, 18.0, 1.0, 1, 1, Color(0.18, 0.0, 0.0)],
		[Vector3(0, 0, -135), 1000, 4.1, 28.0, 2.2, 2, 4, Color(0.35, 0.0, 0.04)]
	]
	for sp in specs:
		var m = w.monkey(sp[0], sp[7], sp[5]) if (w and w.has_method("monkey")) else Node3D.new()
		m.scale = Vector3.ONE * sp[4]
		monsters.append({"node": m, "home": sp[0], "hp": sp[1], "max_hp": sp[1], "spd": sp[2], "rng": sp[3], "sc": sp[4], "thm": sp[6], "resp": 0.0})

func _make_statue(root: Node3D, w: Node, pos: Vector3, title: String, req: int, hp: int, thm: int, is_ban: bool):
	var ped := StaticBody3D.new(); ped.position = pos + Vector3(0, 0.5, 0); var pm := MeshInstance3D.new(); var pbx := BoxMesh.new(); pbx.size = Vector3(1.5, 1.0, 1.5); pm.mesh = pbx; ped.add_child(pm); root.add_child(ped)
	if w and w.has_method("monkey"):
		var st = w.monkey(pos + Vector3(0, 1.0, 0), Color(0.25, 0.0, 0.04), 2 if not is_ban else 3)
		st.scale = Vector3(1.2, 1.2, 1.2)
	var lbl := Label3D.new(); lbl.position = pos + Vector3(0, 2.7, 0); lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.pixel_size = 0.0024; lbl.modulate = Color(1, 0.15, 0.15); root.add_child(lbl)
	statues.append({"pos": pos + Vector3(0, 1.4, 0), "title": title, "taps": 0, "req": req, "hp": hp, "thm": thm, "is_ban": is_ban, "lbl": lbl})

func _trigger_scare(ban_after := false):
	if jumpscare_t > 0.0: return
	jumpscare_t = 0.55; pending_ban = ban_after
	var afx = get_node_or_null("/root/AudioFX"); if afx: afx.trigger_jumpscare()
	var gn = get_node_or_null("/root/GlobalNet"); var cam = gn._cam() if gn else null
	if cam and scare_mesh == null:
		scare_mesh = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.4, 1.4); scare_mesh.mesh = q
		var m := StandardMaterial3D.new(); m.albedo_color = Color(1, 0, 0); m.emission_enabled = true; m.emission = Color(1, 0.05, 0.05)
		scare_mesh.material_override = m; scare_mesh.position = Vector3(0, 0, -0.35); cam.add_child(scare_mesh)

func _spawn_event(st: Dictionary):
	if not active_event.is_empty(): return
	var s = get_tree().current_scene; var w = s.find_child("World", true, false)
	var boss = w.monkey(Vector3(0, 0, -142), Color(0.5, 0.0, 0.08), 2 if not st["is_ban"] else 3) if (w and w.has_method("monkey")) else Node3D.new()
	boss.scale = Vector3(2.8, 2.8, 2.8)
	# Translucent Hitbox Visualizer Sphere
	var hb := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 1.1; sp.height = 2.2; hb.mesh = sp; hb.position = Vector3(0, 0.9, 0)
	var hm := StandardMaterial3D.new(); hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; hm.albedo_color = Color(1, 0.05, 0.05, 0.28); hm.emission_enabled = true; hm.emission = Color(1, 0, 0)
	hb.material_override = hm; boss.add_child(hb)
	ev_lbl = Label3D.new(); ev_lbl.position = Vector3(0, 2.2, 0); ev_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; ev_lbl.pixel_size = 0.003; ev_lbl.modulate = Color(1, 0.1, 0.1); boss.add_child(ev_lbl)
	active_event = {"node": boss, "hp": st["hp"], "max_hp": st["hp"], "timer": 90.0, "thm": st["thm"], "is_ban": st["is_ban"], "title": st["title"]}

func _process(d):
	cd = max(0.0, cd - d)
	if jumpscare_t > 0.0:
		jumpscare_t -= d
		if scare_mesh: scare_mesh.visible = int(jumpscare_t * 30.0) % 2 == 0
		if jumpscare_t <= 0.0:
			if pending_ban: FileAccess.open("user://ban.txt", FileAccess.WRITE).store_string(str(int(Time.get_unix_time_from_system()) + 60))
			get_tree().quit()
		return
	var s = get_tree().current_scene; if s == null: return
	var gn = get_node_or_null("/root/GlobalNet"); var cam = gn._cam() if gn else null
	var pl = s.find_child("VRPlayer", true, false)
	var target_pos = Vector3(cam.global_position.x, 0.0, cam.global_position.z) if cam else (pl.global_position if pl else Vector3.ZERO)
	if pl: pl.set("speed_mult", 1.0 + (speed_lvl * 0.25))
	if spd_lbl:
		spd_lbl.text = "=== SPEED UPGRADE (+5G/KILL) ===\nGOLD: " + str(gold) + "G  |  SPEED: " + str(snapped(1.0 + speed_lvl * 0.25, 0.01)) + "x / 3.0x\n" + ("TOUCH BOARD TO BUY (" + str(speed_cost) + "G)" if speed_lvl < 8 else "MAX SPEED REACHED!")
	var lp = gn._get_hand_xf("left").origin if gn else Vector3.ZERO
	var rp = gn._get_hand_xf("right").origin if gn else Vector3.ZERO
	if cd <= 0.0 and (lp.distance_to(Vector3(0, 1.1, 3.6)) < 1.2 or rp.distance_to(Vector3(0, 1.1, 3.6)) < 1.2):
		if speed_lvl < 8 and gold >= speed_cost:
			cd = 0.6; gold -= speed_cost; speed_lvl += 1; speed_cost = int(ceil(speed_cost * 1.5))
	for st in statues:
		st["lbl"].text = st["title"] + "\nTAP WITH HAND: " + str(st["taps"]) + "/" + str(st["req"])
		if cd <= 0.0 and (lp.distance_to(st["pos"]) < 1.25 or rp.distance_to(st["pos"]) < 1.25):
			cd = 0.35; st["taps"] += 1
			if st["taps"] >= st["req"]: st["taps"] = 0; _spawn_event(st)
	var afx = get_node_or_null("/root/AudioFX")
	var theme := 0; var best_d := 999.0
	for m in monsters:
		if not m["node"].visible:
			m["resp"] -= d
			if m["resp"] <= 0.0: m["hp"] = m["max_hp"]; m["node"].visible = true; m["node"].global_position = m["home"]
			continue
		var m_pos = Vector3(m["node"].global_position.x, 0.0, m["node"].global_position.z)
		var dist = m_pos.distance_to(target_pos)
		if dist < m["rng"]:
			if dist < best_d: best_d = dist; theme = m["thm"]
			var nxt = m_pos.move_toward(target_pos, m["spd"] * d)
			m["node"].global_position = Vector3(nxt.x, 0.0, nxt.z)
			if target_pos.distance_to(m["node"].global_position) > 0.1:
				m["node"].look_at(Vector3(target_pos.x, 0.0, target_pos.z), Vector3.UP); m["node"].rotate_y(PI)
		if dist < 1.15 * m["sc"]: _trigger_scare(false)
	if not active_event.is_empty():
		theme = active_event["thm"]; active_event["timer"] -= d
		var bn: Node3D = active_event["node"]
		var b_pos = Vector3(bn.global_position.x, 0.0, bn.global_position.z)
		# No-clip super-fast chase (player at 3.0x max speed outruns it!)
		var nxt_b = b_pos.move_toward(target_pos, 6.2 * d)
		bn.global_position = Vector3(nxt_b.x, 0.0, nxt_b.z)
		if target_pos.distance_to(bn.global_position) > 0.1:
			bn.look_at(Vector3(target_pos.x, 0.0, target_pos.z), Vector3.UP); bn.rotate_y(PI)
		if ev_lbl: ev_lbl.text = active_event["title"] + "\nHP: " + str(active_event["hp"]) + " | TIME: " + str(int(ceil(active_event["timer"]))) + "s"
		if b_pos.distance_to(target_pos) < 2.6: _trigger_scare(active_event["is_ban"])
		elif active_event["timer"] <= 0.0:
			var was_ban = active_event["is_ban"]; bn.queue_free(); active_event.clear()
			if was_ban: _trigger_scare(true)
	if afx: afx.chase_theme = theme

func hit_enemy(origin: Vector3, dir: Vector3, dmg: int) -> float:
	var best := 45.0
	for m in monsters:
		if not m["node"].visible: continue
		var p = m["node"].global_position + Vector3(0, 0.8 * m["sc"], 0); var proj = (p - origin).dot(dir)
		if proj > 0.0 and proj < best and (origin + dir * proj).distance_to(p) < 0.8 * m["sc"]:
			best = proj; m["hp"] -= dmg
			if m["hp"] <= 0: m["node"].visible = false; m["resp"] = 18.0; gold += 5
	if not active_event.is_empty():
		var bp = active_event["node"].global_position + Vector3(0, 2.2, 0); var bproj = (bp - origin).dot(dir)
		if bproj > 0.0 and bproj < best and (origin + dir * bproj).distance_to(bp) < 2.8:
			best = bproj; active_event["hp"] -= dmg
			if active_event["hp"] <= 0: active_event["node"].queue_free(); active_event.clear(); gold += 50
	return best
