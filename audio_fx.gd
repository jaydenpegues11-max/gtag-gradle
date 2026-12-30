extends Node

var sfx_pb: AudioStreamGeneratorPlayback
var bgm_pb: AudioStreamGeneratorPlayback
var phase := 0.0; var sub_phase := 0.0; var t_acc := 0.0
var chase_theme := 0 # 0=Ambient Dread, 1=Clone Screech, 2=LongNeck SubDrone, 3=Spider Glitch, 4=Architect Siren
var l_touch := false; var r_touch := false; var slap_cd := 0.0

func _ready():
	var b1 := AudioStreamPlayer.new(); var g1 := AudioStreamGenerator.new(); g1.mix_rate = 22050; g1.buffer_length = 0.25
	b1.stream = g1; b1.volume_db = -10.0; add_child(b1); b1.play(); bgm_pb = b1.get_stream_playback()
	var s1 := AudioStreamPlayer.new(); var g2 := AudioStreamGenerator.new(); g2.mix_rate = 22050; g2.buffer_length = 0.15
	s1.stream = g2; s1.volume_db = -3.0; add_child(s1); s1.play(); sfx_pb = s1.get_stream_playback()

func _process(d):
	slap_cd = max(0.0, slap_cd - d); t_acc += d
	if bgm_pb:
		for i in range(bgm_pb.get_frames_available()):
			var freq := 55.0; var mod := 0.0
			if chase_theme == 0:
				freq = 48.0 + sin(t_acc * 0.7) * 6.0
				mod = sin(phase * TAU) * 0.18 + randf_range(-0.03, 0.03)
			elif chase_theme == 1: # Clone Heartbeat + Screech
				freq = 110.0 + fmod(t_acc * 480.0, 320.0)
				mod = sign(sin(phase * TAU)) * 0.24 * (1.0 if fmod(t_acc, 0.35) < 0.18 else 0.2)
			elif chase_theme == 2: # Long-Neck Deep Sub-Bass + Radio Static
				freq = 36.0 + sin(t_acc * 9.0) * 14.0
				mod = sin(phase * TAU) * 0.32 + randf_range(-0.18, 0.18)
			elif chase_theme == 3: # Spider Frantic Glitch Arpeggio
				var arp = [220.0, 311.13, 415.30, 587.33, 233.08]
				freq = arp[int(t_acc * 14.0) % 5]
				mod = sign(sin(phase * TAU)) * 0.25
			elif chase_theme == 4: # Architect Apocalyptic Siren
				freq = 140.0 + sin(t_acc * 3.5) * 95.0
				mod = (sin(phase * TAU) + sin(sub_phase * TAU)) * 0.22 + randf_range(-0.12, 0.12)
			phase += freq / 22050.0; sub_phase += (freq * 0.505) / 22050.0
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
