extends RefCounted
# حساب الدعمات: المسافة بين صندوقين، وتبادل الزخم حسب الوزن ومكان الضربة

const Cars = preload("res://cars.gd")


# الفراغ بين سيارتين من فوگ (سالب = متداخلين)، والاتجاه من a إلى b
static func gap(a: Transform3D, ha: Vector2, b: Transform3D, hb: Vector2) -> Array:
	var d := Vector2(b.origin.x - a.origin.x, b.origin.z - a.origin.z)
	var ax := [Vector2(a.basis.x.x, a.basis.x.z).normalized(), Vector2(a.basis.z.x, a.basis.z.z).normalized()]
	var bx := [Vector2(b.basis.x.x, b.basis.x.z).normalized(), Vector2(b.basis.z.x, b.basis.z.z).normalized()]
	var best: float = -INF
	var n := Vector2(0, 1)
	for x in ax + bx:
		var p: float = d.dot(x)
		var r: float = 0.0
		for i in 2:
			r += absf(x.dot(ax[i])) * ha[i] + absf(x.dot(bx[i])) * hb[i]
		if absf(p) - r > best:
			best = absf(p) - r
			n = x if p >= 0.0 else -x
	return [best, Vector3(n.x, 0, n.y)]


static func half(kind: String) -> Vector2:
	var d: Dictionary = Cars.DATA[kind]
	return Vector2(float(d["w"]) * 0.95, float(d["l"]) * 0.97)


# نقطة التلامس: أقرب مكان من مركز كل وحدة للثانية
static func touch(a: Transform3D, ha: Vector2, b: Transform3D, hb: Vector2, y: float) -> Vector3:
	var pick := func(t: Transform3D, h: Vector2, to: Vector3) -> Vector3:
		var l: Vector3 = t.affine_inverse() * to
		return t * Vector3(clampf(l.x, -h.x, h.x), 0, clampf(l.z, -h.y, h.y))
	var p: Vector3 = (pick.call(a, ha, b.origin) + pick.call(b, hb, a.origin)) / 2.0
	p.y = a.origin.y + y
	return p


# الدفعة الي تاخذها c من جسم وزنه m2 وسرعته v2. n يطلع من الثاني إلى c
static func push(c: RigidBody3D, at: Vector3, n: Vector3, v2: Vector3, m2: float) -> float:
	var com: Vector3 = c.global_transform * c.center_of_mass
	var r: Vector3 = at - com
	var v: Vector3 = c.linear_velocity + c.angular_velocity.cross(r)
	var vn: float = (v - v2).dot(n)
	if vn >= -0.2:
		return 0.0
	var i: float = maxf(c.inertia.y, 1.0)
	var rn: float = r.cross(n).y
	var j: float = -1.15 * vn / (1.0 / c.mass + 1.0 / m2 + rn * rn / i * 1.6)
	c.apply_impulse(n * j, r)
	return -vn


# يحد الرفعة: نقل الوزن الحقيقي يميل السيارة شوية، والقلبة تجي من ضربة جانبية سريعة
static func settle(n: RigidBody3D) -> void:
	var v: Vector3 = n.linear_velocity
	var fast: float = smoothstep(20.0, 34.0, Vector2(v.x, v.z).length())
	v.y = minf(v.y, 0.7 + 2.2 * fast)
	n.linear_velocity = v
	var b: Basis = n.global_basis
	var w: Vector3 = n.angular_velocity * b
	w.x = clampf(w.x, -0.55 - 0.9 * fast, 0.55 + 0.9 * fast)
	w.z = clampf(w.z, -0.9 - 2.6 * fast, 0.9 + 2.6 * fast)
	n.angular_velocity = b * w


# سيارة زحمة ندعمت: تاير يزحف بالجنب ويفرمل على الطول
static func slide(n: RigidBody3D, hl: float, dt: float) -> void:
	var up: float = n.global_basis.y.y
	n.physics_material_override.friction = 0.06 if up > 0.6 else 0.5
	if up < 0.6 or n.get_contact_count() == 0:
		return
	var f: Vector3 = (n.global_basis.z * Vector3(1, 0, 1)).normalized()
	var s: Vector3 = f.cross(Vector3.UP)
	var com: Vector3 = n.global_transform * n.center_of_mass
	for k in [-1.0, 1.0]:
		var r: Vector3 = n.global_position + f * hl * 0.6 * k - com
		r.y = -n.center_of_mass.y * 0.55
		var v: Vector3 = n.linear_velocity + n.angular_velocity.cross(r)
		var m: float = n.mass / 2.0
		var a: Vector3 = -s * clampf(v.dot(s) / dt * 0.35, -7.4, 7.4) - f * clampf(v.dot(f) / dt * 0.35, -3.2, 3.2)
		n.apply_force(a * m, r)
