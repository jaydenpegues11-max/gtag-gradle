extends Node

const SB_ID = "bdmtcrvzgxakbprfoxhn"
const SB_KEY = "sb_publishable_M_ENsYYreZuZt5Gj-IYAig_SkERWvlP"
var ws := WebSocketPeer.new()
var my_id := ""; var room := "PUBLIC"; var my_color := Color.CYAN
var peers := {}; var v_players := {}; var last_seen := {}
var hb_t := 0.0; var send_t := 0.0; var btn_cd := 0.0
var hp := 100; var ammo := 12; var reloading := false; var rel_t := 0.0; var fire_cd := 0.0
var gun_dmg := 25; var pvp_on := true
var hud: Label3D;
var local_body: Node3D
func _sync_local_gorilla(s: Node, cam: Node3D):
	if local_body == null:
		var w = s.find_child("World", true, false)
		if w and w.has_method("monkey"):
			local_body = w.monkey(Vector3.ZERO, my_color, 0)
			for mi in local_body.find_children("*", "MeshInstance3D", true, false):
				if mi.get_aabb().end.y > 0.78: mi.visible = false
	if local_body and cam:
		local_body.global_position = Vector3(cam.global_position.x, cam.global_position.y - 0.78, cam.global_position.z)
		local_body.rotation.y = cam.global_rotation.y + PI
 var fl_node: SpotLight3D; var fl_on := true; var gun: Node3D; var comp_lbl: Label3D
var mic_cap: AudioEffectCapture; var joined_topic := ""; var mic_ok := false
var keys := []

func _ready():
	randomize(); my_id = "M" + str(randi() % 900000 + 100000)
	var cols = [Color(0,0.95,1), Color(1,0.2,0.75), Color(0.25,1,0.3), Color(1,0.85,0.1), Color(0.7,0.3,1)]
	my_color = cols[randi() % cols.size()]
	ws.connect_to_url("wss://" + SB_ID + ".supabase.co/realtime/v1/websocket?apikey=" + SB_KEY + "&vsn=1.0.0")
	get_tree().create_timer(0.6).timeout.connect(func(): OS.request_permissions())
	get_tree().on_request_permissions_result.connect(func(_p, ok): if ok: _init_mic())
	if OS.get_granted_permissions().has("android.permission.RECORD_AUDIO") or OS.get_name() != "Android": _init_mic()

func _init_mic():
	if mic_ok: return
	mic_ok = true
	var b = AudioServer.bus_count; AudioServer.add_bus(b); AudioServer.set_bus_volume_db(b, -80.0)
	mic_cap = AudioEffectCapture.new(); mic_cap.buffer_length = 0.2; AudioServer.add_bus_effect(b, mic_cap)
	var mp := AudioStreamPlayer.new(); mp.stream = AudioStreamMicrophone.new(); mp.bus = AudioServer.get_bus_name(b); add_child(mp); mp.play()

func _gun_mesh() -> Node3D:
	var g := Node3D.new(); var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.12, 0.14, 0.18)
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(1, 0.1, 0.15); gm.emission_enabled = true; gm.emission = Color(1, 0.1, 0.15)
	var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.055, 0.065, 0.28); b.mesh = bm; b.position = Vector3(0, 0.02, -0.12); b.material_override = dm; g.add_child(b)
	var tp := MeshInstance3D.new(); var tm := BoxMesh.new(); tm.size = Vector3(0.06, 0.07, 0.04); tp.mesh = tm; tp.position = Vector3(0, 0.02, -0.26); tp.material_override = gm; g.add_child(tp)
	return g

func _get_hand_xf(side: String) -> Transform3D:
	var s = get_tree().current_scene; var orig = s.find_child("*Origin*", true, false) if s else null
	var base = orig.global_transform if orig else Transform3D.IDENTITY
	var tr = XRServer.get_tracker(side + "_hand")
	if tr and tr.get_pose("default"): return base * tr.get_pose("default").transform
	var c = _cam(); return c.global_transform.translated(Vector3(0.25 if side == "right" else -0.25, -0.3, -0.25)) if c else Transform3D.IDENTITY

func _build_computer(s: Node):
	var c := Node3D.new(); c.name = "ChromaComp"; c.position = Vector3(2.4, 0.0, -2.2); c.rotation_degrees = Vector3(0, -35, 0); s.add_child(c)
	var sb := StaticBody3D.new(); sb.position = Vector3(0, 0.45, 0); var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.3, 0.9, 0.65); mi.mesh = bm
	var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.08, 0.02, 0.03); mi.material_override = dm; sb.add_child(mi)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = bm.size; cs.shape = bs; sb.add_child(cs); c.add_child(sb)
	comp_lbl = Label3D.new(); comp_lbl.position = Vector3(0, 1.25, -0.15); comp_lbl.pixel_size = 0.0021; comp_lbl.modulate = Color(1.0, 0.15, 0.15); c.add_child(comp_lbl)
	var rows = [["1","2","3","4","5","6","7","8","9","0"],["A","B","C","D","E","F","G","H","M","P"],["PUBLIC","MONKE1","CHROMA","DEL","PVP"]]
	for r in range(3):
		for i in range(rows[r].size()):
			var k = rows[r][i]; var sp = 0.25 if r == 2 else 0.12
			var pos = Vector3((i - (rows[r].size() - 1) / 2.0) * sp, 0.93, 0.05 + (r - 1) * 0.13)
			var km := MeshInstance3D.new(); var kbx := BoxMesh.new(); kbx.size = Vector3(0.22 if r == 2 else 0.1, 0.03, 0.09); km.mesh = kbx; km.position = pos; c.add_child(km)
			var kl := Label3D.new(); kl.text = k; kl.position = pos + Vector3(0, 0.02, 0); kl.rotation_degrees = Vector3(-90, 0, 0); kl.pixel_size = 0.002; c.add_child(kl)
			keys.append({"node": km, "k": k})

func _switch_room(new_room: String):
	if new_room == room: return
	_bcast({"t": "bye", "id": my_id, "r": room})
	if joined_topic != "" and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify({"topic": joined_topic, "event": "phx_leave", "payload": {}, "ref": "9"}))
	room = new_room; joined_topic = ""
	for pid in peers.keys(): peers[pid]["root"].queue_free()
	peers.clear(); v_players.clear(); last_seen.clear()

func _damage_local(dmg: int):
	hp = max(0, hp - dmg)
	if hp <= 0:
		hp = 100; ammo = 12; reloading = false
		var pl = get_tree().current_scene.find_child("VRPlayer", true, false)
		if pl: pl.global_position = Vector3(0, 0.2, 0)

func _process(delta):
	ws.poll(); btn_cd = max(0.0, btn_cd - delta); fire_cd = max(0.0, fire_cd - delta)
	var s = get_tree().current_scene; var cam = _cam()
	if s and cam: _sync_local_gorilla(s, cam)
	if s and cam and hud == null:
		hud = Label3D.new(); hud.position = Vector3(0, -0.22, -0.75); hud.pixel_size = 0.0008; hud.modulate = Color(1.0, 0.2, 0.2); cam.add_child(hud)
	pass
	if s and fl_node == null: fl_node = SpotLight3D.new(); fl_node.spot_range = 28.0; fl_node.spot_angle = 34.0; fl_node.light_energy = 4.5; s.add_child(fl_node)
	if fl_node: fl_node.global_transform = _get_hand_xf("left"); fl_node.visible = fl_on
	if s and comp_lbl == null: _build_computer(s)
	var lp = _get_hand_xf("left").origin; var rp = _get_hand_xf("right").origin
	pass
	if btn_cd <= 0.0:
		for item in keys:
			var kp = item["node"].global_position
			if lp.distance_to(kp) < 0.11 or rp.distance_to(kp) < 0.11:
				btn_cd = 0.35; var k: String = item["k"]
				if k == "PUBLIC": _switch_room("PUBLIC")
				elif k in ["MONKE1", "CHROMA"]: _switch_room(k)
				elif k == "PVP": pvp_on = not pvp_on
				elif k == "DEL" and room.length() > 1: _switch_room(room.substr(0, room.length() - 1))
				elif k.length() == 1 and room.length() < 8: _switch_room(room + k)
				break
	if reloading:
		rel_t -= delta
		if rel_t <= 0.0: reloading = false; ammo = 12
	var st = ws.get_ready_state()
	if hud:
		hud.text = "HP: " + str(hp) + " | AMMO: " + ("RELOAD" if reloading else str(ammo)) + " | ОШИБКА: 0x00\nROOM: " + room + " [" + ("ONLINE" if st == 1 else "CONN") + " | " + str(peers.size() + 1) + "P] PVP:" + ("ON" if pvp_on else "OFF")
	if comp_lbl:
		comp_lbl.text = "=== ТЕРМИНАЛ_ГНИЛИ_0xDEAD ===\nROOM: " + room + "  |  PLAYERS: " + str(peers.size() + 1) + "\nPVP: " + ("ON" if pvp_on else "OFF") + "  |  КОД: ПОВРЕЖДЕН\nНАЖМИ КЛАВИШУ РУКОЙ ([PUBLIC] = ОБЩИЙ)"
	var l_xr = XRServer.get_tracker("left_hand")
	if l_xr and l_xr.get_input("ax_button") and btn_cd <= 0.0:
		btn_cd = 0.5; fl_on = not fl_on
		var trig = r_xr.get_input("trigger")
		if typeof(trig) == TYPE_FLOAT and trig > 0.65 and fire_cd <= 0.0 and not reloading:
			if ammo > 0:
				fire_cd = 0.22; ammo -= 1; _shoot(gun)
				if ammo == 0: reloading = true; rel_t = 1.2
			else: reloading = true; rel_t = 1.2
	if st == WebSocketPeer.STATE_OPEN:
		var topic = "realtime:chroma_" + room
		if joined_topic != topic:
			joined_topic = topic
			ws.send_text(JSON.stringify({"topic": topic, "event": "phx_join", "payload": {"config": {"broadcast": {"self": false}}}, "ref": "1"}))
		hb_t += delta
		if hb_t >= 20.0: hb_t = 0.0; ws.send_text(JSON.stringify({"topic": "phoenix", "event": "heartbeat", "payload": {}, "ref": "2"}))
		while ws.get_available_packet_count() > 0:
			var msg = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if typeof(msg) == TYPE_DICTIONARY and msg.get("event", "") == "broadcast":
				_handle_pkt(msg.get("payload", {}).get("payload", {}))
		send_t += delta
		if send_t >= 0.05: send_t = 0.0; _send_pose(); _send_vc()
	var now = Time.get_ticks_msec() / 1000.0
	for pid in last_seen.keys():
		if now - last_seen[pid] > 3.5:
			if peers.has(pid): peers[pid]["root"].queue_free(); peers.erase(pid)
			v_players.erase(pid); last_seen.erase(pid)

func _bcast(d: Dictionary):
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN and joined_topic != "":
		ws.send_text(JSON.stringify({"topic": joined_topic, "event": "broadcast", "payload": {"type": "broadcast", "event": "g", "payload": d}, "ref": "3"}))

func _handle_pkt(d: Dictionary):
	var pid = str(d.get("id", "")); if pid == "" or pid == my_id: return
	if d.get("r", room) != room: return
	var t = d.get("t", "")
	if t == "bye":
		if peers.has(pid): peers[pid]["root"].queue_free(); peers.erase(pid)
		v_players.erase(pid); last_seen.erase(pid)
	elif t == "die":
		var afx = get_node_or_null("/root/AudioFX")
		if afx: afx.play_jack_death()
	elif t == "die":
		var afx = get_node_or_null("/root/AudioFX")
		if afx: afx.play_jack_death()
	elif t == "sum":
		var cm = get_node_or_null("/root/CaveMining")
		var si = int(d.get("si", 0))
		if cm and si >= 0 and si < cm.statues.size():
			cm._spawn_event(cm.statues[si], int(d.get("gs", 0)))
	elif t == "ai":
		var cm = get_node_or_null("/root/CaveMining")
		if cm: cm.apply_net_ai(d)
	elif t == "kill" and d.get("to", "") == my_id:
		var cm = get_node_or_null("/root/CaveMining")
		if cm: cm._trigger_crash(d.get("bn", 0) == 1, true)
	elif t == "p": _update_peer(d)
	elif t == "s": _tracer(Vector3(d["o"][0], d["o"][1], d["o"][2]), Vector3(d["e"][0], d["e"][1], d["e"][2]))
	elif t == "h" and d.get("to", "") == my_id and pvp_on: _damage_local(int(d.get("d", 25)))
	elif t == "v" and v_players.has(pid):
		var raw = Marshalls.base64_to_raw(d.get("b", "")); var pb: AudioStreamGeneratorPlayback = v_players[pid].get_stream_playback()
		if pb:
			for i in range(raw.size()):
				if pb.can_push_buffer(1): var v = (float(raw[i]) / 127.5) - 1.0; pb.push_frame(Vector2(v, v))

func _send_vc():
	if mic_cap == null or mic_cap.get_frames_available() < 512: return
	var buf = mic_cap.get_buffer(512); var pcm = PackedByteArray(); pcm.resize(512); var loud = false
	for i in range(512):
		var v = clamp((buf[i].x + buf[i].y) * 1.6, -1.0, 1.0)
		if abs(v) > 0.005: loud = true
		pcm[i] = int((v + 1.0) * 127.5)
	if loud: _bcast({"t": "v", "id": my_id, "r": room, "b": Marshalls.raw_to_base64(pcm)})

func _shoot(rh: Node3D):
	var o = rh.global_position + (-rh.global_transform.basis.z * 0.28); var dir = -rh.global_transform.basis.z.normalized()
	var cm = get_node_or_null("/root/CaveMining")
	var bd = cm.hit_enemy(o, dir, gun_dmg) if cm else 40.0
	var ep = o + dir * bd; var hid = ""
	if pvp_on:
		for pid in peers.keys():
			var pp = peers[pid]["body"].global_position + Vector3(0, 0.65, 0); var proj = (pp - o).dot(dir)
			if proj > 0.0 and proj < bd and (o + dir * proj).distance_to(pp) < 0.45:
				bd = proj; ep = o + dir * proj; hid = pid
	_tracer(o, ep); _bcast({"t": "s", "id": my_id, "r": room, "o": [o.x, o.y, o.z], "e": [ep.x, ep.y, ep.z]})
	if hid != "": _bcast({"t": "h", "id": my_id, "r": room, "to": hid, "d": gun_dmg})

func _tracer(a: Vector3, b: Vector3):
	var s = get_tree().current_scene; if s == null: return
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.022, 0.022, max(0.05, a.distance_to(b))); mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1, 0.1, 0.1); m.emission_enabled = true; m.emission = Color(1, 0.05, 0.05)
	mi.material_override = m; s.add_child(mi); mi.global_position = a.lerp(b, 0.5); mi.look_at(b, Vector3.UP)
	get_tree().create_timer(0.12).timeout.connect(mi.queue_free)

func _send_pose():
	var c = _cam(); if c == null: return
	var hp_v = c.global_position; var lp = _get_hand_xf("left").origin; var rp = _get_hand_xf("right").origin
	_bcast({"t": "p", "id": my_id, "r": room, "c": my_color.to_html(), "h": [hp_v.x, hp_v.y, hp_v.z, c.global_rotation.y], "l": [lp.x, lp.y, lp.z], "r_h": [rp.x, rp.y, rp.z]})

func _arm_seg(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = 0.055; cm.height = 0.4; mi.mesh = cm
	var m := StandardMaterial3D.new(); m.albedo_color = col; mi.material_override = m; return mi

func _update_arm(seg: MeshInstance3D, a: Vector3, b: Vector3):
	seg.global_position = a.lerp(b, 0.5); seg.look_at(b, Vector3.UP); seg.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	seg.scale = Vector3(1, max(0.2, a.distance_to(b) / 0.4), 1)

func _update_peer(d: Dictionary):
	var pid: String = d["id"]; last_seen[pid] = Time.get_ticks_msec() / 1000.0
	if not peers.has(pid):
		var w = get_tree().current_scene.find_child("World", true, false); var col = Color.html(d.get("c", "00ffff"))
		var root := Node3D.new(); var body = w.monkey(Vector3.ZERO, col, 0) if (w and w.has_method("monkey")) else Node3D.new()
		var lh = w.hand(col) if (w and w.has_method("hand")) else Node3D.new(); var rh = w.hand(col) if (w and w.has_method("hand")) else Node3D.new()
		var la = _arm_seg(col); var ra = _arm_seg(col); pass
		var tag := Label3D.new(); tag.text = pid; tag.position = Vector3(0, 1.55, 0); tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.pixel_size = 0.0025
		var vp := AudioStreamPlayer3D.new(); var g := AudioStreamGenerator.new(); g.mix_rate = AudioServer.get_mix_rate(); g.buffer_length = 0.3; vp.stream = g; vp.max_distance = 25.0
		body.add_child(tag); body.add_child(vp); vp.play(); v_players[pid] = vp
		root.add_child(body); root.add_child(lh); root.add_child(rh); root.add_child(la); root.add_child(ra); get_tree().current_scene.add_child(root)
		peers[pid] = {"root": root, "body": body, "lh": lh, "rh": rh, "la": la, "ra": ra}
	var p = peers[pid]; var h = d["h"]; var l = d["l"]; var r = d.get("r_h", d.get("r", l))
	p["body"].global_position = Vector3(h[0], h[1] - 0.75, h[2]); p["body"].rotation.y = h[3] + PI
	var lp = Vector3(l[0], l[1], l[2]); var rp = Vector3(r[0], r[1], r[2])
	p["lh"].global_position = lp; p["rh"].global_position = rp
	var sh_l = p["body"].to_global(Vector3(-0.24, 0.74, 0)); var sh_r = p["body"].to_global(Vector3(0.24, 0.74, 0))
	_update_arm(p["la"], sh_l, lp); _update_arm(p["ra"], sh_r, rp)

func _cam() -> Node3D:
	var s = get_tree().current_scene; return s.find_child("*Camera*", true, false) if s else null
