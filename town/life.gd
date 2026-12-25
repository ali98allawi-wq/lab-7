extends Node3D
# الزحمة والناس: يظهرون حوالين اللاعب ويختفون من يبعد

const Cars = preload("res://cars.gd")
const Man = preload("res://man.gd")
const NEAR := 165.0
var game: Node = null
var tr: Array = []
var folk: Array = []
var max_cars: int = 12
var max_folk: int = 9
var add_t: float = 0.0
var circles: Array = []
var circ_t: float = 0.0
var look_i: int = 0
const KINDS := [["sedan", "c9ced2"], ["sedan", "24435f"], ["taxi", ""], ["suv", "39424a"], ["pickup", "8a7b5e"], ["royal", "15181b"], ["sedan", "a5121c"], ["classic", "1f5e3a"], ["sedan", "e6e8ea"], ["suv", "e6e8ea"]]
const BIG := [["v_bus", 2.6, 2.6, 9.9], ["v_garb", 2.5, 2.8, 7.6], ["v_van", 2.1, 2.0, 5.2], ["tuk", 1.3, 1.9, 3.0], ["v_school", 2.6, 2.7, 7.9], ["v_tow", 2.4, 2.4, 6.8]]


func setup() -> void:
	_rings()


# ---------- دوائر المحلات: حلقة، عمود ضوا شفاف، رمز كبير يطفي، والاسم ----------
func _rings() -> void:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;\nuniform vec3 c : source_color;\nuniform float pw = 2.2;\nvoid fragment() { float h = UV.y; float edge = 0.55 + 0.45 * pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.5); float k = pow(h, pw) * 0.42 * edge; k *= 0.82 + 0.18 * sin(TIME * 2.0 + UV.x * 12.56); ALBEDO = c * 1.25; ALPHA = k; }"
	var fs := Shader.new()
	fs.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;\nuniform vec3 c : source_color;\nvoid fragment() { float d = length(UV - 0.5) * 2.0; float r = smoothstep(0.80, 0.86, d) * smoothstep(1.0, 0.94, d); float p = fract(TIME * 0.45); float w = smoothstep(0.10, 0.0, abs(d - p * 0.85)) * (1.0 - p) * 0.6; ALBEDO = c * 1.3; ALPHA = clamp(r * 0.95 + w + 0.16 * step(d, 0.9), 0.0, 1.0); }"
	var si := Shader.new()
	si.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;\nuniform vec3 c : source_color;\nuniform sampler2D ico : filter_linear_mipmap, repeat_disable;\nuniform vec4 cell;\nvoid vertex() { vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(r, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(r, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]); VERTEX.y += sin(TIME * 1.6 + MODEL_MATRIX[3].x) * 0.10; }\nvoid fragment() { vec2 q = UV * 2.0 - 1.0; float d = length(q); vec2 u = q / 0.66; float a = max(abs(u.x), abs(u.y)) < 1.0 ? texture(ico, cell.xy + (u * 0.49 + 0.5) * cell.zw).a : 0.0; vec3 k = mix(c * (1.06 - 0.22 * UV.y), vec3(1.0), smoothstep(0.86, 0.89, d)); ALBEDO = mix(k, vec3(1.0), a); ALPHA = smoothstep(1.0, 0.97, d); ALPHA_SCISSOR_THRESHOLD = 0.4; }"
	var p: Control = game.pad
	var sz: Vector2 = p.icons.get_size()
	for s in game.world.J["spot"]:
		var d: Array = game.Data.SHOPS[s["k"]]
		var col := Color(str(d[2]))
		var r: float = s["r"]
		var at := Vector3(s["p"][0], 0.19, s["p"][1])
		_ring(at, r, col, sh, fs, 4.6)
		var q := QuadMesh.new()
		q.size = Vector2(1.7, 1.7)
		var m := ShaderMaterial.new()
		m.shader = si
		m.set_shader_parameter("c", Vector3(col.r, col.g, col.b))
		m.set_shader_parameter("ico", p.icons)
		var i: int = p.ic.get(d[1], 0)
		m.set_shader_parameter("cell", Vector4(float(i % p.icn) * p.icz / sz.x, float(i / p.icn) * p.icz / sz.y, p.icz / sz.x, p.icz / sz.y))
		q.material = m
		var o := MeshInstance3D.new()
		o.mesh = q
		o.position = at + Vector3(0, 3.35, 0)
		o.visibility_range_end = 130.0
		o.custom_aabb = AABB(Vector3(-1.2, -1.2, -1.2), Vector3(2.4, 2.4, 2.4))
		var t := Label3D.new()
		t.text = d[0]
		t.font = p.font
		t.font_size = 72
		t.outline_size = 20
		t.pixel_size = 0.0066
		t.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		t.outline_modulate = Color(0.03, 0.04, 0.06, 0.85)
		t.position = at + Vector3(0, 2.14, 0)
		t.visibility_range_end = 48.0
		for n in [o, t]:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
			circles.append(n)
	for q in game.world.J["park"]:
		_ring(Vector3(q["p"][0], 0.19, q["p"][1]), 1.1, Color("4a90ff"), sh, fs, 1.15)


func _ring(at: Vector3, r: float, col: Color, sh: Shader, fs: Shader, tall: float) -> void:
	var c := Vector3(col.r, col.g, col.b)
	var cy := CylinderMesh.new()
	cy.top_radius = r * 0.93
	cy.bottom_radius = r * 0.93
	cy.height = tall
	cy.cap_top = false
	cy.cap_bottom = false
	cy.radial_segments = 28
	cy.rings = 0
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("c", c)
	m.set_shader_parameter("pw", 1.5 if tall > 2.0 else 2.2)
	cy.material = m
	var a := MeshInstance3D.new()
	a.mesh = cy
	a.position = at + Vector3(0, tall / 2.0, 0)
	var pm := PlaneMesh.new()
	pm.size = Vector2(r, r) * 2.0
	var m2 := ShaderMaterial.new()
	m2.shader = fs
	m2.set_shader_parameter("c", c)
	pm.material = m2
	var b := MeshInstance3D.new()
	b.mesh = pm
	b.position = at + Vector3(0, 0.03, 0)
	for n in [a, b]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 95.0
		add_child(n)
		circles.append(n)


# ---------- السيارات ----------
func _lane(e: Dictionary, fwd: bool, off: float) -> PackedVector3Array:
	var l: PackedVector3Array = e["p"]
	var o := PackedVector3Array()
	var n: int = l.size()
	for i in n:
		var k: int = i if fwd else n - 1 - i
		var a: Vector3 = l[maxi(k - 1, 0)]
		var b: Vector3 = l[mini(k + 1, n - 1)]
		var d: Vector3 = (b - a).normalized()
		if not fwd:
			d = -d
		o.append(l[k] + d.cross(Vector3.UP).normalized() * off)
	return o


func _off(e: Dictionary, slow: bool) -> float:
	var h: float = e["hw"]
	if h > 7.0:
		return 5.7 if slow else 2.05
	return 2.7


# الضلع الجاي من التقاطع: مو الي جينا منه، ويفضل يمشي عدل
func _next(q: Dictionary) -> void:
	var e: Dictionary = game.nav.edges[q["e"]]
	var n: int = e["b"] if q["f"] else e["a"]
	var l: Array = game.nav.adj[n]
	var pick: Array = []
	var p: PackedVector3Array = q["p"]
	var d0: Vector3 = (p[p.size() - 1] - p[p.size() - 2]).normalized()
	for i in l:
		if i == q["e"]:
			continue
		var e2: Dictionary = game.nav.edges[i]
		if e2["k"] == "hill" and q["big"]:
			continue
		var f: bool = e2["a"] == n
		var l2: PackedVector3Array = e2["p"]
		var d1: Vector3 = (l2[1] - l2[0]).normalized() if f else (l2[l2.size() - 2] - l2[l2.size() - 1]).normalized()
		var w: int = 4 if d0.dot(d1) > 0.8 else 1
		for k in w:
			pick.append([i, f])
	if pick.is_empty():
		pick.append([q["e"], not q["f"]])
	var c: Array = pick.pick_random()
	var ne: Dictionary = game.nav.edges[c[0]]
	var lane: PackedVector3Array = _lane(ne, c[1], _off(ne, q["slow"]))
	# منحني ناعم يوصل الخطين جوّه التقاطع
	var a: Vector3 = p[p.size() - 1]
	var b: Vector3 = lane[0]
	var db: Vector3 = (lane[1] - lane[0]).normalized()
	var g: float = a.distance_to(b)
	var c0: Vector3 = a + d0 * g * 0.40
	var c1: Vector3 = b - db * g * 0.40
	var o := PackedVector3Array()
	for i in range(1, 8):
		o.append(a.bezier_interpolate(c0, c1, b, i / 8.0))
	q["turn"] = o.size()
	o.append_array(lane)
	q["e"] = c[0]
	q["f"] = c[1]
	q["p"] = o
	q["i"] = 0
	q["bend"] = d0.angle_to(db)


func _spawn_car() -> void:
	var at: Vector3 = game.here()
	var l: Array = []
	for i in game.nav.edges.size():
		var e: Dictionary = game.nav.edges[i]
		if e["k"] == "hill" and randf() < 0.8:
			continue
		var m: Vector3 = e["p"][e["p"].size() / 2]
		var d: float = m.distance_to(at)
		if d > 60.0 and d < NEAR:
			l.append(i)
	if l.is_empty():
		return
	var ei: int = l.pick_random()
	var e: Dictionary = game.nav.edges[ei]
	var f: bool = randf() < 0.5
	var big: bool = randf() < 0.24
	var slow: bool = big or randf() < 0.45
	var p: PackedVector3Array = _lane(e, f, _off(e, slow))
	var k: int = randi_range(1, maxi(1, p.size() - 3))
	for q in tr:
		if q["n"].global_position.distance_to(p[k]) < 16.0:
			return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null and cam.is_position_in_frustum(p[k]) and p[k].distance_to(at) < 95.0:
		return
	var n := RigidBody3D.new()
	n.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	n.freeze = true
	n.collision_layer = 2
	n.collision_mask = 1 | 2 | 4
	n.mass = 1400.0 if not big else 4200.0
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	var z: Vector3
	if big:
		var b: Array = BIG.pick_random()
		if e["hw"] < 7.0 and b[3] > 6.0:
			b = BIG[[2, 3].pick_random()]
		z = Vector3(b[1], b[2], b[3])
		var mi := MeshInstance3D.new()
		mi.mesh = game.world.mesh(b[0])
		n.add_child(mi)
	else:
		var c: Array = KINDS.pick_random()
		var d: Dictionary = Cars.DATA[c[0]]
		z = Vector3(float(d["w"]) * 1.9, float(d["top"]), float(d["l"]) * 1.95)
		n.add_child(game.cars.make(c[0], c[1]))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(z.x, z.y * 0.82, z.z)
	cs.shape = bs
	cs.position.y = z.y * 0.55
	n.add_child(cs)
	add_child(n)
	var d2: Vector3 = (p[k + 1] - p[k]).normalized()
	n.global_transform = Transform3D(Basis.looking_at(-d2, Vector3.UP), p[k])
	n.reset_physics_interpolation()
	tr.append({"n": n, "e": ei, "f": f, "p": p, "i": k, "v": 6.0, "top": (9.5 if big else randf_range(10.5, 14.5)) * (1.0 if e["hw"] > 7.0 else 0.8), "l": z.z / 2.0, "w": z.x / 2.0, "slow": slow, "big": big, "turn": 0, "bend": 0.0, "stuck": 0.0, "loose": 0.0, "hold": 0.0})


func physics(dt: float) -> void:
	if game.mode == "menu" and game.t < 1.0:
		return
	var me: Vector3 = game.here()
	var walk: bool = game.mode in ["walk", "enter", "leave"]
	var pc: Node3D = game.car
	for q in tr.duplicate():
		var n: RigidBody3D = q["n"]
		var at: Vector3 = n.global_position
		if at.distance_to(me) > NEAR + 45.0 or at.y < -8.0:
			tr.erase(q)
			n.queue_free()
			continue
		if q["loose"] > 0.0:
			q["loose"] -= dt
			if q["loose"] <= 0.0 and at.distance_to(me) < 60.0:
				q["loose"] = 3.0
			elif q["loose"] <= 0.0:
				tr.erase(q)
				n.queue_free()
			continue
		var p: PackedVector3Array = q["p"]
		var i: int = q["i"]
		if i >= p.size() - 1:
			_next(q)
			p = q["p"]
			i = 0
		var f: Vector3 = n.global_transform.basis.z
		var want: float = q["top"]
		# يخفف قبل التقاطع واللفة
		var left: int = p.size() - i
		if left < 5:
			want = minf(want, 6.5)
		if i < q["turn"]:
			want = minf(want, lerpf(8.0, 4.2, clampf(q["bend"] / 1.5, 0.0, 1.0)))
		# شي گدامه: سيارات الزحمة، سيارة اللاعب، أو اللاعب نفسه
		var see: float = 5.0 + q["v"] * q["v"] / 9.0
		var ahead: float = INF
		for o in tr:
			if o == q:
				continue
			var d: Vector3 = o["n"].global_position - at
			var z: float = d.dot(f)
			if z > 0.0 and z < see + 14.0 and absf(d.dot(f.cross(Vector3.UP))) < q["w"] + o["w"] + 0.15:
				ahead = minf(ahead, z - q["l"] - o["l"])
		if pc != null or not game.fleet.is_empty():
			for c in game.fleet:
				var d: Vector3 = c.global_position - at
				var z: float = d.dot(f)
				if z > 0.0 and absf(d.y) < 2.0 and absf(d.dot(f.cross(Vector3.UP))) < q["w"] + 1.15:
					ahead = minf(ahead, z - q["l"] - 2.4)
		if walk:
			var d: Vector3 = me - at
			var z: float = d.dot(f)
			if z > 0.0 and absf(d.y) < 1.6 and absf(d.dot(f.cross(Vector3.UP))) < q["w"] + 0.45:
				ahead = minf(ahead, z - q["l"] - 0.8)
		for h in folk:
			if h["on"] == "cross":
				var d: Vector3 = h["n"].global_position - at
				var z: float = d.dot(f)
				if z > 0.0 and absf(d.dot(f.cross(Vector3.UP))) < q["w"] + 0.6:
					ahead = minf(ahead, z - q["l"] - 0.8)
		if ahead < see + 6.0:
			want = minf(want, sqrt(maxf(0.0, (ahead - 1.6) * 7.0)))
		if q["hold"] > 0.0:
			q["hold"] -= dt
			want = 0.0
		var a: float = 3.0 if want > q["v"] else 8.5
		q["v"] = move_toward(q["v"], want, a * dt)
		q["stuck"] = q["stuck"] + dt if q["v"] < 0.3 else 0.0
		if q["stuck"] > 9.0 and at.distance_to(me) > 45.0:
			tr.erase(q)
			n.queue_free()
			continue
		if q["v"] < 0.02:
			continue
		var go: float = q["v"] * dt
		var pos: Vector3 = at
		while go > 0.0 and i < p.size() - 1:
			var to: Vector3 = p[i + 1] - pos
			var l: float = to.length()
			if l > go:
				pos += to / l * go
				go = 0.0
			else:
				pos = p[i + 1]
				go -= l
				i += 1
		q["i"] = i
		# يباوع لنقطة أبعد شوية حتى اللفة تصير ناعمة
		var aim: Vector3 = p[mini(i + 1, p.size() - 1)]
		var k: int = i + 1
		while k < p.size() - 1 and pos.distance_to(aim) < 3.2:
			k += 1
			aim = p[k]
		var dir: Vector3 = aim - pos
		if dir.length() > 0.2:
			f = f.slerp(dir.normalized(), minf(1.0, dt * 5.5)).normalized()
		n.global_transform = Transform3D(Basis.looking_at(-f, Vector3.UP), pos)
		# ضربها اللاعب: تصير جسم حر وتندفع
		if pc != null and game.mode == "drive":
			var cv: Vector3 = pc.linear_velocity
			var d: Vector3 = pos - pc.global_position
			if d.length() < q["l"] + 3.6 and (cv - f * q["v"]).dot(d.normalized()) > 4.5 and pc.get_contact_count() > 0 and pc.get_colliding_bodies().has(n):
				n.freeze = false
				n.linear_velocity = f * q["v"] + cv * clampf(1500.0 / n.mass, 0.2, 0.75) * 0.6
				n.angular_velocity = Vector3(0, randf_range(-1.0, 1.0), 0)
				q["loose"] = 9.0
				game.snd.hit("crash", randf_range(0.9, 1.1))
		# تصدم الي يمشي بنص الشارع
		if walk and q["v"] > 4.8 and game.mode == "walk" and game.me.mode == "walk" and not game.swim_on:
			var l3: Vector3 = n.global_transform.affine_inverse() * me
			if absf(l3.x) < q["w"] + 0.3 and absf(l3.z) < q["l"] + 0.35 and l3.y > -0.7 and l3.y < 1.0:
				game.me.knock(f * q["v"] * 0.85)
				game.hurt(q["v"] * 1.7)
				q["hold"] = 4.0
				game.snd.hit("bump", 0.9)


func honk() -> void:
	for q in tr:
		var d: Vector3 = q["n"].global_position - game.here()
		if d.length() < 16.0:
			q["hold"] = 0.0
			q["top"] = minf(17.0, q["top"] + 1.0)


# ---------- الناس ----------
func _spawn_folk() -> void:
	var at: Vector3 = game.here()
	var l: Array = []
	for i in game.world.J["peds"].size():
		var p: Array = game.world.J["peds"][i]
		for k in range(0, p.size(), 6):
			var d: float = Vector2(float(p[k][0]) - at.x, float(p[k][1]) - at.z).length()
			if d > 28.0 and d < 72.0:
				l.append([i, k])
	if l.is_empty():
		return
	var c: Array = l.pick_random()
	var p: Array = game.world.J["peds"][c[0]]
	var pos := Vector3(p[c[1]][0], 0.15, p[c[1]][1])
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null and cam.is_position_in_frustum(pos + Vector3(0, 1, 0)) and pos.distance_to(at) < 45.0:
		return
	var av: String = ["x1", "x3", "x4", "x5", "x2", "x6", "x7", "x10", "x12", "x11", "x9", "x3", "x7", "x12"][look_i % 14]
	look_i += 1
	var m := Man.new()
	m.lite = true
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	m.setup({"g": "f" if av in game.Data.GIRLS else "m", "av": av, "skin": "cf9a72", "shirt": "1f7fd1", "pants": "2c3a42", "cover": "none", "hair": "fade", "hairc": "231815", "beard": "none", "beardc": "231815", "mus": "none", "musc": "231815", "glass": "none", "coverc": ""}, 1)
	m.ready_up()
	m.fixed_lod = -1
	m.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	m.global_position = pos
	folk.append({"n": m, "l": c[0], "i": c[1], "d": 1 if randf() < 0.5 else -1, "v": randf_range(1.15, 1.55), "on": "walk", "t": randf_range(8.0, 30.0), "say": 0.0, "off": randf_range(-0.7, 0.7)})


func _folk(dt: float) -> void:
	var me: Vector3 = game.here()
	for q in folk.duplicate():
		var m: Man = q["n"]
		var at: Vector3 = m.global_position
		if at.distance_to(me) > 95.0:
			folk.erase(q)
			m.queue_free()
			continue
		if m.mode != "walk":
			m.move(Vector3.ZERO, false, dt)
			continue
		# دعمته سيارة
		var hit: bool = false
		for c in game.fleet:
			var v: Vector3 = c.linear_velocity
			if v.length() < 4.5:
				continue
			var l: Vector3 = c.global_transform.affine_inverse() * at
			var d: Dictionary = Cars.DATA[c.kind]
			if absf(l.y) < 0.8 and absf(l.x) < float(d["w"]) + 0.28 and absf(l.z) < float(d["l"]) + 0.35:
				m.lite = false
				m.knock(v * 0.85)
				hit = true
				game.snd.hit("bump", 0.95)
				break
		if hit:
			continue
		q["t"] -= dt
		if q["on"] == "stand":
			m.state("stop")
			m.vel = 0.0
			if q["t"] <= 0.0:
				q["on"] = "walk"
				q["t"] = randf_range(14.0, 40.0)
			continue
		if q["t"] <= 0.0:
			q["on"] = "stand"
			q["t"] = randf_range(3.0, 8.0)
			continue
		var p: Array = game.world.J["peds"][q["l"]]
		var n: int = p.size()
		var j: int = posmod(int(q["i"]) + int(q["d"]), n)
		var a := Vector3(p[int(q["i"])][0], 0, p[int(q["i"])][1])
		var b := Vector3(p[j][0], 0, p[j][1])
		var f: Vector3 = (b - a).normalized()
		var to: Vector3 = b + f.cross(Vector3.UP) * float(q["off"]) - at
		to.y = 0.0
		if to.length() < 0.7:
			q["i"] = j
			continue
		var dir: Vector3 = to.normalized()
		# يحيد عن اللاعب والناس
		var stop: bool = false
		var o: Array = [me] if game.mode != "drive" else []
		for h in folk:
			if h != q:
				o.append(h["n"].global_position)
		for w in o:
			var d: Vector3 = (w - at) * Vector3(1, 0, 1)
			var l: float = d.length()
			if l < 1.5 and d.dot(dir) > 0.0:
				dir = (dir + dir.cross(Vector3.UP) * (1.0 if d.dot(dir.cross(Vector3.UP)) < 0.0 else -1.0) * (1.5 - l) * 1.6).normalized()
			if l < 0.55:
				stop = true
		m.yaw = lerp_angle(m.yaw, atan2(dir.x, dir.z), minf(1.0, dt * 5.0))
		m.rotation.y = m.yaw
		m.vel = lerpf(m.vel, 0.0 if stop else float(q["v"]), minf(1.0, dt * 4.0))
		at += Vector3(sin(m.yaw), 0, cos(m.yaw)) * m.vel * dt
		at.y = 0.15
		m.global_position = at
		m.state("walk")


func step(dt: float) -> void:
	add_t -= dt
	if add_t <= 0.0:
		add_t = 0.22
		var q: int = int(game.S["set"]["q"])
		var nc: int = [7, 10, 13][q]
		var nf: int = [4, 7, 10][q]
		if game.mode == "room":
			nc = 0
			nf = 0
		if tr.size() < nc:
			_spawn_car()
		if folk.size() < nf:
			_spawn_folk()
	_folk(dt)


# أقرب شخص للسلام
func near_man() -> Dictionary:
	for q in folk:
		var d: Vector3 = q["n"].global_position - game.me.global_position
		if d.length() < 2.4:
			return q
	return {}


# يسلم عليه: الاثنين يمدون إيديهم سوا
func shake() -> bool:
	var q: Dictionary = near_man()
	if q.is_empty() or game.me.mode != "walk":
		return false
	var a: Man = game.me
	var b: Man = q["n"]
	var d: Vector3 = (b.global_position - a.global_position) * Vector3(1, 0, 1)
	var f: Vector3 = d.normalized() if d.length() > 0.1 else a.fwd()
	b.global_position = a.global_position + f * 1.12
	b.global_position.y = 0.15
	a.yaw = atan2(f.x, f.z)
	b.yaw = a.yaw + PI
	a.rotation.y = a.yaw
	b.rotation.y = b.yaw
	q["on"] = "stand"
	q["t"] = 5.0
	b.vel = 0.0
	a.act("shake1")
	b.act("shake2")
	get_tree().create_timer(4.2).timeout.connect(func() -> void:
		if is_instance_valid(b) and b.act_on != "":
			b.act_stop())
	return true
