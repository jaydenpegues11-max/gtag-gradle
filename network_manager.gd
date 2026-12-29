extends Node

const PORT = 7777
var server_ip = "127.0.0.1"; var room_code = "PUBLIC"; var my_name = "MONKE"
var avatars = {}; var voice_players = {}; var mic_cap: AudioEffectCapture
const COLS = [Color(0, 0.95, 1), Color(1, 0.15, 0.75), Color(0.25, 1, 0.25), Color(1, 0.85, 0.1), Color(0.65, 0.25, 1)]

func _ready():
	randomize(); my_name = "CHROMA" + str(randi() % 900 + 100)
	if FileAccess.file_exists("user://server_ip.txt"):
		server_ip = FileAccess.open("user://server_ip.txt", FileAccess.READ).get_as_text().strip_edges()
	multiplayer.peer_connected.connect(_on_join); multiplayer.peer_disconnected.connect(_on_leave)
	multiplayer.connected_to_server.connect(func(): rpc("_reg", my_name, room_code))
	var b = AudioServer.bus_count; AudioServer.add_bus(b); AudioServer.set_bus_mute(b, true)
	mic_cap = AudioEffectCapture.new(); mic_cap.buffer_length = 0.2; AudioServer.add_bus_effect(b, mic_cap)
	var mp = AudioStreamPlayer.new(); mp.stream = AudioStreamMicrophone.new(); mp.bus = AudioServer.get_bus_name(b); add_child(mp); mp.play()

func _process(_d):
	if not multiplayer.has_multiplayer_peer() or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return
	var s = get_tree().current_scene; if s == null: return
	var cam = s.find_child("*Camera*", true, false); var lh = _ctrl("left"); var rh = _ctrl("right")
	var ht = cam.global_transform if cam else Transform3D.IDENTITY
	rpc("_pose", ht, lh.global_transform if lh else ht.translated(Vector3(-0.25, -0.3, -0.2)), rh.global_transform if rh else ht.translated(Vector3(0.25, -0.3, -0.2)))
	if mic_cap and mic_cap.get_frames_available() >= 512:
		var buf = mic_cap.get_buffer(512); var pcm = PackedByteArray(); pcm.resize(512); var loud = false
		for i in range(512):
			var v = clamp((buf[i].x + buf[i].y) * 0.5, -1.0, 1.0)
			if abs(v) > 0.015: loud = true
			pcm[i] = int((v + 1.0) * 127.5)
		if loud: rpc("_vc", pcm)

@rpc("any_peer", "unreliable")
func _vc(pcm: PackedByteArray):
	var id = multiplayer.get_remote_sender_id()
	if not voice_players.has(id): return
	var pb: AudioStreamGeneratorPlayback = voice_players[id].get_stream_playback()
	if pb:
		for i in range(pcm.size()):
			if pb.can_push_buffer(1): var v = (float(pcm[i]) / 127.5) - 1.0; pb.push_frame(Vector2(v, v))

func host_server(code = room_code):
	room_code = code; var p = ENetMultiplayerPeer.new()
	if p.create_server(PORT, 16) == OK:
		multiplayer.multiplayer_peer = p
		var u = UPNP.new(); if u.discover() == UPNP.UPNP_RESULT_SUCCESS: u.add_port_mapping(PORT, PORT, "ChromaMonkeys", "UDP")

func join_server(ip = server_ip, code = room_code):
	server_ip = ip; room_code = code; var p = ENetMultiplayerPeer.new()
	if p.create_client(ip, PORT) == OK: multiplayer.multiplayer_peer = p

func _on_join(id): _spawn(id); rpc_id(id, "_reg", my_name, room_code)
func _on_leave(id):
	if avatars.has(id): avatars[id].queue_free(); avatars.erase(id)
	voice_players.erase(id)

@rpc("any_peer", "reliable")
func _reg(n: String, r: String):
	var id = multiplayer.get_remote_sender_id(); if not avatars.has(id): _spawn(id)
	if avatars.has(id):
		avatars[id].visible = (r == room_code)
		avatars[id].find_child("Tag", true, false).text = n + " [" + r + "]"

func _spawn(id):
	if avatars.has(id) or get_tree().current_scene == null: return
	var r = Node3D.new(); var mat = StandardMaterial3D.new(); mat.albedo_color = COLS[id % 5]; mat.emission_enabled = true; mat.emission = COLS[id % 5] * 0.35
	var hd = MeshInstance3D.new(); hd.name = "H"; var hm = SphereMesh.new(); hm.radius = 0.16; hm.height = 0.32; hd.mesh = hm; hd.material_override = mat; r.add_child(hd)
	var sn = MeshInstance3D.new(); var sm = SphereMesh.new(); sm.radius = 0.085; sm.height = 0.13; sn.mesh = sm; sn.position = Vector3(0, -0.04, -0.13); hd.add_child(sn)
	var tr = MeshInstance3D.new(); tr.name = "T"; var tm = CapsuleMesh.new(); tm.radius = 0.17; tm.height = 0.44; tr.mesh = tm; tr.material_override = mat; r.add_child(tr)
	for hn in ["L", "R"]:
		var h = MeshInstance3D.new(); h.name = hn; var m = SphereMesh.new(); m.radius = 0.075; m.height = 0.15; h.mesh = m; h.material_override = mat; r.add_child(h)
	var tg = Label3D.new(); tg.name = "Tag"; tg.position = Vector3(0, 0.28, 0); tg.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tg.pixel_size = 0.0025; hd.add_child(tg)
	var vp = AudioStreamPlayer3D.new(); var g = AudioStreamGenerator.new(); g.mix_rate = 16000; g.buffer_length = 0.3; vp.stream = g; vp.max_distance = 25.0; hd.add_child(vp); vp.play(); voice_players[id] = vp
	get_tree().current_scene.add_child(r); avatars[id] = r

@rpc("any_peer", "unreliable_ordered")
func _pose(ht: Transform3D, lt: Transform3D, rt: Transform3D):
	var id = multiplayer.get_remote_sender_id(); if not avatars.has(id): _spawn(id)
	var a = avatars[id]; a.get_node("H").global_transform = ht; a.get_node("T").global_position = ht.origin + Vector3(0, -0.34, 0.05)
	a.get_node("L").global_transform = lt; a.get_node("R").global_transform = rt

func _ctrl(side: String):
	var s = get_tree().current_scene; if s == null: return null
	for n in s.find_children("*", "XRController3D", true, false):
		if side in n.name.to_lower(): return n
	return null
