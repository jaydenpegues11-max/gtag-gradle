extends Node3D

var mode = "ROOM"; var room_code = "PUBLIC"; var typed_ip = "127.0.0.1"; var lbl: Label3D; var cd = 0.0

func _ready():
	if FileAccess.file_exists("user://server_ip.txt"): typed_ip = FileAccess.open("user://server_ip.txt", FileAccess.READ).get_as_text().strip_edges()
	call_deferred("_build")

func _process(d):
	cd = max(0.0, cd - d); if lbl == null: return
	var st = "OFFLINE (TOUCH KEYS)"; var nm = get_node_or_null("/root/NetworkManager")
	if nm and nm.multiplayer.has_multiplayer_peer():
		var c = nm.multiplayer.multiplayer_peer.get_connection_status()
		if nm.multiplayer.is_server() and c == MultiplayerPeer.CONNECTION_CONNECTED: st = "HOSTING [" + room_code + "]"
		elif c == MultiplayerPeer.CONNECTION_CONNECTED: st = "ONLINE [" + room_code + "] | VC LIVE"
	lbl.text = "=== CHROMA MONKEYS OS ===\n" + st + "\nEDITING: " + mode + "   ROOM: " + room_code + "   IP: " + typed_ip + "\n[MODE] SWITCH   [PUBLIC]   [HOST]   [JOIN]"

func _build():
	var s = get_tree().current_scene; if s == null or s.find_child("VRComp", true, false) != null: return
	var c = Node3D.new(); c.name = "VRComp"; c.position = Vector3(0, 0.85, -1.6); s.add_child(c)
	var dk = StandardMaterial3D.new(); dk.albedo_color = Color(0.09, 0.09, 0.13)
	var m = MeshInstance3D.new(); var mb = BoxMesh.new(); mb.size = Vector3(1.35, 0.75, 0.08); m.mesh = mb; m.position = Vector3(0, 0.45, -0.2); m.material_override = dk; c.add_child(m)
	lbl = Label3D.new(); lbl.position = Vector3(0, 0, 0.05); lbl.pixel_size = 0.0021; lbl.modulate = Color(0.25, 1, 0.85); m.add_child(lbl)
	var kb = Node3D.new(); kb.position = Vector3(0, 0.02, 0.1); kb.rotation_degrees = Vector3(22, 0, 0); c.add_child(kb)
	var rows = [["1","2","3","4","5","6","7","8","9","0"],["Q","W","E","R","T","Y","U","I","O","P"],["A","S","D","F","G","H","J","K","L","."],["Z","X","C","V","B","N","M","DEL"],["MODE","PUBLIC","HOST","JOIN"]]
	for r in range(5):
		for col in range(rows[r].size()):
			var k = rows[r][col]; var sp = 0.26 if r == 4 else 0.13
			_key(kb, k, Vector3((col - (rows[r].size() - 1) / 2.0) * sp, 0, (r - 2) * 0.105), r == 4)

func _key(p: Node3D, t: String, pos: Vector3, w: bool):
	var a = Area3D.new(); a.position = pos; var mi = MeshInstance3D.new(); var bx = BoxMesh.new(); bx.size = Vector3(0.22 if w else 0.105, 0.035, 0.085); mi.mesh = bx; a.add_child(mi)
	var cs = CollisionShape3D.new(); var sh = BoxShape3D.new(); sh.size = Vector3(bx.size.x + 0.02, 0.1, bx.size.z + 0.02); cs.shape = sh; a.add_child(cs)
	var l = Label3D.new(); l.text = t; l.position = Vector3(0, 0.022, 0); l.rotation_degrees = Vector3(-90, 0, 0); l.pixel_size = 0.0022; a.add_child(l)
	a.body_entered.connect(func(_b): _press(t)); a.area_entered.connect(func(_x): _press(t)); p.add_child(a)

func _press(k: String):
	if cd > 0: return
	cd = 0.24; var nm = get_node_or_null("/root/NetworkManager")
	if k == "MODE": mode = "IP" if mode == "ROOM" else "ROOM"
	elif k == "PUBLIC": room_code = "PUBLIC"; if nm: nm.join_server(typed_ip, "PUBLIC")
	elif k == "DEL":
		if mode == "ROOM": room_code = room_code.substr(0, max(0, room_code.length() - 1))
		else: typed_ip = typed_ip.substr(0, max(0, typed_ip.length() - 1))
	elif k == "HOST" and nm: nm.host_server(room_code)
	elif k == "JOIN" and nm: FileAccess.open("user://server_ip.txt", FileAccess.WRITE).store_string(typed_ip); nm.join_server(typed_ip, room_code)
	elif k.length() == 1:
		if mode == "ROOM" and room_code.length() < 10: room_code += k
		elif mode == "IP" and typed_ip.length() < 22: typed_ip += k
