extends Node

var ws := WebSocketPeer.new()
var my_id := ""
var room := "PUBLIC"
var my_color := Color.CYAN
var peers := {}
var last_seen := {}
var send_timer := 0.0
var rooms := ["PUBLIC", "MONKE1", "MONKE2", "CHROMA", "PRIVATE"]
var room_idx := 0
var btn_cd := 0.0
var hp := 100
var ammo := 12
var max_ammo := 12
var reloading := false
var reload_timer := 0.0
var fire_cd := 0.0
var hud_label: Label3D
var gun_node: Node3D

func _ready():
	randomize()
	my_id = "M" + str(randi() % 900000 + 100000)
	var cols = [Color(0,0.95,1), Color(1,0.2,0.75), Color(0.25,1,0.3), Color(1,0.85,0.1), Color(0.7,0.3,1)]
	my_color = cols[randi() % cols.size()]
	var url = "wss://" + "https://piesocket.com" + "/v3/1?api_key=VCXCEuvhGcBDP7XhiJJUDvR1e1D3eiVjgZ9VRiaV&notify_self=0"
	ws.connect_to_url(url)
	call_deferred("_setup_rig")

func _setup_rig():
	var cam = _get_cam()
	if cam and hud_label == null:
		hud_label = Label3D.new()
		hud_label.position = Vector3(0, -0.22, -0.75)
		hud_label.pixel_size = 0.00085
		hud_label.modulate = Color(0.3, 1.0, 0.85)
		cam.add_child(hud_label)
	var rh = _get_ctrl("right")
	if rh and gun_node == null:
		gun_node = _build_gun_mesh()
		rh.add_child(gun_node)

func _build_gun_mesh() -> Node3D:
	var g := Node3D.new()
	var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.12, 0.14, 0.18)
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0, 0.95, 1); gm.emission_enabled = true; gm.emission = Color(0, 0.95, 1)
	var barrel := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.045, 0.055, 0.24); barrel.mesh = bm; barrel.position = Vector3(0, 0.02, -0.1); barrel.material_override = dm; g.add_child(barrel)
	var grip := MeshInstance3D.new(); var grm := BoxMesh.new(); grm.size = Vector3(0.04, 0.11, 0.045); grip.mesh = grm; grip.position = Vector3(0, -0.04, 0); grip.rotation_degrees = Vector3(18, 0, 0); grip.material_override = dm; g.add_child(grip)
	var tip := MeshInstance3D.new(); var tm := BoxMesh.new(); tm.size = Vector3(0.05, 0.06, 0.03); tip.mesh = tm; tip.position = Vector3(0, 0.02, -0.22); tip.material_override = gm; g.add_child(tip)
	return g

func _process(delta):
	ws.poll()
	btn_cd = max(0.0, btn_cd - delta)
	fire_cd = max(0.0, fire_cd - delta)
	if hud_label == null or gun_node == null: _setup_rig()
	if reloading:
		reload_timer -= delta
		if reload_timer <= 0.0:
			reloading = false; ammo = max_ammo
	var st = ws.get_ready_state()
	if hud_label:
		var net_s = "ONLINE" if st == WebSocketPeer.STATE_OPEN else "CONNECTING..."
		var ammo_s = "RELOADING..." if reloading else (str(ammo) + "/" + str(max_ammo))
		hud_label.text = "HP: " + str(hp) + "/100  |  AMMO: " + ammo_s + "\nROOM: " + room + " (" + net_s + " | " + str(peers.size() + 1) + "P)  [X] ROOM  [A] RELOAD"
	var lh = _get_ctrl("left")
	if lh and lh.is_button_pressed("ax_button") and btn_cd <= 0.0:
		btn_cd = 0.6; room_idx = (room_idx + 1) % rooms.size(); room = rooms[room_idx]; _clear_peers()
	var rh = _get_ctrl("right")
	if rh:
		if rh.is_button_pressed("ax_button") and not reloading and ammo < max_ammo:
			reloading = true; reload_timer = 1.2
		if rh.get_float("trigger") > 0.65 and fire_cd <= 0.0 and not reloading:
			if ammo > 0:
				fire_cd = 0.22; ammo -= 1; _fire_bullet(rh)
				if ammo == 0: reloading = true; reload_timer = 1.2
			else:
				reloading = true; reload_timer = 1.2

	if st == WebSocketPeer.STATE_OPEN:
		while ws.get_available_packet_count() > 0:
			var d = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if typeof(d) == TYPE_DICTIONARY and d.get("id", "") != my_id and d.get("room", "") == room:
				var t = d.get("t", "pose")
				if t == "pose": _update_peer(d)
				elif t == "shot": _spawn_tracer(Vector3(d["o"][0], d["o"][1], d["o"][2]), Vector3(d["e"][0], d["e"][1], d["e"][2]))
				elif t == "hit" and d.get("target", "") == my_id: _take_damage(int(d.get("dmg", 25)))
		send_timer += delta
		if send_timer >= 0.05:
			send_timer = 0.0; _broadcast_pose()
	var now = Time.get_ticks_msec() / 1000.0
	for pid in last_seen.keys():
		if now - last_seen[pid] > 4.0: _remove_peer(pid)

func _fire_bullet(rh: Node3D):
	var orig = rh.global_position + (-rh.global_transform.basis.z * 0.25)
	var dir = -rh.global_transform.basis.z.normalized()
	var end_pos = orig + dir * 35.0
	var hit_id = ""
	var best_d = 35.0
	for pid in peers.keys():
		var p_pos = peers[pid]["body"].global_position + Vector3(0, 0.65, 0)
		var to_p = p_pos - orig
		var proj = to_p.dot(dir)
		if proj > 0.0 and proj < best_d:
			var perp = (orig + dir * proj).distance_to(p_pos)
			if perp < 0.45:
				best_d = proj; end_pos = orig + dir * proj; hit_id = pid
	_spawn_tracer(orig, end_pos)
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify({"t": "shot", "id": my_id, "room": room, "o": [orig.x, orig.y, orig.z], "e": [end_pos.x, end_pos.y, end_pos.z]}))
		if hit_id != "":
			ws.send_text(JSON.stringify({"t": "hit", "id": my_id, "room": room, "target": hit_id, "dmg": 25}))

func _take_damage(dmg: int):
	hp = max(0, hp - dmg)
	if hp <= 0:
		hp = 100; ammo = max_ammo; reloading = false
		var player = get_tree().current_scene.find_child("VRPlayer", true, false)
		if player: player.global_position = Vector3(0, 0.2, 0)

func _spawn_tracer(a: Vector3, b: Vector3):
	var s = get_tree().current_scene; if s == null: return
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); var dist = a.distance_to(b)
	bm.size = Vector3(0.02, 0.02, max(0.05, dist)); mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1, 0.9, 0.1); m.emission_enabled = true; m.emission = Color(1, 0.75, 0.0)
	mi.material_override = m; s.add_child(mi)
	mi.global_position = a.lerp(b, 0.5); mi.look_at(b, Vector3.UP)
	get_tree().create_timer(0.12).timeout.connect(mi.queue_free)

func _broadcast_pose():
	var cam = _get_cam(); if cam == null: return
	var hp_v = cam.global_position; var hy = cam.global_rotation.y
	var lh = _get_ctrl("left"); var rh = _get_ctrl("right")
	var lp = lh.global_position if lh else hp_v + Vector3(-0.25, -0.35, -0.2)
	var rp = rh.global_position if rh else hp_v + Vector3(0.25, -0.35, -0.2)
	ws.send_text(JSON.stringify({"t": "pose", "id": my_id, "room": room, "c": my_color.to_html(), "h": [hp_v.x, hp_v.y, hp_v.z, hy], "l": [lp.x, lp.y, lp.z], "r": [rp.x, rp.y, rp.z]}))

func _update_peer(d: Dictionary):
	var pid: String = d["id"]; last_seen[pid] = Time.get_ticks_msec() / 1000.0
	if not peers.has(pid):
		var w = get_tree().current_scene.find_child("World", true, false); var col = Color.html(d.get("c", "00ffff"))
		var root := Node3D.new(); var body = w.monkey(Vector3.ZERO, col) if (w and w.has_method("monkey")) else Node3D.new()
		var lh = w.hand(col) if (w and w.has_method("hand")) else Node3D.new(); var rh = w.hand(col) if (w and w.has_method("hand")) else Node3D.new()
		var gun = _build_gun_mesh(); rh.add_child(gun)
		var tag := Label3D.new(); tag.text = pid; tag.position = Vector3(0, 1.45, 0); tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.pixel_size = 0.0025
		body.add_child(tag); root.add_child(body); root.add_child(lh); root.add_child(rh); get_tree().current_scene.add_child(root)
		peers[pid] = {"root": root, "body": body, "lh": lh, "rh": rh}
	var p = peers[pid]; var h = d["h"]; var l = d["l"]; var r = d["r"]
	p["body"].global_position = Vector3(h[0], h[1] - 0.75, h[2]); p["body"].rotation.y = h[3] + PI
	p["lh"].global_position = Vector3(l[0], l[1], l[2]); p["rh"].global_position = Vector3(r[0], r[1], r[2])

func _remove_peer(pid: String):
	if peers.has(pid): peers[pid]["root"].queue_free(); peers.erase(pid)
	last_seen.erase(pid)

func _clear_peers():
	for pid in peers.keys(): peers[pid]["root"].queue_free()
	peers.clear(); last_seen.clear()

func _get_cam() -> Node3D:
	var s = get_tree().current_scene; return s.find_child("*Camera*", true, false) if s else null

func _get_ctrl(side: String) -> Node3D:
	var s = get_tree().current_scene; if s == null: return null
	for n in s.find_children("*", "XRController3D", true, false):
		if side in n.name.to_lower(): return n
	return null
