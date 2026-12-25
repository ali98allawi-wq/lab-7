extends Node3D
# الرمي: حجارة بالإيد، تنرمي لمكان النقطة بنص الشاشة وتطير بفيزياء حقيقية

const SPEED := 21.0
const G := 9.8
var game: Node = null
var hand: BoneAttachment3D = null
var mesh: ArrayMesh
var fly: Array = []


func _ready() -> void:
	# حجارة: كرة مكسرة الأطراف
	var s := SphereMesh.new()
	s.radius = 0.048
	s.height = 0.082
	s.radial_segments = 9
	s.rings = 5
	var a: Array = s.get_mesh_arrays()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in a[Mesh.ARRAY_INDEX]:
		var p: Vector3 = v[i]
		var k: float = 1.0 + 0.24 * sin(p.x * 90.0 + 1.0) * cos(p.y * 70.0 + p.z * 60.0)
		var c: float = 0.42 + 0.10 * sin(p.x * 210.0 + p.z * 170.0)
		st.set_color(Color(c, c * 0.95, c * 0.86))
		st.add_vertex(p * k)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	st.set_material(m)
	mesh = st.commit()


# يمسك أو يترك
func hold(k: String) -> void:
	game.held_k = k
	if hand != null and is_instance_valid(hand):
		hand.queue_free()
	hand = null
	game.me.grip_on = k != ""
	if k == "":
		return
	hand = BoneAttachment3D.new()
	hand.bone_name = game.me.sk.get_bone_name(game.me.ARM_R + 2)
	game.me.sk.add_child(hand)
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = Vector3(-0.095, -0.035, 0.012)
	hand.add_child(n)


# وين تأشر النقطة: أقرب شي على خط الكاميرا
func aim() -> Vector3:
	var c: Camera3D = game.cam
	var f: Vector3 = -c.global_basis.z
	var a: Vector3 = c.global_position + f * (c.global_position.distance_to(game.me.global_position + Vector3(0, 1.4, 0)) + 0.4)
	var b: Vector3 = a + f * 45.0
	var q := PhysicsRayQueryParameters3D.create(a, b, 7, [game.me.get_rid()] if game.me is CollisionObject3D else [])
	var h: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(q)
	if not h.is_empty():
		b = h["position"]
	for p in _people():
		var o: Vector3 = p[0] + Vector3(0, 1.1, 0)
		var d: float = (o - a).dot(f)
		if d > 0.0 and d < a.distance_to(b) and (a + f * d).distance_to(o) < 0.75:
			b = a + f * d
	return b


func _people() -> Array:
	var l: Array = []
	for q in game.life.folk:
		l.append([q["n"].global_position, "folk", q])
	for i in game.net.others:
		var o: Dictionary = game.net.others[i]
		if o["man"] != null and is_instance_valid(o["man"]) and o["man"].visible:
			l.append([o["man"].global_position, "net", i])
	return l


# لحظة ترك الحجارة من الإيد
func launch() -> void:
	var to: Vector3 = aim()
	var from: Vector3 = game.me.global_position + game.me.fwd() * 0.42 + Vector3(0, 1.78, 0) - game.me.global_basis.x * 0.22
	var d: Vector3 = to - from
	var t: float = clampf(d.length() / SPEED, 0.05, 3.0)
	var v: Vector3 = d / t + Vector3(0, 0.5 * G * t, 0)
	spawn(from, v, true)
	game.net.cast("t", {"p": [snappedf(from.x, 0.01), snappedf(from.y, 0.01), snappedf(from.z, 0.01)], "v": [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]})
	if hand != null and is_instance_valid(hand):
		hand.visible = false
		get_tree().create_timer(0.55).timeout.connect(func() -> void:
			if hand != null and is_instance_valid(hand):
				hand.visible = true)


# mine: بس حجارتي أنا تحسب الضربة، حتى ما تنحسب مرتين
func spawn(from: Vector3, v: Vector3, mine: bool) -> void:
	var b := RigidBody3D.new()
	b.mass = 0.35
	b.collision_layer = 0
	b.collision_mask = 7
	b.continuous_cd = true
	b.contact_monitor = true
	b.max_contacts_reported = 2
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.32
	pm.friction = 0.8
	b.physics_material_override = pm
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.045
	c.shape = s
	b.add_child(c)
	var n := MeshInstance3D.new()
	n.mesh = mesh
	b.add_child(n)
	if game.me is CollisionObject3D:
		b.add_collision_exception_with(game.me)
	add_child(b)
	b.global_position = from
	b.linear_velocity = v
	b.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	var q: Dictionary = {"n": b, "t": 0.0, "was": from, "mine": mine, "hits": 0}
	fly.append(q)
	b.body_entered.connect(func(o: Node) -> void: _bang(q, o))
	if fly.size() > 8:
		fly.pop_front()["n"].queue_free()


func _bang(q: Dictionary, o: Node) -> void:
	var b: RigidBody3D = q["n"]
	q["hits"] += 1
	var far: float = b.global_position.distance_to(game.here())
	if q["hits"] < 4 and far < 40.0:
		game.snd.hit("stone", randf_range(0.93, 1.08), clampf(1.0 - far / 45.0, 0.1, 1.0) / float(q["hits"]))
	if q["hits"] == 1 and o in game.fleet and o.has_method("add_dent") and not o.two:
		# خدش خفيف، بدون كلفة تصليح
		o.add_dent((b.global_position - o.global_position).normalized(), 0.022)


func _physics_process(dt: float) -> void:
	for q in fly.duplicate():
		var b: RigidBody3D = q["n"]
		q["t"] += dt
		var p: Vector3 = b.global_position
		if q["hits"] == 0 and b.linear_velocity.length() > 5.0:
			for z in _people() + ([] if q["mine"] else [[game.me.global_position, "me", null]]):
				var a: Vector3 = z[0]
				var c: Vector3 = Geometry3D.get_closest_point_to_segment(a + Vector3(0, 1.0, 0), q["was"], p)
				if c.y > a.y and c.y < a.y + 1.85 and Vector2(c.x - a.x, c.z - a.z).length() < 0.32:
					q["hits"] = 1
					var f: Vector3 = (b.linear_velocity * Vector3(1, 0, 1)).normalized()
					b.linear_velocity = -b.linear_velocity * 0.12
					if q["mine"]:
						game.snd.hit("punch", 0.8)
						if z[1] == "folk":
							game.life.struck(z[2], f, 1.0)
						elif z[1] == "net":
							game.net.strike(z[2], 6.0, f)
					break
		q["was"] = p
		if q["t"] > 12.0 or p.y < -6.0:
			b.queue_free()
			fly.erase(q)
