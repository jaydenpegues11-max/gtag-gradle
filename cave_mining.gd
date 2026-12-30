extends Node3D

var gold := 0; var speed_lvl := 0; var speed_cost := 5
var monsters := []; var statues := []; var active_event := {}
var ev_lbl: Label3D; var spd_lbl: Label3D; var cd := 0.0; var net_t := 0.0
var look_timer := 0.0; var look_watch := 0.0; var look_start_fwd := Vector3.FORWARD
var crash_t := 0.0; var black_quad: MeshInstance3D; var pending_ban := false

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
	var sb := StaticBody3D.new(); sb.position = Vector3(0, 1.1, 4.1); var sm := MeshInstance3D.new(); var sbx := BoxMesh.new(); sbx.size = Vector3(2.2, 1.3, 0.25); sm.mesh = sbx; sb.add_child(sm); root.add_child(sb)
	spd_lbl = Label3D.new(); spd_lbl.position = Vector3(0, 1.15, 3.95); spd_lbl.rotation_degrees = Vector3(0, 180, 0); spd_lbl.pixel_size = 0.0022; spd_lbl.modulate = Color(1, 0.25, 0.25); root.add_child(spd_lbl)

	# 6 Summon Altars (Frozen until tapped to required count!)
	var altars = [
		[Vector3(-12, 0, -12), "FEARING GORILLA", 8, 2, false],
		[Vector3(12, 0, -12), "GHOST BAN [1-MIN BAN]", 12, 1, true],
		[Vector3(-16, 0, -22), "PBBV // ECHO", 10, 1, false],
		[Vector3(16, 0, -22), "DAISY09 // STATIC", 10, 4, false],
		[Vector3(-12, 0, -32), "WEEPING STATUE", 14, 4, false],
		[Vector3(12, 0, -32), "J3VU // CORRUPTION", 16, 3, false]
	]
	for a in altars:
		var ped := StaticBody3D.new(); ped.position = a[0] + Vector3(0, 0.5, 0); var pm := MeshInstance3D.new(); var pbx := BoxMesh.new(); pbx.size = Vector3(1.4, 1.0, 1.4); pm.mesh = pbx; ped.add_child(pm); root.add_child(ped)
		if w and w.has_method("monkey"):
			var st = w.monkey(a[0] + Vector3(0, 1.0, 0), Color(0.2, 0.0, 0.03), a[3]); st.scale = Vector3(1.15, 1.15, 1.15)
		var lbl := Label3D.new(); lbl.position = a[0] + Vector3(0, 2.75, 0); lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.pixel_size = 0.0023; lbl.modulate = Color(1, 0.15, 0.15); root.add_child(lbl)
		statues.append({"pos": a[0] + Vector3(0, 1.4, 0), "title": a[1], "taps": 0, "req": a[2], "var": a[3], "is_ban": a[4], "lbl": lbl})

	# Monsters placed FAR from spawn (z = -56 to -180 only, no nametags, unkillable!)
	var specs = [
		[Vector3(-25, 0, -58), 3.3, 18.0, 1.0, 1],
		[Vector3(25, 0, -68), 3.3, 18.0, 1.0, 1],
		[Vector3(-18, 0, -86), 4.0, 22.0, 1.35, 2],
		[Vector3(22, 0, -98), 5.3, 22.0, 1.1, 4],
		[Vector3(-28, 0, -126), 3.6, 20.0, 1.0, 1],
		[Vector3(28, 0, -140), 3.6, 20.0, 1.0, 1],
		[Vector3(-15, 0, -158), 4.8, 25.0, 1.2, 3],
		[Vector3(0, 0, -180), 4.3, 30.0, 2.2, 2]
	]
	for sp in specs:
		var m = w.monkey(sp[0], Color(0.08, 0.01, 0.02), sp[4]) if (w and w.has_method("monkey")) else Node3D.new()
		m.scale = Vector3.ONE * sp[3]
		monsters.append({"node": m, "spd": sp[1], "rng": sp[2], "sc": sp[3], "var": sp[4]})

func _trigger_crash(ban_after := false, scream := false):
	if crash_t > 0.0: return
	crash_t = 1.4; pending_ban = ban_after
	var gn = get_node_or_null("/root/GlobalNet")
	if gn: gn._bcast({"t": "die", "id": gn.my_id, "r": gn.room})
	var afx = get_node_or_null("/root/AudioFX")
	if afx:
		afx.play_jack_death()
		if scream: afx.play_ghost_scream()
	var cam = gn._cam() if gn else null
	if cam and black_quad == null:
		black_quad = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(3.0, 3.0); black_quad.mesh = q
		var m := StandardMaterial3D.new(); m.albedo_color = Color.BLACK; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black_quad.material_override = m; black_quad.position = Vector3(0, 0, -0.25); cam.add_child(black_quad)

func _spawn_event(st: Dictionary, ghost_seed := -1):
	if not active_event.is_empty(): return
	var s = get_tree().current_scene; var w = s.find_child("World", true, false)
	var boss = w.monkey(Vector3(0, 0, -185), Color(0.45, 0.0, 0.06), st["var"]) if (w and w.has_method("monkey")) else Node3D.new()
	boss.scale = Vector3(2.8, 2.8, 2.8)
	var hb := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 1.1; sp.height = 2.2; hb.mesh = sp; hb.position = Vector3(0, 0.9, 0)
	var hm := StandardMaterial3D.new(); hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; hm.albedo_color = Color(1, 0.05, 0.05, 0.25); hm.emission_enabled = true; hm.emission = Color(1, 0, 0)
	hb.material_override = hm; boss.add_child(hb)
	ev_lbl = Label3D.new(); ev_lbl.position = Vector3(0, 2.3, 0); ev_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; ev_lbl.pixel_size = 0.003; ev_lbl.modulate = Color(1, 0.1, 0.1); boss.add_child(ev_lbl)
	active_event = {"node": boss, "timer": 90.0, "var": st["var"], "is_ban": st["is_ban"], "title": st["title"]}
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
		monsters[i]["node"].global_position = Vector3(ms[i][0], 0.0, ms[i][1]); monsters[i]["node"].rotation.y = ms[i][2]
	var ev = d.get("ev", {})
	if ev.is_empty():
		if not active_event.is_empty():
			active_event["node"].queue_free(); active_event.clear()
			var afx = get_node_or_null("/root/AudioFX"); if afx: afx.stop_ghost()
	else:
		if active_event.is_empty():
			_spawn_event({"title": ev["ti"], "var": int(ev["vr"]), "is_ban": ev["bn"] == 1}, int(ev.get("gs", 0)))
		if not active_event.is_empty():
			active_event["timer"] = float(ev["tm"]); active_event["node"].global_position = Vector3(ev["x"], 0.0, ev["z"]); active_event["node"].rotation.y = ev["ry"]

func _process(d):
	cd = max(0.0, cd - d)
	if crash_t > 0.0:
		crash_t -= d
		if crash_t <= 0.0:
			if pending_ban: FileAccess.open("user://ban.txt", FileAccess.WRITE).store_string(str(int(Time.get_unix_time_from_system()) + 60))
			get_tree().quit()
		return
	var s = get_tree().current_scene; if s == null: return
	var gn = get_node_or_null("/root/GlobalNet"); var cam = gn._cam() if gn else null
	var pl = s.find_child("VRPlayer", true, false)
	var t_pos = Vector3(cam.global_position.x, 0.0, cam.global_position.z) if cam else (pl.global_position if pl else Vector3.ZERO)
	var afx = get_node_or_null("/root/AudioFX")

	# 25% chance every 60s for "Look behind you" audio -> turning around blacks out screen + ghost scream + crash
	look_timer += d
	if look_timer >= 60.0:
		look_timer = 0.0
		if randf() < 0.25 and cam:
			look_watch = 8.0; look_start_fwd = -cam.global_transform.basis.z
			if afx: afx.play_look_behind()
	if look_watch > 0.0 and cam:
		look_watch -= d
		if look_start_fwd.dot(-cam.global_transform.basis.z) < -0.35:
			_trigger_crash(false, true); return

	if pl: pl.set("speed_mult", 1.0 + (speed_lvl * 0.25))
	if spd_lbl:
		spd_lbl.text = "=== SPEED UPGRADE ===\nGOLD: " + str(gold) + "G | SPEED: " + str(snapped(1.0 + speed_lvl * 0.25, 0.01)) + "x / 3.0x\n" + ("TOUCH (" + str(speed_cost) + "G)" if speed_lvl < 8 else "MAX!")
	var lp = gn._get_hand_xf("left").origin if gn else Vector3.ZERO; var rp = gn._get_hand_xf("right").origin if gn else Vector3.ZERO
	if cd <= 0.0 and (lp.distance_to(Vector3(0, 1.1, 3.95)) < 1.2 or rp.distance_to(Vector3(0, 1.1, 3.95)) < 1.2):
		if speed_lvl < 8 and gold >= speed_cost: cd = 0.6; gold -= speed_cost; speed_lvl += 1; speed_cost = int(ceil(speed_cost * 1.5))
	for st in statues:
		st["lbl"].text = st["title"] + "\nTAP: " + str(st["taps"]) + "/" + str(st["req"])
		if cd <= 0.0 and (lp.distance_to(st["pos"]) < 1.25 or rp.distance_to(st["pos"]) < 1.25):
			cd = 0.35; st["taps"] += 1
			if st["taps"] >= st["req"]:
				st["taps"] = 0; var gs = randi() % 6; _spawn_event(st, gs)
				if gn: gn._bcast({"t": "sum", "id": gn.my_id, "r": gn.room, "si": statues.find(st), "gs": gs})
	var cam_fwd = -cam.global_transform.basis.z if cam else Vector3.FORWARD
	for m in monsters:
		var mp = Vector3(m["node"].global_position.x, 0.0, m["node"].global_position.z); var dist = mp.distance_to(t_pos)
		if dist < m["rng"]:
			var cp = _closest_target(mp, t_pos)
			var looked = m["var"] == 4 and cam_fwd.dot((mp - t_pos).normalized()) > 0.72 and dist < 14.0
			if not looked:
				var nxt = mp.move_toward(cp, m["spd"] * d); m["node"].global_position = Vector3(nxt.x, 0.0, nxt.z)
				if cp.distance_to(m["node"].global_position) > 0.1: m["node"].look_at(Vector3(cp.x, 0.0, cp.z), Vector3.UP); m["node"].rotate_y(PI)
		if dist < 1.15 * m["sc"]: _trigger_crash(false, true)
		if _is_host() and gn:
			for pid in gn.peers.keys():
				var b: Node3D = gn.peers[pid]["body"]
				if mp.distance_to(Vector3(b.global_position.x, 0.0, b.global_position.z)) < 1.25 * m["sc"]:
					gn._bcast({"t": "kill", "id": gn.my_id, "r": gn.room, "to": pid, "bn": 0})
	if not active_event.is_empty():
		active_event["timer"] -= d
		var bn: Node3D = active_event["node"]; var bp = Vector3(bn.global_position.x, 0.0, bn.global_position.z)
		var cpb = _closest_target(bp, t_pos); var nxt_b = bp.move_toward(cpb, 6.2 * d)
		bn.global_position = Vector3(nxt_b.x, 0.0, nxt_b.z)
		if cpb.distance_to(bn.global_position) > 0.1: bn.look_at(Vector3(cpb.x, 0.0, cpb.z), Vector3.UP); bn.rotate_y(PI)
		if ev_lbl: ev_lbl.text = active_event["title"] + "\nTIME: " + str(int(ceil(active_event["timer"]))) + "s"
		if bp.distance_to(t_pos) < 2.6: _trigger_crash(active_event["is_ban"], true)
		if _is_host() and gn:
			for pid in gn.peers.keys():
				var b: Node3D = gn.peers[pid]["body"]
				if bp.distance_to(Vector3(b.global_position.x, 0.0, b.global_position.z)) < 2.7:
					gn._bcast({"t": "kill", "id": gn.my_id, "r": gn.room, "to": pid, "bn": 1 if active_event["is_ban"] else 0})
		elif active_event["timer"] <= 0.0:
			var wb = active_event["is_ban"]; bn.queue_free(); active_event.clear(); if afx: afx.stop_ghost()
			if wb: _trigger_crash(true, true)
			else: gold += 10
	net_t += d
	if net_t >= 0.1 and _is_host() and gn:
		net_t = 0.0; var arr := []
		for m in monsters: arr.append([m["node"].global_position.x, m["node"].global_position.z, m["node"].rotation.y])
		var evd := {}
		if not active_event.is_empty(): evd = {"ti": active_event["title"], "tm": active_event["timer"], "vr": active_event["var"], "bn": 1 if active_event["is_ban"] else 0, "x": active_event["node"].global_position.x, "z": active_event["node"].global_position.z, "ry": active_event["node"].rotation.y}
		gn._bcast({"t": "ai", "id": gn.my_id, "r": gn.room, "m": arr, "ev": evd})
