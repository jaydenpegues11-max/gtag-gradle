extends Node

var sfx_pb: AudioStreamGeneratorPlayback
var bgm_pb: AudioStreamGeneratorPlayback
var phase := 0.0; var note_t := 0.0; var note_idx := 0
var notes := [261.63, 329.63, 392.00, 493.88, 392.00, 329.63, 293.66, 349.23, 440.00, 349.23]
var l_touch := false; var r_touch := false; var slap_cd := 0.0

func _ready():
	var b1 := AudioStreamPlayer.new(); var g1 := AudioStreamGenerator.new(); g1.mix_rate = 22050; g1.buffer_length = 0.25
	b1.stream = g1; b1.volume_db = -15.0; add_child(b1); b1.play(); bgm_pb = b1.get_stream_playback()
	var s1 := AudioStreamPlayer.new(); var g2 := AudioStreamGenerator.new(); g2.mix_rate = 22050; g2.buffer_length = 0.15
	s1.stream = g2; s1.volume_db = -4.0; add_child(s1); s1.play(); sfx_pb = s1.get_stream_playback()

func _process(d):
	slap_cd = max(0.0, slap_cd - d)
	if bgm_pb:
		note_t += d
		if note_t >= 0.42: note_t = 0.0; note_idx = (note_idx + 1) % notes.size()
		for i in range(bgm_pb.get_frames_available()):
			phase += notes[note_idx] / 22050.0
			var v = sin(phase * TAU) * 0.22 * max(0.0, 1.0 - note_t / 0.42)
			bgm_pb.push_frame(Vector2(v, v))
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
			slap_cd = 0.09; _slap(randf_range(120.0, 175.0))
			var xr = XRServer.find_interface("OpenXR")
			if xr: xr.trigger_haptic_pulse("haptic", side + "_hand", 120.0, 0.45, 0.05, 0.0)
		if side == "left": l_touch = hit
		else: r_touch = hit

func _slap(hz: float):
	if sfx_pb == null: return
	for i in range(min(int(22050 * 0.06), sfx_pb.get_frames_available())):
		var t = float(i) / 22050.0; var v = (sin(TAU * hz * t) * 0.65 + randf_range(-0.3, 0.3)) * exp(-t * 55.0)
		sfx_pb.push_frame(Vector2(v, v))
