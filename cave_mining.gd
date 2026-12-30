extends Node3D

var gold := 0; var speed_lvl := 0; var speed_cost := 5
var monsters := []; var statues := []; var active_event := {}
var ev_lbl: Label3D; var spd_lbl: Label3D; var cd := 0.0; var net_t := 0.0
var jumpscare_t := 0.0; var scare_rig: Node3D; var pending_ban := false

func _ready():
	if FileAccess.file_exists("user://ban.txt"):
		var until = int(FileAccess.open("user://ban.txt", FileAccess.READ).get_as_text())
		if int(Time.get_unix_time_from_system()) < until:
			call_deferred("_show_ban_screen", until); return
	call_deferred("_setup_all")

func _show_ban_screen(until: int):
	var s = get_tree().current_scene; if s == null: return
	for c in s.get_children():
		if c.name != "VRPlayer": c.queue_free()
	var lbl := Label3D.new(); lbl.position = Vector3(0, 1.3, -2.5); lbl.pixel_size = 0.004; lbl.modulate = Color(1, 0.05, 0.05); s.add_child(lbl)
	while int(Time.get_unix_time_from_system()) < until:
		lbl.text = "YOU ARE BANNED FOR ONE MINUTE. HAHAHAHAH!!!\nОСТАЛОСЬ: " + str(until - int(Time.get_unix_time_from_system())) + " СЕК."
		await get_tree().create_timer(0.5).timeout
	DirAccess.remove_absolute("user://ban.txt"); get_tree().reload_current_scene()

func _setup_all():
	var s = get_tree().current_scene
	if s == null or s.find_child("HorrorDirector", true, false) != null: return
	var root := Node3D.new(); root.name = "HorrorDirector"; s.add_child(root)
	var w = s.find_child("World", true, false)

	# Speed Board Behind Spawn (0, 1.1, 4.1)
	var sb := StaticBody3D.new(); sb.position = Vector3(0, 1.1, 4.1); var sm := MeshInstance3D.new(); var sbx := BoxMesh.new(); sbx.size = Vector3(2.2, 1.3, 0.25); sm.mesh = sbx
	var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.14, 0.03, 0.04); sm.material_override = dm; sb.add_child(sm); root.add_child(sb)
	spd_lbl = Label3D.new(); spd_lbl.position = Vector3(0, 1.15, 3.95); spd_lbl.rotation_degrees = Vector3(0, 180, 0); spd_lbl.pixel_size = 0.0022; spd_lbl.modulate = Color(1, 0.25, 0.25); root.add_child(spd_lbl)

	# 6 Summon Altars in Ritual Semi-Circle (All 1000+ HP, No-Clip, Random GTag Ghost Audio)
	var altars = [
		[Vector3(-12, 0, -10), "FEARING GORILLA", 8, 1200, 2, false],
		[Vector3(12, 0, -10), "GHOST BAN [1-MIN BAN]", 12, 1500, 1, true],
		[Vector3(-16, 0, -18), "PBBV // ECHO", 10, 1400, 1, false],
		[Vector3(16, 0, -18), "DAISY09 // STATIC", 10, 1300, 4, false],
		[Vector3(-12, 0, -26), "WEEPING STATUE", 14, 1800, 4, false],
		[Vector3(12, 0, -26), "J3VU // CORRUPTION", 16, 2200, 3, false]
	]
	for a in altars: _make_statue(root, w, a[0], a[1], a[2], a[3], a[4], a[5])

	# 2 Default + 2 Unique Monsters per Map (No Nametags!)
	var specs = [
		[Vector3(-22, 0, -20), 200, 3.2, 18.0, 1.0, 1, Color(0.06, 0.01, 0.02)],
		[Vector3(22, 0, -24), 200, 3.2, 18.0, 1.0, 1, Color(0.06, 0.01, 0.02)],
		[Vector3(-25, 0, -30), 450, 3.8, 22.0, 1.35, 2, Color(0.03, 0.0, 0.01)],
		[Vector3(24, 0, -30), 400, 5.2, 22.0, 1.1, 4, Color(0.85, 0.82, 0.78)],
		[Vector3(-30, 0, -55), 200, 3.5, 19.0, 1.0, 1, Color(0.08, 0.01, 0.02)],
		[Vector3(30, 0, -68), 200, 3.5, 19.0, 1.0, 1, Color(0.08, 0.01, 0.02)],
		[Vector3(-15, 0, -72), 600, 4.6, 24.0, 1.2, 3, Color(0.15, 0.0, 0.04)],
		[Vector3(18, 0, -76), 450, 5.4, 24.0, 1.15, 4, Color(0.85, 0.82, 0.78)],
		[Vector3(-26, 0, -112), 200, 3.7, 20.0, 1.0, 1, Color(0.1, 0.0, 0.0)],
		[Vector3(26, 0, -120), 200, 3.7, 20.0, 1.0, 1, Color(0.1, 0.0, 0.0)],
		[Vector3(0, 0, -142), 1000, 4.2, 30.0, 2.2, 2, Color(0.25, 0.0, 0.03)]
	]
	for sp in specs:
		var m = w.monkey(sp[0], sp[6], sp[5]) if (w and w.has_method("monkey")) else Node3D.new()
		m.scale = Vector3.ONE * sp[4]
		monsters.append({"node": m, "home": sp[0], "hp": sp[1], "max_hp": sp[1], "spd": sp[2], "rng": sp[3], "sc": sp[4], "var": sp[5], "resp": 0.0})

func _make_statue(root: Node3D, w: Node, pos: Vector3, title: String, req: int, hp: int, vr: int, is_ban: bool):
	var ped := StaticBody3D.new(); ped.position = pos + Vector3(0, 0.5, 0); var pm := MeshInstance3D.new(); var pbx := BoxMesh.new(); pbx.size = Vector3(1.4, 1.0, 1.4); pm.mesh = pbx; ped.add_child(pm); root.add_child(ped)
	if w and w.has_method("monkey"):
		var st = w.monkey(pos + Vector3(0, 1.0, 0), Color(0.2, 0.0, 0.03), vr); st.scale = Vector3(1.15, 1.15, 1.15)
	var lbl := Label3D.new(); lbl.position = pos + Vector3(0, 2.75, 0); lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.pixel_size = 0.0023; lbl.modulate = Color(1, 0.15, 0.15); root.add_child(lbl)
	statues.append({"pos": pos + Vector3(0, 1.4, 0), "title": title, "taps": 0, "req": req, "hp": hp, "var": vr, "is_ban": is_ban, "lbl": lbl})

func _trigger_scare(ban_after := false):
	if jumpscare_t > 0.0: return
	jumpscare_t = 0.55; pending_ban = ban_after
	var afx = get_node_or_null("/root/AudioFX"); if afx: afx.trigger_jumpscare()
	var gn = get_node_or_null("/root/GlobalNet"); var cam = gn._cam() if gn else null
	var w = get_tree().current_scene.find_child("World", true, false)
	if cam and scare_rig == null and w and w.has_method("monkey"):
		scare_rig = w.monkey(Vector3(0, -1.15, -0.45), Color(0.3, 0.0, 0.02), 2)
		scare_rig.reparent(cam, false); scare_rig.position = Vector3(0, -1.25, -0.42); scare_rig.rotation_degrees = Vector3(0, 180, 0)

func _spawn_event(st: Dictionary, ghost_seed := -1):
	if not active_event.is_empty(): return
	var s = get_tree().current_scene; var w = s.find_child("World", true, false)
	var boss = w.monkey(Vector3(0, 0, -148), Color(0.45, 0.0, 0.06), st["var"]) if (w and w.has_method("monkey")) else Node3D.new()
	boss.scale = Vector3(2.8, 2.8, 2.8)
	var hb := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 1.1; sp.height = 2.2; hb.mesh = sp; hb.position = Vector3(0, 0.9, 0)
	var hm := StandardMaterial3D.new(); hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; hm.albedo_color = Color(1, 0.05, 0.05, 0.25); hm.emission_enabled = true; hm.emission = Color(1, 0, 0)
	hb.material_override = hm; boss.add_child(hb)
	ev_lbl = Label3D.new(); ev_lbl.position = Vector3(0, 2.3, 0); ev_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; ev_lbl.pixel_size = 0.003; ev_lbl.modulate = Color(1, 0.1, 0.1); boss.add_child(ev_lbl)
	active_event = {"node": boss, "hp": st["hp"], "max_hp": st["hp"], "timer": 90.0, "var": st["var"], "is_ban": st["is_ban"], "title": st["title"]}
	var afx = get_node_or_null("/root/AudioFX"); if afx: afx.play_random_ghost(ghost_seed)

func _is_host() -> bool:
	var gn = get_node_or_null("/root/GlobalNet")
	if gn == null: return true
	for pid in gn.peers.keys():
		if str(pid) < str(gn.my_id): return false
	return true

func _closest_target(from_pos: Vector3, fallback: Vector3) -> Vector3:
	var bp := fallback; var bd := from_pos.distance_to(fallback)
	var gn = get_node_or_null("/root/GlobalNet")
	if gn:
		for pid in gn.peers.keys():
			var b: Node3D = gn.peers[pid]["body"]; var pp := Vector3(b.global_position.x, 0.0, b.global_position.z)
			var dd := from_pos.distance_to(pp)
			if dd < bd: bd = dd; bp = pp
	return bp

func apply_net_ai(d: Dictionary):
	var ms = d.get("m", [])
	for i in range(min(ms.size(), monsters.size())):
		var it = ms[i]; var m = monsters[i]
		m["node"].visible = it[0] == 1; m["hp"] = int(it[1]); m["node"].global_position = Vector3(it[2], 0.0, it[3]); m["node"].rotation.y = it[4]
	var ev = d.get("ev", {})
	if ev.is_empty():
		if not active_event.is_empty():
			active_event["node"].queue_free(); active_event.clear()
			var afx = get_node_or_null("/root/AudioFX"); if afx: afx.stop_ghost()
	else:
		if active_event.is_empty():
			_spawn_event({"title": ev["ti"], "hp": int(ev["mhp"]), "var": int(ev["vr"]), "is_ban": ev["bn"] == 1}, int(ev.get("gs", 0)))
		if not active_event.is_empty():
			active_event["hp"] = int(ev["hp"]); active_event["timer"] = float(ev["tm"])
			active_event["node"].global_position = Vector3(ev["x"], 0.0, ev["z"]); active_event["node"].rotation.y = ev["ry"]

func apply_net_hit(idx: int, dmg: int):
	if idx == -1 and not active_event.is_empty():
		active_event["hp"] -= dmg
		if active_event["hp"] <= 0:
			active_event["node"].queue_free(); active_event.clear()
			var afx = get_node_or_null("/root/AudioFX"); if afx: afx.stop_ghost()
	elif idx >= 0 and idx < monsters.size():
		monsters[idx]["hp"] -= dmg
		if monsters[idx]["hp"] <= 0: monsters[idx]["node"].visible = false; monsters[idx]["resp"] = 18.0

func _process(d):
	cd = max(0.0, cd - d)
	if jumpscare_t > 0.0:
		jumpscare_t -= d
		if scare_rig: scare_rig.position = Vector3(randf_range(-0.06, 0.06), -1.25 + randf_range(-0.05, 0.05), -0.40)
		if jumpscare_t <= 0.0:
			if pending_ban: FileAccess.open("user://ban.txt", FileAccess.WRITE).store_string(str(int(Time.get_unix_time_from_system()) + 60))
			get_tree().quit()
		return
	var s = get_tree().current_scene; if s == null: return
	var gn = get_node_or_null("/root/GlobalNet"); var cam = gn._cam() if gn else null
	var pl = s.find_child("VRPlayer", true, false)
	var t_pos = Vector3(cam.global_position.x, 0.0, cam.global_position.z) if cam else (pl.global_position if pl else Vector3.ZERO)
	if pl: pl.set("speed_mult", 1.0 + (speed_lvl * 0.25))
	if spd_lbl:
		spd_lbl.text = "=== SPEED UPGRADE (+5G/KILL) ===\nGOLD: " + str(gold) + "G  |  SPEED: " + str(snapped(1.0 + speed_lvl * 0.25, 0.01)) + "x / 3.0x\n" + ("TOUCH BOARD (" + str(speed_cost) + "G)" if speed_lvl < 8 else "MAX SPEED!")
	var lp = gn._get_hand_xf("left").origin if gn else Vector3.ZERO; var rp = gn._get_hand_xf("right").origin if gn else Vector3.ZERO
	if cd <= 0.0 and (lp.distance_to(Vector3(0, 1.1, 3.95)) < 1.2 or rp.distance_to(Vector3(0, 1.1, 3.95)) < 1.2):
		if speed_lvl < 8 and gold >= speed_cost:
			cd = 0.6; gold -= speed_cost; speed_lvl += 1; speed_cost = int(ceil(speed_cost * 1.5))
	for st in statues:
		st["lbl"].text = st["title"] + "\nTAP: " + str(st["taps"]) + "/" + str(st["req"])
		if cd <= 0.0 and (lp.distance_to(st["pos"]) < 1.25 or rp.distance_to(st["pos"]) < 1.25):
			cd = 0.35; st["taps"] += 1
			if st["taps"] >= st["req"]:
				st["taps"] = 0; var gs = randi() % 6; _spawn_event(st, gs)
				if gn: gn._bcast({"t": "sum", "id": gn.my_id, "r": gn.room, "si": statues.find(st), "gs": gs})
	var afx = get_node_or_null("/root/AudioFX"); var theme := 0; var cam_fwd = -cam.global_transform.basis.z if cam else Vector3.FORWARD
	for m in monsters:
		if not m["node"].visible:
			m["resp"] -= d
			if m["resp"] <= 0.0: m["hp"] = m["max_hp"]; m["node"].visible = true; m["node"].global_position = m["home"]
			continue
		var mp = Vector3(m["node"].global_position.x, 0.0, m["node"].global_position.z)
		var dist = mp.distance_to(t_pos)
		if dist < m["rng"]:
			theme = 1
			var cp = _closest_target(mp, t_pos)
			# Weeping Statue (variant 4) freezes if looked at directly!
			var looked_at = m["var"] == 4 and cam_fwd.dot((mp - t_pos).normalized()) > 0.72 and dist < 14.0
			if not looked_at:
				var nxt = mp.move_toward(cp, m["spd"] * d)
				m["node"].global_position = Vector3(nxt.x, 0.0, nxt.z)
				if cp.distance_to(m["node"].global_position) > 0.1:
					m["node"].look_at(Vector3(cp.x, 0.0, cp.z), Vector3.UP); m["node"].rotate_y(PI)
		if dist < 1.15 * m["sc"]: _trigger_scare(false)
	if not active_event.is_empty():
		active_event["timer"] -= d
		var bn: Node3D = active_event["node"]; var bp = Vector3(bn.global_position.x, 0.0, bn.global_position.z)
		var cpb = _closest_target(bp, t_pos); var nxt_b = bp.move_toward(cpb, 6.2 * d)
		bn.global_position = Vector3(nxt_b.x, 0.0, nxt_b.z)
		if cpb.distance_to(bn.global_position) > 0.1:
			bn.look_at(Vector3(cpb.x, 0.0, cpb.z), Vector3.UP); bn.rotate_y(PI)
		if ev_lbl: ev_lbl.text = active_event["title"] + "\nHP: " + str(active_event["hp"]) + " | TIME: " + str(int(ceil(active_event["timer"]))) + "s"
		if bp.distance_to(t_pos) < 2.6: _trigger_scare(active_event["is_ban"])
		elif active_event["timer"] <= 0.0:
			var was_ban = active_event["is_ban"]; bn.queue_free(); active_event.clear(); if afx: afx.stop_ghost()
			if was_ban: _trigger_scare(true)
	if afx: afx.chase_theme = theme
	net_t += d
	if net_t >= 0.1 and _is_host() and gn:
		net_t = 0.0; var arr := []
		for m in monsters: arr.append([1 if m["node"].visible else 0, m["hp"], m["node"].global_position.x, m["node"].global_position.z, m["node"].rotation.y])
		var evd := {}
		if not active_event.is_empty(): evd = {"ti": active_event["title"], "hp": active_event["hp"], "mhp": active_event["max_hp"], "tm": active_event["timer"], "vr": active_event["var"], "bn": 1 if active_event["is_ban"] else 0, "x": active_event["node"].global_position.x, "z": active_event["node"].global_position.z, "ry": active_event["node"].rotation.y}
		gn._bcast({"t": "ai", "id": gn.my_id, "r": gn.room, "m": arr, "ev": evd})

func hit_enemy(origin: Vector3, dir: Vector3, dmg: int) -> float:
	var best := 45.0; var gn = get_node_or_null("/root/GlobalNet")
	for i in range(monsters.size()):
		var m = monsters[i]; if not m["node"].visible: continue
		var p = m["node"].global_position + Vector3(0, 0.8 * m["sc"], 0); var proj = (p - origin).dot(dir)
		if proj > 0.0 and proj < best and (origin + dir * proj).distance_to(p) < 0.85 * m["sc"]:
			best = proj; m["hp"] -= dmg
			if gn: gn._bcast({"t": "ehit", "id": gn.my_id, "r": gn.room, "i": i, "d": dmg})
			if m["hp"] <= 0: m["node"].visible = false; m["resp"] = 18.0; gold += 5
	if not active_event.is_empty():
		var bp = active_event["node"].global_position + Vector3(0, 2.2, 0); var bproj = (bp - origin).dot(dir)
		if bproj > 0.0 and bproj < best and (origin + dir * bproj).distance_to(bp) < 2.8:
			best = bproj; active_event["hp"] -= dmg
			if gn: gn._bcast({"t": "ehit", "id": gn.my_id, "r": gn.room, "i": -1, "d": dmg})
			if active_event["hp"] <= 0:
				active_event["node"].queue_free(); active_event.clear(); gold += 50
				var afx = get_node_or_null("/root/AudioFX"); if afx: afx.stop_ghost()
	return best
