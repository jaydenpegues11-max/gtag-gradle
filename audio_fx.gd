extends Node

var sfx_pb: AudioStreamGeneratorPlayback
var bgm_pb: AudioStreamGeneratorPlayback
var phase := 0.0; var sub_p := 0.0; var t_acc := 0.0; var note_i := 0
var chase_theme := 0 # 0=Dread, 1=Clone, 2=LongNeck, 3=Spider, 4=Architect, 5=RunRabbitRun, 6=GhostBan
var rabbit_notes := [329.63, 329.63, 293.66, 261.63, 293.66, 329.63, 392.00, 329.63, 293.66, 261.63, 246.94, 261.63]
var l_touch := false; var r_touch := false; var slap_cd := 0.0

func _ready():
	var b1 := AudioStreamPlayer.new(); var g1 := AudioStreamGenerator.new(); g1.mix_rate = 22050; g1.buffer_length = 0.25
	b1.stream = g1; b1.volume_db = -8.0; add_child(b1); b1.play(); bgm_pb = b1.get_stream_playback()
	var s1 := AudioStreamPlayer.new(); var g2 := AudioStreamGenerator.new(); g2.mix_rate = 22050; g2.buffer_length = 0.2
	s1.stream = g2; s1.volume_db = -2.0; add_child(s1); s1.play(); sfx_pb = s1.get_stream_playback()

func trigger_jumpscare():
	if sfx_pb == null: return
	for i in range(min(int(22050 * 0.45), sfx_pb.get_frames_available())):
		var t = float(i) / 22050.0
		var v = (sign(sin(TAU * (850.0 + sin(t * 90.0) * 420.0) * t)) * 0.7 + randf_range(-0.5, 0.5))
		sfx_pb.push_frame(Vector2(v, v))

func _process(d):
	slap_cd = max(0.0, slap_cd - d); t_acc += d
	if bgm_pb:
		note_i = int(t_acc * 4.2) % rabbit_notes.size()
		for i in range(bgm_pb.get_frames_available()):
			var freq := 50.0; var mod := 0.0
			if chase_theme == 0:
				freq = 46.0 + sin(t_acc * 0.6) * 5.0; mod = sin(phase * TAU) * 0.14
			elif chase_theme == 1:
				freq = 120.0 + fmod(t_acc * 500.0, 340.0); mod = sign(sin(phase * TAU)) * 0.25
			elif chase_theme == 2:
				freq = 36.0 + sin(t_acc * 9.0) * 14.0; mod = sin(phase * TAU) * 0.34 + randf_range(-0.18, 0.18)
			elif chase_theme == 3:
				var arp = [220.0, 311.13, 415.30, 587.33]; freq = arp[int(t_acc * 15.0) % 4]; mod = sign(sin(phase * TAU)) * 0.25
			elif chase_theme == 4:
				freq = 145.0 + sin(t_acc * 3.5) * 95.0; mod = (sin(phase * TAU) + sin(sub_p * TAU)) * 0.24
			elif chase_theme == 5: # Creepy music-box "Run Rabbit Run"
				freq = rabbit_notes[note_i] * (1.0 + sin(t_acc * 7.0) * 0.025)
				var env = max(0.1, 1.0 - fmod(t_acc * 4.2, 1.0))
				mod = (sin(phase * TAU) + sin(phase * TAU * 2.0) * 0.35) * 0.32 * env
			elif chase_theme == 6: # Gorilla Tag Ghost Ban distorted siren
				freq = 660.0 if fmod(t_acc, 0.4) < 0.2 else 440.0
				mod = sign(sin(phase * TAU)) * 0.32 + randf_range(-0.15, 0.15)
			phase += freq / 22050.0; sub_p += (freq * 0.505) / 22050.0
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
