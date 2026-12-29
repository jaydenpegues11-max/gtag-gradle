extends Node

const SB_ID = "bdmtcrvzgxakbprfoxhn"
const SB_KEY = "sb_publishable_M_ENsYYreZuZt5Gj-IYAig_SkERWvlP"
var ws := WebSocketPeer.new()
var my_id := ""
var room := "PUBLIC"
var my_color := Color.CYAN
var peers := {}
var v_players := {}
var last_seen := {}
var hb_t := 0.0
var send_t := 0.0
var rooms := ["PUBLIC", "MONKE1", "MONKE2", "CHROMA", "PRIVATE"]
var r_idx := 0
var btn_cd := 0.0
var hp := 100
var ammo := 12
var reloading := false
var rel_t := 0.0
var fire_cd := 0.0
var hud: Label3D
var gun: Node3D
var mic_cap: AudioEffectCapture
var joined_topic := ""
var mic_started := false

func _ready():
	randomize()
	my_id = "M" + str(randi() % 900000 + 100000)
	var cols = [Color(0,0.95,1), Color(1,0.2,0.75), Color(0.25,1,0.3), Color(1,0.85,0.1), Color(0.7,0.3,1)]
	my_color = cols[randi() % cols.size()]
	var u = "wss://" + SB_ID + ".supabase.co/realtime/v1/websocket?apikey=" + SB_KEY + "&vsn=1.0.0"
	ws.connect_to_url(u)
	OS.request_permissions()
	get_tree().on_request_permissions_result.connect(func(_p, ok): if ok: _init_mic())
	if OS.get_granted_permissions().has("android.permission.RECORD_AUDIO") or OS.get_name() != "Android":
		_init_mic()

func _init_mic():
	if mic_started: return
	mic_started = true
	var b = AudioServer.bus_count
	AudioServer.add_bus(b)
	AudioServer.set_bus_mute(b, true)
	mic_cap = AudioEffectCapture.new()
	mic_cap.buffer_length = 0.2
	AudioServer.add_bus_effect(b, mic_cap)
	var mp := AudioStreamPlayer.new()
	mp.stream = AudioStreamMicrophone.new()
	mp.bus = AudioServer.get_bus_name(b)
	add_child(mp)
	mp.play()

func _gun_mesh() -> Node3D:
	var g := Node3D.new()
	var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.12, 0.14, 0.18)
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0, 0.95, 1); gm.emission_enabled = true; gm.emission = Color(0, 0.95, 1)
	var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.055, 0.065, 0.28); b.mesh = bm; b.position = Vector3(0, 0.02, -0.12); b.material_override = dm; g.add_child(b)
	var gr := MeshInstance3D.new(); var grm := BoxMesh.new(); grm.size = Vector3(0.045, 0.13, 0.05); gr.mesh = grm; gr.position = Vector3(0, -0.045, 0); gr.rotation_degrees = Vector3(18, 0, 0); gr.material_override = dm; g.add_child(gr)
	var tp := MeshInstance3D.new(); var tm := BoxMesh.new(); tm.size = Vector3(0.06, 0.07, 0.04); tp.mesh = tm; tp.position = Vector3(0, 0.02, -0.26); tp.material_override = gm; g.add_child(tp)
	return g

func _get_hand_xf(side: String) -> Transform3D:
	var s = get_tree().current_scene
	var orig = s.find_child("*Origin*", true, false) if s else null
	var base_xf = orig.global_transform if orig else Transform3D.IDENTITY
	var tr = XRServer.get_tracker(side + "_hand")
	if tr:
		var pose = tr.get_pose("default")
		if pose: return base_xf * pose.transform
	var cam = _cam()
	return cam.global_transform.translated(Vector3(0.25 if side == "right" else -0.25, -0.3, -0.25)) if cam else Transform3D.IDENTITY

func _process(delta):
	ws.poll()
	btn_cd = max(0.0, btn_cd - delta); fire_cd = max(0.0, fire_cd - delta)
	var s = get_tree().current_scene
	var cam = _cam()
	if s and cam and hud == null:
		hud = Label3D.new(); hud.position = Vector3(0, -0.22, -0.75); hud.pixel_size = 0.00085; hud.modulate = Color(0.3, 1.0, 0.85); cam.add_child(hud)
	if s and gun == null:
		gun = _gun_mesh(); s.add_child(gun)
	if gun: gun.global_transform = _get_hand_xf("right")
	if reloading:
		rel_t -= delta
		if rel_t <= 0.0: reloading = false; ammo = 12
	var st = ws.get_ready_state()
	if hud:
		var ns = "ONLINE" if st == WebSocketPeer.STATE_OPEN else ("ST:" + str(st))
		var as_txt = "RELOAD..." if reloading else (str(ammo) + "/12")
		hud.text = "HP: " + str(hp) + "/100 | AMMO: " + as_txt + "\nROOM: " + room + " [" + ns + " | " + str(peers.size() + 1) + "P]\n[LEFT X] ROOM   [RIGHT A] RELOAD"
	var l_xr = XRServer.get_tracker("left_hand")
	if l_xr and l_xr.get_input("ax_button") and btn_cd <= 0.0:
		btn_cd = 0.6; r_idx = (r_idx + 1) % rooms.size(); room = rooms[r_idx]; joined_topic = ""; _clear_peers()
	var r_xr = XRServer.get_tracker("right_hand")
	if r_xr and gun:
		if r_xr.get_input("ax_button") and not reloading and ammo < 12: reloading = true; rel_t = 1.2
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
		if hb_t >= 20.0:
			hb_t = 0.0; ws.send_text(JSON.stringify({"topic": "phoenix", "event": "heartbeat", "payload": {}, "ref": "2"}))
		while ws.get_available_packet_count() > 0:
			var msg = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if typeof(msg) == TYPE_DICTIONARY and msg.get("event", "") == "broadcast":
				_handle_pkt(msg.get("payload", {}).get("payload", {}))
		send_t += delta
		if send_t >= 0.05: send_t = 0.0; _send_pose(); _send_vc()
	var now = Time.get_ticks_msec() / 1000.0
	for pid in last_seen.keys():
		if now - last_seen[pid] > 4.0: _remove_peer(pid)

func _bcast(d: Dictionary):
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN and joined_topic != "":
		ws.send_text(JSON.stringify({"topic": joined_topic, "event": "broadcast", "payload": {"type": "broadcast", "event": "g", "payload": d}, "ref": "3"}))

func _handle_pkt(d: Dictionary):
	var pid = str(d.get("id", "")); if pid == "" or pid == my_id: return
	var t = d.get("t", "")
	if t == "p": _update_peer(d)
	elif t == "s": _tracer(Vector3(d["o"][0], d["o"][1], d["o"][2]), Vector3(d["e"][0], d["e"][1], d["e"][2]))
	elif t == "h" and d.get("to", "") == my_id:
		hp = max(0, hp - int(d.get("d", 25)))
		if hp <= 0:
			hp = 100; ammo = 12; reloading = false
			var pl = get_tree().current_scene.find_child("VRPlayer", true, false)
			if pl: pl.global_position = Vector3(0, 0.2, 0)
	elif t == "v" and v_players.has(pid):
		var raw = Marshalls.base64_to_raw(d.get("b", ""))
		var pb: AudioStreamGeneratorPlayback = v_players[pid].get_stream_playback()
		if pb:
			for i in range(raw.size()):
				if pb.can_push_buffer(1): var v = (float(raw[i]) / 127.5) - 1.0; pb.push_frame(Vector2(v, v))

func _send_vc():
	if mic_cap == null or mic_cap.get_frames_available() < 512: return
	var buf = mic_cap.get_buffer(512); var pcm = PackedByteArray(); pcm.resize(512); var loud = false
	for i in range(512):
		var v = clamp((buf[i].x + buf[i].y) * 0.5, -1.0, 1.0)
		if abs(v) > 0.015: loud = true
		pcm[i] = int((v + 1.0) * 127.5)
	if loud: _bcast({"t": "v", "id": my_id, "b": Marshalls.raw_to_base64(pcm)})

func _shoot(rh: Node3D):
	var o = rh.global_position + (-rh.global_transform.basis.z * 0.28); var dir = -rh.global_transform.basis.z.normalized()
	var ep = o + dir * 35.0; var hid = ""; var bd = 35.0
	for pid in peers.keys():
		var pp = peers[pid]["body"].global_position + Vector3(0, 0.65, 0); var proj = (pp - o).dot(dir)
		if proj > 0.0 and proj < bd and (o + dir * proj).distance_to(pp) < 0.45:
			bd = proj; ep = o + dir * proj; hid = pid
	_tracer(o, ep); _bcast({"t": "s", "id": my_id, "o": [o.x, o.y, o.z], "e": [ep.x, ep.y, ep.z]})
	if hid != "": _bcast({"t": "h", "id": my_id, "to": hid, "d": 25})

func _tracer(a: Vector3, b: Vector3):
	var s = get_tree().current_scene; if s == null: return
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.02, 0.02, max(0.05, a.distance_to(b))); mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1, 0.9, 0.1); m.emission_enabled = true; m.emission = Color(1, 0.75, 0)
	mi.material_override = m; s.add_child(mi); mi.global_position = a.lerp(b, 0.5); mi.look_at(b, Vector3.UP)
	get_tree().create_timer(0.12).timeout.connect(mi.queue_free)

func _send_pose():
	var c = _cam(); if c == null: return
	var hp_v = c.global_position; var lp = _get_hand_xf("left").origin; var rp = _get_hand_xf("right").origin
	_bcast({"t": "p", "id": my_id, "c": my_color.to_html(), "h": [hp_v.x, hp_v.y, hp_v.z, c.global_rotation.y], "l": [lp.x, lp.y, lp.z], "r": [rp.x, rp.y, rp.z]})

func _update_peer(d: Dictionary):
	var pid: String = d["id"]; last_seen[pid] = Time.get_ticks_msec() / 1000.0
	if not peers.has(pid):
		var w = get_tree().current_scene.find_child("World", true, false); var col = Color.html(d.get("c", "00ffff"))
		var root := Node3D.new(); var body = w.monkey(Vector3.ZERO, col) if (w and w.has_method("monkey")) else Node3D.new()
		var lh = w.hand(col) if (w and w.has_method("hand")) else Node3D.new(); var rh = w.hand(col) if (w and w.has_method("hand")) else Node3D.new()
		rh.add_child(_gun_mesh())
		var tag := Label3D.new(); tag.text = pid; tag.position = Vector3(0, 1.45, 0); tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.pixel_size = 0.0025
		var vp := AudioStreamPlayer3D.new(); var g := AudioStreamGenerator.new(); g.mix_rate = 16000; g.buffer_length = 0.3; vp.stream = g; vp.max_distance = 25.0
		body.add_child(tag); body.add_child(vp); vp.play(); v_players[pid] = vp
		root.add_child(body); root.add_child(lh); root.add_child(rh); get_tree().current_scene.add_child(root)
		peers[pid] = {"root": root, "body": body, "lh": lh, "rh": rh}
	var p = peers[pid]; var h = d["h"]; var l = d["l"]; var r = d["r"]
	p["body"].global_position = Vector3(h[0], h[1] - 0.75, h[2]); p["body"].rotation.y = h[3] + PI
	p["lh"].global_position = Vector3(l[0], l[1], l[2]); p["rh"].global_position = Vector3(r[0], r[1], r[2])

func _remove_peer(pid: String):
	if peers.has(pid): peers[pid]["root"].queue_free(); peers.erase(pid)
	v_players.erase(pid); last_seen.erase(pid)

func _clear_peers():
	for pid in peers.keys(): peers[pid]["root"].queue_free()
	peers.clear(); v_players.clear(); last_seen.clear()

func _cam() -> Node3D:
	var s = get_tree().current_scene; return s.find_child("*Camera*", true, false) if s else null
