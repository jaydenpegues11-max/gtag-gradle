extends CharacterBody3D
var speed_mult := 1.0
# Gorilla-style VR player: arms, hands, pushing movement.
# Use it on its own CharacterBody3D. It creates the camera and controllers itself.

@export var eye_height := 0.75      # lower = closer to the floor
@export var arm_reach := 1.15       # higher = longer arms
@export var jump_boost := 1.15
@export var max_speed := 7.0
@export var fur := Color(0.45, 0.25, 0.1)
@export var skin := Color(0.93, 0.74, 0.55)

const HAND_R := 0.06
var origin := XROrigin3D.new()
var cam := XRCamera3D.new()
var hands: Array = []
var arms: Array = []
var torso := Node3D.new()
var col := CollisionShape3D.new()
var ball := SphereShape3D.new()
var last := [Vector3.ZERO, Vector3.ZERO]
var touching := [false, false]
var history: Array = []
var vel := Vector3.ZERO
var yaw := 0.0
var started := false

func _ready():
	Engine.physics_ticks_per_second = 72
	collision_layer = 2
	collision_mask = 1
	add_child(origin)
	origin.add_child(cam)
	var cap := CapsuleShape3D.new()
	cap.radius = 0.18
	cap.height = eye_height + 0.15
	col.shape = cap
	add_child(col)
	ball.radius = HAND_R
	add_child(torso)
	torso.top_level = true
	mesh(torso, sphere(0.2), Vector3(0, -0.38, 0.06), fur, Vector3(1.15, 1.35, 0.8))
	mesh(torso, sphere(0.14), Vector3(0, -0.39, -0.06), skin, Vector3(1, 1.4, 0.6))
	for i in 2:
		var c := XRController3D.new()
		c.tracker = "left_hand" if i == 0 else "right_hand"
		c.pose = "aim"
		origin.add_child(c)
		hands.append(c)
		var upper := limb(0.065)
		var lower := limb(0.055)
		var elbow := Node3D.new()
		add_child(elbow)
		elbow.top_level = true
		mesh(elbow, sphere(0.065), Vector3.ZERO, fur)
		arms.append({"upper": upper, "elbow": elbow, "lower": lower, "hand": make_hand(i)})
	var xr := XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

# ---------- model ----------
func sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	return m

func mesh(parent: Node, shape: Mesh, pos: Vector3, color: Color, s := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.mesh = shape
	mi.material_override = mat
	mi.position = pos
	mi.scale = s
	parent.add_child(mi)
	return mi

func limb(r: float) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r * 0.85
	m.bottom_radius = r
	m.height = 1.0
	var mi := mesh(self, m, Vector3.ZERO, fur)
	mi.top_level = true
	return mi

func make_hand(i: int) -> Node3D:
	var h := Node3D.new()
	add_child(h)
	h.top_level = true
	var side := 1.0 if i == 0 else -1.0
	mesh(h, sphere(0.06), Vector3.ZERO, skin, Vector3(1, 0.6, 1.15))
	for f in 4:
		mesh(h, sphere(0.019), Vector3((f - 1.5) * 0.03, 0, -0.095), skin, Vector3(1, 1, 2.4))
	var thumb := mesh(h, sphere(0.022), Vector3(0.065 * side, -0.005, -0.03), skin, Vector3(1, 1, 2.1))
	thumb.rotation.y = -0.7 * side
	return h

func stretch(mi: MeshInstance3D, a: Vector3, b: Vector3):
	var d := b - a
	var length: float = max(d.length(), 0.001)
	var y := d / length
	var x := y.cross(Vector3.FORWARD if abs(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT).normalized()
	mi.global_transform = Transform3D(Basis(x, y * length, x.cross(y)), a + d * 0.5)

func draw_body():
	var f := -cam.global_basis.z
	if Vector2(f.x, f.z).length() > 0.3:
		yaw = lerp_angle(yaw, atan2(-f.x, -f.z), 0.2)
	var turn := Basis(Vector3.UP, yaw)
	torso.global_transform = Transform3D(turn, cam.global_position)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var shoulder: Vector3 = cam.global_position + turn * Vector3(0.21 * side, -0.27, 0.07)
		var wrist: Vector3 = last[i]
		var d := wrist - shoulder
		var l: float = max(d.length(), 0.01)
		# elbow bends out, back and down
		var bend := turn * Vector3(side, -0.6, 0.7)
		bend = (bend - d / l * bend.dot(d / l)).normalized()
		var half: float = min(l, 0.76) * 0.5
		var elbow := shoulder + d * 0.5 + bend * sqrt(max(0.38 * 0.38 - half * half, 0.0))
		stretch(arms[i].upper, shoulder, elbow)
		stretch(arms[i].lower, elbow, wrist)
		arms[i].elbow.global_position = elbow
		arms[i].hand.global_transform = Transform3D(hands[i].global_basis.orthonormalized(), wrist)

# ---------- movement ----------
func target(i: int) -> Vector3:
	var head := cam.global_position
	return head + (hands[i].global_position - head) * arm_reach

# Moves a hand-sized ball and stops it at walls and floors.
func sweep(from: Vector3, to: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	q.exclude = [get_rid()]
	q.transform = Transform3D(Basis(), from)
	q.margin = 0.015
	var rest := space.get_rest_info(q)
	if rest and (to - from).dot(rest.normal) > 0.0:
		from += rest.normal * 0.01
		q.transform.origin = from
	q.margin = 0.0
	q.motion = to - from
	var r := space.cast_motion(q)
	if r[0] >= 1.0:
		return {"pos": to, "hit": false}
	return {"pos": from.lerp(to, r[0]), "hit": true}

func reset_hands():
	for i in 2:
		# come from the head, so a hand never starts inside the floor
		last[i] = sweep(cam.global_position, target(i)).pos
		touching[i] = false

func _physics_process(delta: float):
	# keep the collider under your real head
	col.global_position = cam.global_position + Vector3(0, -(eye_height - 0.15) * 0.5, 0)
	if not started:
		started = true
		reset_hands()
		return
	var start := global_position
	var push := [Vector3.ZERO, Vector3.ZERO]
	var hit := [false, false]
	for i in 2:
		var want := target(i)
		var down := Vector3.DOWN * 19.6 * delta * delta
		var r := sweep(last[i], want + down)
		if r.hit:
			hit[i] = true
			push[i] = (last[i] if touching[i] else r.pos) - want
	var move: Vector3 = push[0] + push[1]
	if (hit[0] or touching[0]) and (hit[1] or touching[1]):
		move *= 0.5
	if hit[0] or hit[1]:
		vel = Vector3.ZERO
	else:
		vel.y -= 9.8 * delta
	var rest := move + vel * delta
	var grounded := false
	for step in 4:
		var k := move_and_collide(rest)
		if k == null:
			break
		var n := k.get_normal()
		rest = k.get_remainder().slide(n)
		vel = vel.slide(n)
		grounded = grounded or n.y > 0.7
	if grounded and not (hit[0] or hit[1]):
		vel = vel.move_toward(Vector3.ZERO, 12.0 * delta)
	var was: bool = touching[0] or touching[1]
	for i in 2:
		var want := target(i)
		var r := sweep(last[i], want)
		last[i] = r.pos
		touching[i] = hit[i] or r.hit
		# free a hand that got caught behind something
		var blocked := PhysicsRayQueryParameters3D.create(cam.global_position, last[i], 1, [get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(blocked):
			last[i] = sweep(cam.global_position, want).pos
		if last[i].distance_to(want) > 0.8:
			var ray := PhysicsRayQueryParameters3D.create(cam.global_position, want, 1, [get_rid()])
			if not get_world_3d().direct_space_state.intersect_ray(ray):
				last[i] = want
				touching[i] = false
	history.append((global_position - start) / delta)
	if history.size() > 8:
		history.pop_front()
	if was and not (touching[0] or touching[1]):
		var avg := Vector3.ZERO
		for v in history:
			avg += v
		avg /= history.size()
		if avg.length() > 0.5:
			vel = (avg * jump_boost).limit_length(max_speed)
	if global_position.y < -20.0:
		global_position = Vector3(0, 2, 0)
		vel = Vector3.ZERO
		reset_hands()
	draw_body()

func _climb_fix():
	if velocity.length() > 8.5: velocity = velocity.normalized() * 8.5
	for p in ["left_touching","right_touching","l_touch","r_touch","left_grounded","right_grounded"]:
		if get(p) == true and velocity.y < 0.0:
			velocity.y *= 0.12; velocity.x *= 0.85; velocity.z *= 0.85; break

func _hide_hand_meshes():
	for n in find_children("*", "MeshInstance3D", true, false):
		var p = n.get_parent()
		if p and ("hand" in p.name.to_lower() or "ctrl" in p.name.to_lower() or "controller" in p.name.to_lower()):
			n.visible = false

func _hide_old_rig():
	for n in find_children("*", "MeshInstance3D", true, false):
		n.visible = false
