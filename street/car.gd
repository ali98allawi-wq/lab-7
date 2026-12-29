extends RigidBody3D
# سيارة بأربع نوابض حقيقية: كل تاير يلمس الگاع وحده ويدفع البدي من مكانه

const Cars = preload("res://cars.gd")

var model: Node3D
var w3: Node3D
var kind: String = "suv"
# كل تاير: {at, r, x, xv, spin, w, slip, on, n, load, node, pivot, front, y, last}
var wh: Array = []
var gas: float = 0.0
var brake: float = 0.0
var hand: bool = false
var steer_in: float = 0.0
var steer: float = 0.0
var on: bool = false
var v: float = 0.0
var side_v: float = 0.0
var hit: float = 0.0
var mu: float = 1.12
var vmax: float = 52.0
var power: float = 165000.0
var push: float = 8200.0
var stop_k: float = 1.0
var stiff: float = 0.22
var last_v := Vector3.ZERO
# السرعة قبل آخر دعمة
var pre_v := Vector3.ZERO
var skid: float = 0.0
var wheelspin: float = 0.0
var base: float = 1.45
var track: float = 0.8
var puffs: Callable = Callable()
var marks: MultiMesh
static var mark_i: int = 0
var sh: Node3D
var hull_y: float = 0.0
var hull_n: Node3D = null
var flat_t: float = 0.0
const MARKS := 1800
static var tops: Dictionary = {}
# سيارة تمشي وحدها
var npc: bool = false


# ماطور: تايرين يبينون وأربع نقاط توازن، والبدي يميل بالاستدارة
var two: bool = false
var lean: float = 0.0


# مواصفات سيارة اللاعب: نظافة وتعديلات
var spec: Dictionary = {}
var lamp: float = 0.0
# نسبة القوة: 1 سليمة، والتعبانة أضعف
var tired: float = 1.0
# حالتها صفر: تزحف زحف
var crawl: bool = false


func setup(cars: Cars, k: String, hex: String, look: Dictionary, mk: MultiMesh) -> void:
	kind = k
	two = Cars.TWO.has(k)
	marks = mk
	var d: Dictionary = Cars.DATA[k]
	var c: Dictionary = {"k": k, "c": hex, "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 0.0, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	for q in spec:
		c[q] = spec[q]
	model = cars.make_player(c, look, 1)
	add_child(model)
	hull_n = model.get_meta("hull")
	for n in model.get_children():
		if n is MeshInstance3D and n.mesh is PlaneMesh:
			sh = n
	# ظل السيارة من مجسم خفيف، نفس الشكل بربع الشغل
	for n in model.find_children("*", "GeometryInstance3D", true, false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fi: MeshInstance3D = null
	if d.has("art"):
		var fm: Node3D = cars.make(k, hex)
		fi = fm.get_meta("far")
		fm.remove_child(fi)
		fm.free()
	else:
		# البايسكل: ماله مجسم بعيد، ظله وسطحه من صندوق نحيف
		fi = MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.06, 0.7, 1.6)
		fi.mesh = bx
		fi.position.y = 0.5
	fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	model.add_child(fi)
	# سطح السيارة الحقيقي: القدم والتسلق يستعملونه، وما يأثر على فيزياء السيارة
	if not tops.has(k):
		var tm := ConcavePolygonShape3D.new()
		tm.backface_collision = true
		tm.set_faces(fi.mesh.get_faces())
		tops[k] = tm
	var tb := StaticBody3D.new()
	tb.collision_layer = 8
	tb.collision_mask = 0
	tb.set_meta("car", self)
	var tc := CollisionShape3D.new()
	tc.shape = tops[k]
	tb.add_child(tc)
	fi.add_child(tb)
	if sh != null:
		# الظل الناعم يصير ظل تلامس بس، لأن الشمس عندها ظل حقيقي
		sh.top_level = true
		sh.scale = Vector3(0.86, 1, 0.92)
	var hw: float = d["w"]
	var hl: float = d["l"]
	var off: float = d.get("off", 0.0)
	mass = 1650.0 if k == "suv" else (1450.0 if k != "sport" else 1350.0)
	if k in ["tipper", "semi"]:
		mass = 2900.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.54 if k == "suv" else (0.40 if k in ["sport", "classic", "roadster"] else 0.56), 0.05)
	inertia = Vector3(mass * 1.55, mass * 1.75, mass * 0.42)
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.25
	can_sleep = false
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	var pm := PhysicsMaterial.new()
	pm.friction = 0.22
	pm.bounce = 0.12
	physics_material_override = pm
	var top: float = d.get("top", 1.1)
	# البدي مرفوع عن الگاع حتى التاير يصعد الرصيف قبل البدي
	if two:
		mass = 300.0 if k == "scooter" else (420.0 if k != "bike" else 160.0)
		center_of_mass = Vector3(0, 0.30, 0.0)
		inertia = Vector3(mass * 0.75, mass * 0.60, mass * 0.34)
		for q in [[Vector3(0.44, 0.52, hl * 1.72), Vector3(0, 0.56, 0)], [Vector3(0.50, 0.55, 0.62), Vector3(0, 1.10, -0.25)]]:
			var cs := CollisionShape3D.new()
			var cv := ConvexPolygonShape3D.new()
			cv.points = _bevel(q[0], 0.10)
			cs.shape = cv
			cs.position = q[1]
			add_child(cs)
		var iv: Transform3D = model.global_transform.affine_inverse()
		for w in model.get_meta("wheels"):
			var p: Vector3 = iv * (w[0] as Node3D).global_position
			for x in [-0.36, 0.36]:
				wh.append({"at": Vector3(x, 0, p.z), "r": p.y, "x": 0.0, "xv": 0.0, "spin": 0.0, "w": 0.0, "slip": 0.0, "on": false, "p": Vector3.ZERO, "n": Vector3.UP, "load": mass * 9.8 / 4.0, "node": w[0], "pivot": w[1], "front": p.z > 0.0, "y": p.y, "last": Vector3.INF, "x0": x})
		base = absf(float(wh[0]["at"].z) - float(wh[2]["at"].z))
		track = 0.72
		stiff = 0.6
		return
	for q in [[Vector3(hw * 1.86, top * 0.36, hl * 1.80), Vector3(0, top * 0.44, off)], [Vector3(hw * 1.80, top * 0.20, hl * 1.94), Vector3(0, top * 0.46, off)], [Vector3(hw * 1.45, top * 0.40, hl * 1.05), Vector3(0, top * 0.78, off - 0.25)]]:
		var cs := CollisionShape3D.new()
		var cv := ConvexPolygonShape3D.new()
		cv.points = _bevel(q[0], 0.14)
		cs.shape = cv
		cs.position = q[1]
		add_child(cs)
	var zs: Array = []
	for w in model.get_meta("wheels"):
		var p: Vector3 = w[0].position
		zs.append(p.z)
		var r: float = model.get_meta("r")
		wh.append({"at": Vector3(p.x, 0, p.z), "r": r, "x": 0.0, "xv": 0.0, "spin": 0.0, "w": 0.0, "slip": 0.0, "on": false, "p": Vector3.ZERO, "n": Vector3.UP, "load": mass * 9.8 / 4.0, "node": w[0], "pivot": w[1], "front": p.z > 0.0, "y": r, "last": Vector3.INF, "x0": p.x})
	base = zs.max() - zs.min()
	track = absf(wh[0]["x0"]) * 2.0
	hull_y = model.get_meta("hull").position.y


static func _bevel(z: Vector3, b: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	var h: Vector3 = z / 2.0
	var e: float = minf(b, h.y * 0.6)
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for q in [-1.0, 1.0]:
				o.append(Vector3(x * (h.x - e), y * h.y, q * (h.z - e)))
				o.append(Vector3(x * h.x, y * (h.y - e), q * (h.z - e)))
				o.append(Vector3(x * (h.x - e), y * (h.y - e), q * h.z))
	return o


# ارتفاع مركز التاير: نفحص ثلاث نقاط من قوسه حتى يصعد الحافة وهو يدور مو يقفز
func _probe(sp: PhysicsDirectSpaceState3D, q: Dictionary, up: Vector3, f: Vector3, top: Vector3, reach: float) -> bool:
	var best: float = -INF
	var r: float = q["r"]
	for k in [0.0, 0.62, -0.62]:
		var o: Vector3 = top + f * k * r
		var ry := PhysicsRayQueryParameters3D.create(o, o - up * (reach + r), 1, [get_rid()])
		var h: Dictionary = sp.intersect_ray(ry)
		if h.is_empty() or h["normal"].dot(up) < 0.35:
			continue
		var y: float = -(o - h["position"]).dot(up) + r * sqrt(1.0 - k * k)
		if y > best:
			best = y
			q["p"] = h["position"] if k == 0.0 else top + up * (y - r)
			q["n"] = h["normal"] if k == 0.0 else up
	q["cy"] = best
	return best > -INF


# الواگفة ما تاكل من شغل الجهاز: تتجمد لحد ما تقرب منها سيارة أو تركبها
var calm_t: float = 0.0
# إشارة (-1 يسار، 1 يمين)، رباعي، محرك طافي، ومضة القفل، والمقعد الي گاعد بي السايق (-1 مكانه)
var sig: int = 0
var haz: bool = false
var dead: bool = false
var wave: float = 0.0
var blink_t: float = 0.0
var blink: bool = false
var at_seat: int = -1
var pd: float = 0.0


func wake() -> void:
	calm_t = 0.0
	if freeze:
		freeze = false


func _physics_process(dt: float) -> void:
	if freeze:
		return
	calm_t = calm_t + dt if not on and linear_velocity.length() < 0.06 and angular_velocity.length() < 0.06 else 0.0
	if calm_t > 1.5:
		freeze = true
		return
	var b: Basis = global_transform.basis
	var up: Vector3 = b.y
	var fwd: Vector3 = b.z
	var rt: Vector3 = -b.x
	var com: Vector3 = global_transform * center_of_mass
	v = linear_velocity.dot(fwd)
	side_v = linear_velocity.dot(rt)
	# تغير السرعة المفاجئ = دعمة
	var dv: float = (linear_velocity - last_v).length()
	if dv > 3.0:
		pre_v = last_v
	last_v = linear_velocity
	if get_contact_count() > 0 and dv > 0.25:
		hit = maxf(hit, dv)
	# الستيرن: أسرع بالبطيء وأضيق بالسريع، ويعدل شوي إذا المؤخرة طلعت
	# السيارة: زاوية التاير تنحسب من السرعة حتى تلف بأقوى لفة تتحملها المسكة، لا أقل ولا تزحلق گدام
	var lim: float = lerpf(0.62, 0.105, smoothstep(2.0, 36.0, absf(v)))
	if not two:
		lim = minf(0.66, atan(base * 17.0 / maxf(v * v, 4.0)) + 0.115)
	else:
		# الماطور: ما يلف أكثر من مسكة تايراته، فما ينزلق ولا يوگف باللفة
		lim = minf(0.60, atan(base * 9.0 / maxf(v * v, 4.0)) + 0.035)
	var slip: float = atan2(side_v, maxf(absf(v), 4.0)) if v > 3.0 else 0.0
	var goal: float = clampf(steer_in * lim + slip * 0.55, -0.62, 0.62)
	var rate: float = (2.6 if two else 3.4) if absf(goal) > absf(steer) else (4.2 if two else 5.0)
	steer = move_toward(steer, goal, rate * dt * lerpf(1.0, 0.55, smoothstep(5.0, 30.0, absf(v))))
	var sp: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var nw: float = maxf(4.0, wh.size())
	var m4: float = mass / nw
	var ks: float = m4 * 82.0
	var cs: float = 2.0 * 0.30 * sqrt(ks * m4)
	var sag: float = 9.8 / 82.0
	var travel: float = 0.18
	var tot: float = 0.0
	var g: float = gas * tired if on and not dead else 0.0
	var br: float = brake if on else (0.35 if absf(v) < 1.0 else 0.15)
	# بريك وأنت راجع أو غاز وأنت بالعكس
	var want: float = 0.0
	if g > 0.02:
		if v < -0.8:
			br = maxf(br, g)
		else:
			var top_v: float = vmax if not crawl else 2.6
			want = minf(push, power / maxf(absf(v), 3.0)) * g * (1.0 - smoothstep(top_v * 0.93, top_v * 1.01, v))
			if crawl:
				want = minf(want, mass * 1.5)
			if not two:
				# الستيرن للأخير وية الغاز: السرعة تثبت تقريباً وما تكبر اللفة
				want *= 1.0 - 0.72 * steer_in * steer_in * smoothstep(7.0, 14.0, v)
	elif br > 0.02 and on and not dead and v < 0.8 and brake > 0.02:
		want = -minf(4600.0, power * 0.3 / maxf(absf(v), 3.0)) * brake * (1.0 - smoothstep(9.0, 12.0, -v))
		br = 0.0
	var idle: bool = g < 0.02 and br < 0.02 and want == 0.0
	var ground: int = 0
	skid = 0.0
	wheelspin = 0.0
	# شگد اللفة تاكل من السرعة
	var scrub: float = 0.0
	var go: Vector3 = linear_velocity - up * linear_velocity.dot(up)
	go = go.normalized() if go.length() > 1.5 else Vector3.ZERO
	for q in wh:
		var top: Vector3 = global_transform * (q["at"] + Vector3(0, q["r"] + travel, 0))
		var lat_f: Vector3 = fwd
		var was: float = q["x"]
		q["on"] = _probe(sp, q, up, lat_f, top, travel * 2.0 + 0.02)
		if q["on"]:
			# شگد انضغط: صفر بوگفة السيارة العادية
			q["x"] = clampf(q["cy"] + travel, -travel, travel + 0.05)
			ground += 1
		else:
			q["x"] = move_toward(was, -travel, dt * 3.0)
		q["xv"] = clampf((q["x"] - was) / dt, -6.0, 6.0) if q["on"] else 0.0
	# موازن الميلان بين اليمين واليسار
	for q in wh:
		if not q["on"]:
			q["load"] = 0.0
			continue
		var mate: Dictionary = q
		for o in wh:
			if o["front"] == q["front"] and o != q and signf(o["x0"]) != signf(q["x0"]):
				mate = o
		var f: float = ks * (q["x"] + sag) + cs * q["xv"] * (1.0 if q["xv"] < 0.0 else 0.8) + ks * stiff * (q["x"] - mate["x"])
		if q["x"] > travel * 0.72:
			f += ks * 6.0 * (q["x"] - travel * 0.72)
		q["load"] = clampf(f, 0.0, m4 * 9.8 * 5.0)
		apply_force(up * q["load"], q["p"] - global_position)
		tot += q["load"]
	for q in wh:
		var r: float = q["r"]
		if not q["on"]:
			q["w"] = move_toward(q["w"], 60.0 if want > 0.0 and not q["front"] else 0.0, dt * 30.0)
			q["spin"] += q["w"] * dt
			q["slip"] = 0.0
			continue
		var n: Vector3 = q["n"]
		var d: Vector3 = fwd.rotated(up, -steer) if q["front"] else fwd
		d = (d - n * d.dot(n)).normalized()
		var s: Vector3 = d.cross(n)
		var arm: Vector3 = q["p"] - global_position
		var pv: Vector3 = linear_velocity + angular_velocity.cross(q["p"] - com)
		var vl: float = pv.dot(d)
		var vs: float = pv.dot(s)
		var fz: float = q["load"]
		var grip: float = mu * fz * (1.0 if q["front"] else (1.10 if not hand and not two else 1.03))
		# البريك مسكته أقوى من مسكة اللفة: من 138 للصفر بثانيتين ونص
		var hold: float = grip * (1.75 if not two else 1.0)
		# الطولي: دفع رباعي يميل لورا، والبريك أقوى گدام بس ورا يقفل أول لأنه يخف
		var fx: float = want * (0.18 if q["front"] else 0.32) * 4.0 / nw
		var lock: bool = false
		if br > 0.02:
			var bf: float = br * stop_k * (mass * 20.5 * (0.33 if q["front"] else 0.17) if not two else mass * 11.4 * (0.29 if q["front"] else 0.21))
			fx -= clampf(vl / 0.5, -1.0, 1.0) * minf(bf, absf(vl) * m4 / dt * 0.6)
			lock = bf > hold * 0.97 and absf(vl) > 1.5 and not q["front"]
		if hand and not q["front"] and on:
			fx = -clampf(vl / 0.5, -1.0, 1.0) * minf(grip * 0.92, absf(vl) * m4 / dt * 0.5)
			lock = absf(vl) > 1.0
		if idle:
			fx -= vl * m4 * (0.012 if absf(vl) > 1.0 or on else 6.0)
		var over: float = absf(fx) / maxf(grip, 1.0)
		var spinup: bool = want != 0.0 and over > 1.0
		fx = clampf(fx, -hold, hold) if br > 0.02 and not hand else clampf(fx, -grip, grip)
		# الجانبي: يزيد ويه زاوية الانزلاق لحد 8 درجات وبعدها يخف شوي
		var peak: float = 0.135 if q["front"] else 0.125
		var a: float = absf(vs) / maxf(absf(vl), 2.2) / peak
		var cur: float = sin(minf(a, 1.0) * PI / 2.0) if a <= 1.0 else maxf(0.80, 1.0 - (a - 1.0) * 0.07)
		var room: float = sqrt(maxf(0.0, 1.0 - pow(minf(absf(fx) / maxf(grip, 1.0), 1.0), 2.0)))
		# نظام ثبات: حتى والبريك قافل يبقى شوية مسكة جانبية
		room = maxf(room, 0.62 if not hand or q["front"] else 0.34)
		# مسكة اللفة أقوى من مسكة الدفع: يدخل الشارع بدون هاند بريك
		var side: float = grip * (1.0 if two else (1.62 if not hand or q["front"] else 1.05))
		var fy: float = -signf(vs) * minf(side * cur * room, absf(vs) * m4 / dt * 0.45)
		# القوة ترتفع شوي فوگ الگاع: ميلان واضح بدون انقلاب بالشارع العادي
		# قوة اللفة تنحط قريب من مركز الثقل حتى ما تنقلب السيارة العالية
		apply_force(d * fx, arm + up * -0.02)
		apply_force(s * fy, arm + up * (-0.02 if two else maxf(0.0, up.dot(com - Vector3(q["p"])) * 0.62)))
		scrub -= (s * fy).dot(go)
		var free_w: float = vl / r
		if lock:
			q["w"] = move_toward(q["w"], free_w * 0.05, dt * 220.0)
		elif spinup:
			q["w"] = move_toward(q["w"], free_w + signf(want) * minf(26.0, 10.0 * over), dt * 90.0)
		else:
			q["w"] = lerpf(q["w"], free_w, minf(1.0, dt * 18.0))
		q["spin"] = fposmod(q["spin"] + q["w"] * dt, TAU)
		var sl: float = absf(q["w"] * r - vl) * 0.8 + maxf(0.0, absf(vs) - (1.8 if two else maxf(1.8, absf(vl) * 0.21))) * 1.1 * smoothstep(5.0, 10.0, absf(v))
		q["slip"] = sl
		skid = maxf(skid, sl)
		if spinup:
			wheelspin = maxf(wheelspin, over)
	# اللفة وحدها ما تبطّي السيارة: السرعة تنزل بس من البريك أو الهاند بريك أو الزحلقة
	if scrub > 0.0 and not hand and br < 0.02 and on and v > 1.5:
		apply_central_force(go * scrub * 0.94 * (1.0 - smoothstep(0.20, 0.45, absf(slip))))
	# هوا ومقاومة، وضغط خفيف لجوّه بالسرعة
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.48 - fwd * v * 14.0 * (1.0 if ground > 0 else 0.0))
	if ground > 1:
		apply_central_force(-up * v * v * 0.9)
	# بالهوا: يعدل نفسه شوي حتى ينزل على تايراته
	if ground == 0:
		apply_torque(-angular_velocity * mass * 0.35 + up.cross(Vector3.UP) * mass * 2.2)
	if two:
		_balance(dt, ground)
	flat_t = flat_t + dt if up.y < 0.3 and linear_velocity.length() < 1.5 else 0.0
	if flat_t > 2.5:
		flip()
	_marks()


# توازن الماطور: ما ينقلب على جنبه ولا يرفع گدامه. الميلان باللفة شكل بس، والطلعة والنزلة من تايراته
func _balance(dt: float, ground: int) -> void:
	var f := Vector3.ZERO
	var b := Vector3.ZERO
	var nf: float = 0.0
	var nb: float = 0.0
	for q in wh:
		if q["on"]:
			if q["front"]:
				f += Vector3(q["p"])
				nf += 1.0
			else:
				b += Vector3(q["p"])
				nb += 1.0
	var fwd: Vector3 = global_transform.basis.z
	var z: Vector3 = (fwd * Vector3(1, 0, 1))
	if z.length() < 0.2:
		z = global_transform.basis.y * Vector3(-1, 0, -1)
	z = z.normalized()
	if nf > 0.0 and nb > 0.0:
		var s: Vector3 = f / nf - b / nb
		z = (z + Vector3.UP * clampf(s.y / maxf((s * Vector3(1, 0, 1)).length(), 0.3), -0.7, 0.7)).normalized()
	elif ground == 0:
		# بالهوا يبقى على اتجاه طيرانه شوية
		z = (z + Vector3.UP * clampf(linear_velocity.y * 0.03, -0.35, 0.25)).normalized()
	var n: Vector3 = z.cross(Vector3.UP.cross(z)).normalized()
	var up: Vector3 = global_transform.basis.y
	var ax: Vector3 = up.cross(n)
	if up.dot(n) < 0.0:
		ax = ax.normalized() if ax.length() > 0.01 else fwd
	var yaw: Vector3 = up * angular_velocity.dot(up)
	var w: Vector3 = angular_velocity - yaw
	yaw = yaw.limit_length(3.2)
	angular_velocity = yaw + w.lerp(ax * (9.0 if ground > 0 else 5.0), minf(1.0, dt * 18.0))


func flip() -> void:
	flat_t = 0.0
	var h: float = atan2(global_transform.basis.z.x, global_transform.basis.z.z)
	global_transform = Transform3D(Basis(Vector3.UP, h), global_position + Vector3(0, 0.8, 0))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


# آثار التايرات على الأسفلت، ودخان خفيف
func _marks() -> void:
	for i in wh.size():
		var q: Dictionary = wh[i]
		var strong: bool = q["on"] and q["slip"] > 2.6
		if q["on"] and q["slip"] > 4.2 and puffs.is_valid():
			puffs.call(q["p"], linear_velocity, q["slip"])
		if not strong:
			q["last"] = Vector3.INF
			continue
		var p: Vector3 = q["p"] + Vector3(q["n"]) * 0.014
		if q["last"] == Vector3.INF or p.distance_to(q["last"]) > 2.0:
			q["last"] = p
			continue
		var l: Vector3 = p - Vector3(q["last"])
		if l.length() < 0.22:
			continue
		var x: Vector3 = Vector3(q["n"]).cross(l).normalized() * (0.23 if not two else 0.12)
		marks.set_instance_transform(mark_i, Transform3D(Basis(x, q["n"], l * 1.02), (p + Vector3(q["last"])) * 0.5))
		marks.set_instance_color(mark_i, Color(0.02, 0.02, 0.022, clampf(q["slip"] / 9.0, 0.25, 0.80)))
		mark_i = (mark_i + 1) % MARKS
		q["last"] = p


func _process(dt: float) -> void:
	if model == null:
		return
	# التايرات تصعد وتنزل وحدها، والبدي يميل ويه الجسم الحقيقي
	if two:
		var su2: float = 0.0
		for q in wh:
			su2 += float(q["x"]) / 4.0
			q["pivot"].rotation.x = q["spin"]
		hull_n.position.y = lerpf(hull_n.position.y, su2, minf(1.0, dt * 30.0))
		# الميلان حسب السرعة والاستدارة، والواگف على جنبه يتكي على رجله
		var a2: float = clampf(atan(v * v * tan(steer) / maxf(base, 0.8) / 9.8), -0.72, 0.72)
		if not on and absf(v) < 0.5:
			a2 = -0.13
		lean = lerpf(lean, a2, minf(1.0, dt * 6.0))
		model.rotation.z = lean
		if model.has_meta("fork"):
			var fk: Array = model.get_meta("fork")
			fk[0].quaternion = fk[1] * Quaternion(Vector3.UP, -steer * 0.8)
			if at_seat < 0:
				Cars.bars(model)
		if on and bool(model.get_meta("pedal", false)):
			# رجليه تلف ويه الدواسات
			var rd: Node3D = model.get_meta("driver")
			pd = fposmod(pd + clampf(v, -2.0, 9.0) * dt * 1.25 * (1.0 if gas > 0.02 else 0.0), TAU)
			for i in 2:
				var a4: float = pd + PI * i
				rd.pegs[i] = Vector3(0.10 if i == 0 else -0.10, 0.36 + cos(a4) * 0.15, 0.02 + sin(a4) * 0.15) - rd.position
	for q in wh:
		if two:
			break
		var y: float = q["r"] + q["x"]
		q["y"] = lerpf(q["y"], y, minf(1.0, dt * 40.0))
		q["node"].position.y = q["y"]
		q["pivot"].rotation.x = q["spin"]
		q["node"].rotation.y = -steer if q["front"] else 0.0
	if model.has_meta("sw"):
		var sw: Array = model.get_meta("sw")
		sw[0].quaternion = sw[1] * Quaternion(Vector3.BACK, steer * 2.4)
	var man: Node3D = model.get_meta("driver")
	man.visible = on
	_signs(dt)
	if at_seat >= 0:
		pass
	elif on and two:
		man.turn = steer * 0.8
	elif on:
		man.turn = steer * 1.6
		var c: Vector3 = ((man.get_meta("h")[0] + man.get_meta("h")[1]) * 0.5 - man.position) / man.scale.x
		var a: float = steer * 2.4
		for i in 2:
			var s: float = 0.16 if i == 0 else -0.16
			man.grips[i] = c + Vector3(cos(a) * s, -sin(a) * s, 0)
	Cars.lights(model, lamp, 1.0 if on and (brake > 0.05 and v > -0.5 or hand) else 0.0)
	Cars.door_step(model, dt)
	if sh != null:
		var f: Vector3 = global_transform.basis.z
		var at: Vector3 = global_position
		var gy: float = INF
		var cnt: float = 0.0
		var su: float = 0.0
		for q in wh:
			if q["on"]:
				su += Vector3(q["p"]).y
				cnt += 1.0
		gy = su / cnt if cnt > 0.0 else 0.0
		sh.visible = cnt > (2.0 if not two else 1.0)
		sh.global_transform = Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)).scaled(Vector3(0.88, 1, 0.94)), Vector3(at.x, gy + 0.018, at.z))


func _signs(dt: float) -> void:
	wave = maxf(0.0, wave - dt)
	var l: bool = sig < 0 or haz or wave > 0.0
	var r: bool = sig > 0 or haz or wave > 0.0
	blink_t = blink_t + dt if l or r else 0.0
	blink = (l or r) and fposmod(blink_t, 0.46 if wave > 0.0 else 0.72) < (0.25 if wave > 0.0 else 0.38)
	Cars.turns(model, 1.0 if l and blink else 0.0, 1.0 if r and blink else 0.0)


func kmh() -> int:
	return int(roundf(absf(v) * 3.6))
