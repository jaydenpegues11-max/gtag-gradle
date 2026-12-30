extends Node

var sfx_pb: AudioStreamGeneratorPlayback
var ev_player: AudioStreamPlayer
var one_shot: AudioStreamPlayer
var ghost_streams := []
var jack_stream: AudioStream
var look_stream: AudioStream
var scream_stream: AudioStream
var l_touch := false; var r_touch := false; var slap_cd := 0.0

func _ready():
	var s1 := AudioStreamPlayer.new(); var g2 := AudioStreamGenerator.new(); g2.mix_rate = 22050; g2.buffer_length = 0.2
	s1.stream = g2; s1.volume_db = -2.0; add_child(s1); s1.play(); sfx_pb = s1.get_stream_playback()
	ev_player = AudioStreamPlayer.new(); ev_player.volume_db = 3.0; add_child(ev_player)
	one_shot = AudioStreamPlayer.new(); one_shot.volume_db = 4.0; add_child(one_shot)
	var d = DirAccess.open("res://assets/audio")
	if d:
		d.list_dir_begin()
		var fn = d.get_next()
		while fn != "":
			var low = fn.to_lower()
			if low.ends_with(".mp3") or low.ends_with(".ogg") or low.ends_with(".wav"):
				var st = load("res://assets/audio/" + fn)
				if st:
					if "jack" in low or "6733" in low: jack_stream = st
					elif "look" in low or "behind" in low: look_stream = st
					elif "scream" in low: scream_stream = st
					else:
						if "loop" in st: st.loop = true
						ghost_streams.append(st)
			fn = d.get_next()

func play_random_ghost(seed_idx := -1):
	if ghost_streams.size() > 0:
		var idx = (seed_idx if seed_idx >= 0 else randi()) % ghost_streams.size()
		ev_player.stream = ghost_streams[idx]; ev_player.play()

func stop_ghost():
	if ev_player.playing: ev_player.stop()

func play_jack_death():
	if jack_stream: one_shot.stream = jack_stream; one_shot.play()

func play_look_behind():
	if look_stream: one_shot.stream = look_stream; one_shot.play()

func play_ghost_scream():
	if scream_stream: one_shot.stream = scream_stream; one_shot.play()
	elif sfx_pb:
		for i in range(min(int(22050 * 0.6), sfx_pb.get_frames_available())):
			var t = float(i) / 22050.0; var v = sign(sin(TAU * (950.0 + sin(t * 110.0) * 450.0) * t)) * 0.9
			sfx_pb.push_frame(Vector2(v, v))

func _process(d):
	slap_cd = max(0.0, slap_cd - d)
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
			slap_cd = 0.09
			if sfx_pb:
				var hz = randf_range(95.0, 145.0)
				for i in range(min(int(22050 * 0.06), sfx_pb.get_frames_available())):
					var t = float(i) / 22050.0; var v = (sin(TAU * hz * t) * 0.65 + randf_range(-0.3, 0.3)) * exp(-t * 50.0)
					sfx_pb.push_frame(Vector2(v, v))
		if side == "left": l_touch = hit
		else: r_touch = hit
