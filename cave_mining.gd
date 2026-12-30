extends Node3D

var monsters := []

func _ready():
	call_deferred("_spawn_all_monsters")

func _spawn_all_monsters():
	var s = get_tree().current_scene
	if s == null or s.find_child("HorrorMonsters", true, false) != null: return
	var root := Node3D.new(); root.name = "HorrorMonsters"; s.add_child(root)
	var w = s.find_child("World", true, false)
	# [pos, name_ru, hp, speed, aggro_range, scale, variant, theme_id, fur_color]
	var specs = [
		# Zone 1: 2 Default Clones + 1 Unique Long-Neck
		[Vector3(-14, 0, -16), "СЛЕПОЙ_КЛОН_01", 200, 3.1, 15.0, 1.0, 1, 1, Color(0.12, 0.02, 0.03)],
		[Vector3(15, 0, -20), "СЛЕПОЙ_КЛОН_02", 200, 3.1, 15.0, 1.0, 1, 1, Color(0.12, 0.02, 0.03)],
		[Vector3(-18, 0, -25), "ДЛИННОШЕИЙ", 450, 3.7, 20.0, 1.35, 2, 2, Color(0.05, 0.0, 0.02)],
		# Zone 2: 2 Default Clones + 1 Unique Code-Spider
		[Vector3(-28, 0, -48), "СЛЕПОЙ_КЛОН_03", 200, 3.3, 16.0, 1.0, 1, 1, Color(0.15, 0.01, 0.02)],
		[Vector3(28, 0, -60), "СЛЕПОЙ_КЛОН_04", 200, 3.3, 16.0, 1.0, 1, 1, Color(0.15, 0.01, 0.02)],
		[Vector3(0, 0, -64), "ПАУК_КОДА", 600, 4.4, 22.0, 1.15, 3, 3, Color(0.22, 0.0, 0.06)],
		# Zone 3: 2 Default Clones + 1 Unique Rot Architect Boss
		[Vector3(-22, 0, -98), "СЛЕПОЙ_КЛОН_05", 200, 3.5, 18.0, 1.0, 1, 1, Color(0.18, 0.0, 0.0)],
		[Vector3(22, 0, -104), "СЛЕПОЙ_КЛОН_06", 200, 3.5, 18.0, 1.0, 1, 1, Color(0.18, 0.0, 0.0)],
		[Vector3(0, 0, -118), "АРХИТЕКТОР_ГНИЛИ", 1000, 3.9, 28.0, 2.2, 2, 4, Color(0.35, 0.0, 0.04)]
	]
	for sp in specs:
		var m = w.monkey(sp[0], sp[8], sp[6]) if (w and w.has_method("monkey")) else Node3D.new()
		m.scale = Vector3.ONE * sp[5]
		var lbl := Label3D.new(); lbl.position = Vector3(0, 1.65, 0); lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.pixel_size = 0.0024; lbl.modulate = Color(1.0, 0.08, 0.08); m.add_child(lbl)
		monsters.append({"node": m, "home": sp[0], "title": sp[1], "hp": sp[2], "max_hp": sp[2], "spd": sp[3], "rng": sp[4], "sc": sp[5], "thm": sp[7], "lbl": lbl, "resp": 0.0})

func _process(d):
	var s = get_tree().current_scene; if s == null: return
	var pl = s.find_child("VRPlayer", true, false); if pl == null: return
	var afx = get_node_or_null("/root/AudioFX")
	var active_theme := 0; var closest_chase := 999.0
	for m in monsters:
		if not m["node"].visible:
			m["resp"] -= d
			if m["resp"] <= 0.0: m["hp"] = m["max_hp"]; m["node"].visible = true; m["node"].global_position = m["home"]
			continue
		m["lbl"].text = m["title"] + "\n[" + str(m["hp"]) + "/" + str(m["max_hp"]) + " HP]\nКАСАНИЕ = СБОЙ"
		var dist = m["node"].global_position.distance_to(pl.global_position)
		if dist < m["rng"]:
			if dist < closest_chase: closest_chase = dist; active_theme = m["thm"]
			m["node"].global_position = m["node"].global_position.move_toward(pl.global_position, m["spd"] * d)
			m["node"].look_at(Vector3(pl.global_position.x, m["node"].global_position.y, pl.global_position.z), Vector3.UP)
			m["node"].rotate_y(PI)
		if dist < 1.15 * m["sc"]:
			get_tree().quit()
	if afx: afx.chase_theme = active_theme

func hit_enemy(origin: Vector3, dir: Vector3, dmg: int) -> float:
	var best := 40.0
	for m in monsters:
		if not m["node"].visible: continue
		var p = m["node"].global_position + Vector3(0, 0.8 * m["sc"], 0); var proj = (p - origin).dot(dir)
		if proj > 0.0 and proj < best and (origin + dir * proj).distance_to(p) < 0.75 * m["sc"]:
			best = proj; m["hp"] -= dmg
			if m["hp"] <= 0: m["node"].visible = false; m["resp"] = 18.0
	return best
