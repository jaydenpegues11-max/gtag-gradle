extends Node

var sfx_pb: AudioStreamGeneratorPlayback
var bgm_pb: AudioStreamGeneratorPlayback
var ev_player: AudioStreamPlayer
var ghost_streams := []
var phase := 0.0; var t_acc := 0.0
var chase_theme := 0
var active_ghost_id := -1
var l_touch := false; var r_touch := false; var slap_cd := 0.0

func _ready():
	var b1 := AudioStreamPlayer.new(); var g1 := AudioStreamGenerator.new(); g1.mix_rate = 22050; g1.buffer_length = 0.25
	b1.stream = g1; b1.volume_db = -12.0; add_child(b1); b1.play(); bgm_pb = b1.get_stream_playback()
	var s1 := AudioStreamPlayer.new(); var g2 := AudioStreamGenerator.new(); g2.mix_rate = 22050; g2.buffer_length = 0.2
	s1.stream = g2; s1.volume_db = -1.0; add_child(s1); s1.play(); sfx_pb = s1.get_stream_playback()
	ev_player = AudioStreamPlayer.new(); ev_player.volume_db = 3.0; add_child(ev_player)
	var host = "https://" + "https://myinstants.com" + "/media/sounds/"
	var files = ["run-rabbit-run.mp3", "gorilla-tag-ghost-ban.mp3", "daisy09.mp3", "pbbv.mp3"]
	for i in range(files.size()):
		_fetch_mp3("ghost_" + str(i), host + files[i])

func _fetch_mp3(tag: String, url: String):
	var path = "user://" + tag + ".mp3"
	if FileAccess.file_exists(path):
		var st = AudioStreamMP3.load_from_buffer(FileAccess.get_file_as_bytes(path))
		if st: st.loop = true; ghost_streams.append(st); return
	var req := HTTPRequest.new(); add_child(req)
	req.request_completed.connect(func(_r, code, _h, body: PackedByteArray):
		if code == 200 and body.size() > 1000:
			FileAccess.open(path, FileAccess.WRITE).store_buffer(body)
			var st = AudioStreamMP3.load_from_buffer(body)
			if st: st.loop = true; ghost_streams.append(st)
		req.queue_free()
	)
	req.request(url)

func play_random_ghost(seed_idx := -1):
	if ghost_streams.size() > 0:
		var idx = (seed_idx if seed_idx >= 0 else randi()) % ghost_streams.size()
		ev_player.stream = ghost_streams[idx]; ev_player.play()
	active_ghost_id = seed_idx if seed_idx >= 0 else (randi() % 6)

func stop_ghost():
	active_ghost_id = -1
	if ev_player.playing: ev_player.stop()

func trigger_jumpscare():
	if sfx_pb == null: return
	for i in range(min(int(22050 * 0.55), sfx_pb.get_frames_available())):
		var t = float(i) / 22050.0
		var v = sign(sin(TAU * (920.0 + sin(t * 110.0) * 480.0) * t)) * 0.85 + randf_range(-0.6, 0.6)
		sfx_pb.push_frame(Vector2(v, v))

func _process(d):
	slap_cd = max(0.0, slap_cd - d); t_acc += d
	var rabbit = [329.63, 329.63, 293.66, 261.63, 293.66, 329.63, 392.00, 329.63, 293.66, 261.63, 246.94, 261.63]
	var daisy = [523.25, 493.88, 440.00, 392.00, 440.00, 493.88, 523.25, 329.63]
	if bgm_pb:
		for i in range(bgm_pb.get_frames_available()):
			var freq := 44.0; var mod := 0.0
			if active_ghost_id >= 0 and ev_player.playing:
				mod = 0.0
			elif active_ghost_id >= 0:
				var gid = active_ghost_id % 6
				if gid == 0: freq = rabbit[int(t_acc * 4.2) % rabbit.size()]; mod = sin(phase * TAU) * 0.32
				elif gid == 1: freq = 660.0 if fmod(t_acc, 0.35) < 0.17 else 440.0; mod = sign(sin(phase * TAU)) * 0.32
				elif gid == 2: freq = daisy[int(t_acc * 3.2) % daisy.size()] * (1.0 + sin(t_acc * 9.0) * 0.04); mod = sin(phase * TAU) * 0.30
				elif gid == 3: freq = 1000.0 if fmod(t_acc, 0.25) < 0.12 else 0.0; mod = sin(phase * TAU) * 0.30 + randf_range(-0.15, 0.15)
				elif gid == 4: freq = 34.0 + sin(t_acc * 11.0) * 16.0; mod = sin(phase * TAU) * 0.36 + randf_range(-0.22, 0.22)
				else: freq = 140.0 + sin(t_acc * 4.5) * 110.0; mod = sign(sin(phase * TAU)) * 0.28
			elif chase_theme > 0:
				freq = 95.0 + fmod(t_acc * 420.0, 280.0); mod = sign(sin(phase * TAU)) * 0.24
			else:
				freq = 44.0 + sin(t_acc * 0.5) * 5.0; mod = sin(phase * TAU) * 0.13
			phase += freq / 22050.0
			bgm_pb.push_frame(Vector2(mod, mod))
	var s = get_tree().current_scene; if s == null: return
	var sp = s.get_world_3d().direct_space_state; var orig = s.find_child("*Origin*", true, false)
	for side in ["left", "right"]:
		var tr = XRServer.get_tracker(side + "_hand"); if tr == null: continue
		var pose = tr.get_pose("default"); if pose == null: continue
		var pos = (orig.global_transform * pose.transform).origin if orig else pose.transform.origin
		var q := PhysicsShapeQueryParameters3D.new(); var sh := SphereShape3D.new(); sh.radius = 0.095
		q.shape = sh; q.transform = Transform3D(Basis.IDENTITY, pos); q.collision_mask = 1
		var hit = sp.intersect_shape(q, 1).size() > 0
		var was = l_touch if side == "left" else r_touch
		if hit and not was and slap_cd <= 0.0:
			slap_cd = 0.09; _slap(randf_range(95.0, 145.0))
			var xr = XRServer.find_interface("OpenXR")
			if xr: xr.trigger_haptic_pulse("haptic", side + "_hand", 130.0, 0.55, 0.05, 0.0)
		if side == "left": l_touch = hit
		else: r_touch = hit

func _slap(hz: float):
	if sfx_pb == null: return
	for i in range(min(int(22050 * 0.06), sfx_pb.get_frames_available())):
		var t = float(i) / 22050.0; var v = (sin(TAU * hz * t) * 0.65 + randf_range(-0.35, 0.35)) * exp(-t * 50.0)
		sfx_pb.push_frame(Vector2(v, v))
