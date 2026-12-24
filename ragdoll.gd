extends RefCounted
# الوگعة الفيزيائية: الجسم 15 نقطة مربوطة بطول العظام، ينرمي ويه الضربة ويطيح وحده.
# النقاط ما تدخل بالگاع ولا بالحايط ولا ببعضها، وبعدها يلم نفسه ويگوم.
# الحساب كله بلحظة الوگعة بس، وأخف من محرك فيزياء كامل

const G := 9.8
const H := 1.0 / 90.0
# 0 حوض، 1 صدر، 2 راس، 3-5 إيد يسار، 6-8 إيد يمين، 9-11 رجل يسار، 12-14 رجل يمين
const R := [0.13, 0.13, 0.115, 0.09, 0.055, 0.05, 0.09, 0.055, 0.05, 0.10, 0.075, 0.07, 0.10, 0.075, 0.07]
const BODY := [0, 1, 3, 6, 9, 12]
const ARM_L := 7
const LEG_L := 10
const ARM_R := 15
const LEG_R := 18

var p := PackedVector3Array()
var o := PackedVector3Array()
var links: Array = []
# مسافة ما ينزلون عنها: [أ، ب، المسافة]
var gaps: Array = []
var base := Vector3.ZERO
var wall: Callable = Callable()
var acc: float = 0.0
var tm: float = 0.0
var still: float = 0.0
# الگومة: 0 نايم، 1 واگف
var up: float = -1.0
var on_back: bool = true
var frame0: Basis
var knock: bool = false
var fl := PackedFloat32Array()
var fn: int = 0
static var ground: Callable = Callable()


# man: الشخص، push: سرعة الضربة بالعالم
func start(man: Node3D, push: Vector3, w: Callable) -> void:
	var sk: Skeleton3D = man.sk
	var gt: Transform3D = man.global_transform * sk.transform
	base = man.global_position
	wall = w
	knock = push.length() > 1.0
	fl.resize(15)
	for b in [0, 3, 5, ARM_L, ARM_L + 1, ARM_L + 2, ARM_R, ARM_R + 1, ARM_R + 2, LEG_L, LEG_L + 1, LEG_L + 2, LEG_R, LEG_R + 1, LEG_R + 2]:
		p.append(gt * sk.get_bone_global_pose(b).origin - base)
	p[2] += (p[2] - p[1]).normalized() * 0.10
	var side: Vector3 = Vector3(push.z, 0, -push.x).normalized()
	for i in p.size():
		var k: float = clampf(p[i].y / 1.6, 0.0, 1.0)
		var v: Vector3
		if knock:
			# السيارة تضرب من جوّه: الرجلين تنسحب أول والراس يتأخر
			v = push * lerpf(1.05, 0.45, k) + Vector3.UP * lerpf(0.9, 1.7, k) * minf(1.0, push.length() / 5.0)
			v += side * (0.25 if i in [3, 4, 5, 9, 10, 11] else -0.25)
		else:
			# إغماء: ركبه ترتخي ويميل
			v = push * k * k
			if i == 10 or i == 13:
				v += gt.basis.z.normalized() * 1.6
		o.append(p[i] - v * H)
	for a in BODY.size():
		for b in range(a + 1, BODY.size()):
			_link(BODY[a], BODY[b])
	for q in [[1, 2], [2, 3], [2, 6], [3, 4], [4, 5], [6, 7], [7, 8], [9, 10], [10, 11], [12, 13], [13, 14]]:
		_link(q[0], q[1])
	# الأطراف ما تنطوي بالكامل وما تدخل ببعض
	gaps = [[3, 5, 0.24], [6, 8, 0.24], [9, 11, 0.42], [12, 14, 0.42], [10, 13, 0.17], [11, 14, 0.16], [10, 14, 0.15], [11, 13, 0.15],
		[2, 5, 0.20], [2, 8, 0.20], [5, 8, 0.12], [4, 7, 0.24], [2, 10, 0.40], [2, 13, 0.40], [2, 0, 0.55], [5, 10, 0.13], [8, 13, 0.13], [5, 13, 0.13], [8, 10, 0.13]]


func _link(a: int, b: int) -> void:
	links.append([a, b, p[a].distance_to(p[b])])


func step(dt: float) -> void:
	tm += dt
	acc = minf(acc + dt, 0.12)
	while acc >= H:
		acc -= H
		_sub()


func _sub() -> void:
	var g := Vector3(0, -G * H * H, 0)
	fn += 1
	if ground.is_valid() and fn % 9 == 1:
		for i in p.size():
			fl[i] = clampf(float(ground.call(Vector2(p[i].x + base.x, p[i].z + base.z), base.y + 0.6)) - base.y, -6.0, 0.5)
	var mv: float = 0.0
	for i in p.size():
		var v: Vector3 = (p[i] - o[i]) * 0.997
		# سقف للسرعة حتى ما يطفر شي
		if v.length() > 9.0 * H:
			v = v.normalized() * 9.0 * H
		o[i] = p[i]
		p[i] += v + g
	for it in 5:
		for l in links:
			var d: Vector3 = p[l[1]] - p[l[0]]
			var n: float = maxf(d.length(), 0.0001)
			var c: Vector3 = d * (0.5 * (n - l[2]) / n)
			p[l[0]] += c
			p[l[1]] -= c
		for l in gaps:
			var d: Vector3 = p[l[1]] - p[l[0]]
			var n: float = maxf(d.length(), 0.0001)
			if n < l[2]:
				var c: Vector3 = d * (0.5 * (n - l[2]) / n)
				p[l[0]] += c
				p[l[1]] -= c
		var fw: Vector3 = _fwd()
		# الركبة تنطوي لورا والعكس لا، والكوع بالعكس
		for q in [[9, 10, 11, 1.0], [12, 13, 14, 1.0], [3, 4, 5, -1.0], [6, 7, 8, -1.0]]:
			var mid: Vector3 = (p[q[0]] + p[q[2]]) * 0.5
			var k: float = (p[q[1]] - mid).dot(fw) * q[3]
			if k < 0.015:
				p[q[1]] += fw * (0.015 - k) * 0.6 * q[3]
				p[q[2]] -= fw * (0.015 - k) * 0.3 * q[3]
		if it == 0:
			_relax()
		# الأطراف برّه الجذع
		for i in [4, 5, 7, 8, 10, 13]:
			_out(i, 0.175 if i < 9 else 0.15)
		for i in p.size():
			if p[i].y < R[i] + fl[i]:
				p[i].y = R[i] + fl[i]
	for i in p.size():
		if p[i].y <= R[i] + fl[i] + 0.004:
			# احتكاك الگاع، وبدون نطة
			var s: Vector3 = p[i] - o[i]
			o[i] = Vector3(p[i].x - s.x * 0.90, p[i].y - minf(0.0, s.y) * 0.0, p[i].z - s.z * 0.90)
		mv = maxf(mv, (p[i] - o[i]).length() / H)
	if wall.is_valid():
		for i in [0, 2, 11, 14]:
			var q: Vector3 = wall.call(p[i].x + base.x, p[i].z + base.z, 0.16, 1)
			if q.x != 0.0 or q.y != 0.0:
				var out := Vector3(q.x, 0, q.y)
				for j in p.size():
					p[j] += out * 0.5
					o[j] += out * 0.5
				p[i] += out * 0.5
				o[i] = p[i] - (p[i] - o[i]) * 0.3
	still = still + H if mv < 0.35 else 0.0


# من ينطرح عالگاع العضلات ترتخي: الرجلين تنمد والركب تنزل، وما يبقى نايم ورجليه مرفوعة
func _relax() -> void:
	var lie: float = clampf((0.52 - (p[0].y - fl[0])) * 5.0, 0.0, 1.0) * clampf((0.60 - (p[1].y - fl[1])) * 4.0, 0.0, 1.0)
	if lie <= 0.0:
		return
	var d: Vector3 = p[0] - p[1]
	d.y = 0.0
	if d.length() < 0.1:
		return
	d = d.normalized()
	var s := Vector3(-d.z, 0, d.x)
	if s.dot(p[9] - p[12]) < 0.0:
		s = -s
	for q in [[9, 10, 11, 1.0, 0.10, 0.985], [12, 13, 14, -1.0, 0.17, 0.955]]:
		var l1: float = p[q[0]].distance_to(p[q[1]])
		var l2: float = p[q[1]].distance_to(p[q[2]])
		var k: Vector3 = p[q[0]] + (d + s * float(q[3]) * float(q[4])).normalized() * l1
		k.y = R[q[1]] + fl[q[1]] + 0.01
		var a: Vector3 = p[q[0]] + (d + s * float(q[3]) * float(q[4])).normalized() * (l1 + l2) * float(q[5])
		a.y = R[q[2]] + fl[q[2]]
		for e in [[q[1], k, 0.050], [q[2], a, 0.062]]:
			var m: Vector3 = (Vector3(e[1]) - p[e[0]]) * float(e[2]) * lie
			p[e[0]] += m
			# بدون ما تنضاف سرعة: يرتخي مو يرفس
			o[e[0]] += m
	# الإيدين تطيح يم الجسم، مو معلگة بالهوا
	for q in [[4, 1.0], [5, 1.0], [7, -1.0], [8, -1.0]]:
		var h: float = p[q[0]].y - R[q[0]] - fl[q[0]]
		if h > 0.10:
			var m := Vector3(0, -h * 0.05, 0) + s * float(q[1]) * 0.004
			p[q[0]] += m * lie
			o[q[0]] += m * lie


# يدفع النقطة برّه أسطوانة الجذع
func _out(i: int, r: float) -> void:
	var a: Vector3 = p[0]
	var ab: Vector3 = p[1] - a
	var t: float = clampf((p[i] - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.12 if i >= 9 else 0.0, 1.0)
	var c: Vector3 = a + ab * t
	var d: Vector3 = p[i] - c
	var n: float = d.length()
	if n < r and n > 0.0001:
		var m: Vector3 = d * ((r - n) / n)
		p[i] += m * 0.7
		p[0] -= m * 0.15
		p[1] -= m * 0.15


func _up() -> Vector3:
	return ((p[3] + p[6]) - (p[9] + p[12])).normalized()


# گدام الصدر
func _fwd() -> Vector3:
	return ((p[3] + p[9]) - (p[6] + p[12])).cross(_up()).normalized()


func _basis() -> Basis:
	var u: Vector3 = _up()
	var f: Vector3 = _fwd()
	return Basis(u.cross(f).normalized(), u, f)


# وين يوگف ولوين يباوع: [مكان بالعالم، زاوية]. دايماً ينقلب على بطنه وراسه لگدام
func rise() -> Array:
	up = 0.0
	var u: Vector3 = _up()
	var f: Vector3 = _fwd()
	on_back = f.y > 0.0
	var d: Vector3 = u
	d.y = 0.0
	if d.length() < 0.2:
		d = Vector3(f.x, 0, f.z)
	var at: Vector3 = base + p[0]
	return [Vector2(at.x, at.z), atan2(d.x, d.z)]


# يحط الجسم على النقاط. k شكد الوگعة ماخذة من الحركة العادية
func apply(man: Node3D) -> void:
	var sk: Skeleton3D = man.sk
	var inv: Transform3D = man.global_transform.affine_inverse()
	var b0: Array = []
	var k: float = 1.0
	if up >= 0.0:
		k = 1.0 - smoothstep(0.0, 1.0, up)
		for i in sk.get_bone_count():
			b0.append(sk.get_bone_pose_rotation(i))
	var stand: Vector3 = sk.position + sk.get_bone_pose_position(0)
	var q := PackedVector3Array()
	for v in p:
		q.append(inv * (v + base))
	var bs: Basis = inv.basis.orthonormalized() * _basis()
	sk.position = Vector3.ZERO
	sk.set_bone_pose_position(0, q[0])
	sk.set_bone_pose_rotation(0, bs.get_rotation_quaternion())
	for i in [1, 2, 3, 4, 5, ARM_L - 1, ARM_R - 1]:
		sk.set_bone_pose_rotation(i, Quaternion.IDENTITY)
	# الراس يميل ويه نقطته
	var hd: Vector3 = (bs.transposed() * (q[2] - q[1])).normalized()
	var rot := Quaternion(Vector3.UP, hd) if hd.y > -0.9 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(4, Quaternion.IDENTITY.slerp(rot, 0.5))
	sk.set_bone_pose_rotation(5, Quaternion.IDENTITY.slerp(rot, 0.5))
	var fw: Vector3 = bs.z
	for a in [[ARM_L, 3, -1.0, false], [ARM_R, 6, -1.0, false], [LEG_L, 9, 1.0, true], [LEG_R, 12, 1.0, true]]:
		var i: int = a[1]
		var mid: Vector3 = (q[i] + q[i + 2]) * 0.5
		var pl: Vector3 = q[i + 1] - mid
		if pl.length() < 0.03:
			pl = fw * a[2]
		man._ik(a[0], q[i + 2], mid + pl.normalized() * 3.0, 1.0, a[3])
		sk.set_bone_pose_rotation(a[0] + 2, Quaternion(Vector3.RIGHT, 0.45) if a[3] else Quaternion.IDENTITY)
	if up < 0.0:
		return
	# الگومة: ينقلب على بطنه، يرفع حوضه وإيديه ورجليه على الگاع، يقرفص، ويعدل جسمه
	var ps: Array = [_snap(sk)]
	if on_back:
		ps.append(_pose(man, "side"))
	ps.append(_pose(man, "prone"))
	ps.append(_pose(man, "bear"))
	ps.append(_pose(man, "squat"))
	ps.append([b0, stand])
	var ts: Array = [0.0, 0.17, 0.32, 0.56, 0.76, 1.0] if on_back else [0.0, 0.18, 0.46, 0.70, 1.0]
	var n: int = 0
	while n < ts.size() - 2 and up > ts[n + 1]:
		n += 1
	var e: float = smoothstep(0.0, 1.0, clampf((up - ts[n]) / (ts[n + 1] - ts[n]), 0.0, 1.0))
	for i in sk.get_bone_count():
		sk.set_bone_pose_rotation(i, ps[n][0][i].slerp(ps[n + 1][0][i], e))
	sk.set_bone_pose_position(0, ps[n][1].lerp(ps[n + 1][1], e))
	var a2: float = smoothstep(0.76, 1.0, up)
	# ولا عظم ينزل جوّه الگاع بنص الحركة
	var low: float = 0.0
	for i in [0, 3, 5, ARM_L + 1, ARM_L + 2, ARM_R + 1, ARM_R + 2, LEG_L + 1, LEG_L + 2, LEG_R + 1, LEG_R + 2]:
		low = maxf(low, (0.10 if i < 6 else 0.055) - sk.get_bone_global_pose(i).origin.y)
	sk.position.y = low * (1.0 - a2)


func _snap(sk: Skeleton3D) -> Array:
	var l: Array = []
	for i in sk.get_bone_count():
		l.append(sk.get_bone_pose_rotation(i))
	return [l, sk.get_bone_pose_position(0)]


# وضعيات الگومة بمكان الشخص (z لگدام)
func _pose(man: Node3D, k: String) -> Array:
	var sk: Skeleton3D = man.sk
	var flat := Quaternion(Vector3.RIGHT, PI / 2.0)
	var at := Vector3.ZERO
	var rot := Quaternion.IDENTITY
	var bend: float = 0.0
	match k:
		"side":
			at = Vector3(0, 0.20, 0)
			rot = Quaternion(Vector3.BACK, -PI / 2.0) * flat
		"prone":
			at = Vector3(0, 0.14, 0)
			rot = flat
		"bear":
			at = Vector3(0, 0.62, -0.12)
			rot = Quaternion(Vector3.RIGHT, 1.62)
			bend = 0.10
		"squat":
			at = Vector3(0, 0.50, -0.06)
			rot = Quaternion(Vector3.RIGHT, 0.55)
			bend = 0.16
	sk.set_bone_pose_position(0, at)
	sk.set_bone_pose_rotation(0, rot)
	for i in [1, 2, 3, 4, 5]:
		sk.set_bone_pose_rotation(i, Quaternion(Vector3.RIGHT, bend if i < 4 else (-0.35 if k == "prone" or k == "bear" else -0.12)))
	match k:
		"side":
			man._ik(LEG_L, Vector3(0.05, 0.12, -0.72), Vector3(1.0, 0.3, -0.2), 1.0, true)
			man._ik(LEG_R, Vector3(0.10, 0.28, -0.66), Vector3(1.2, 0.5, -0.1), 1.0, true)
			man._ik(ARM_L, Vector3(0.42, 0.08, 0.30), Vector3(0.6, -0.5, -0.4), 1.0, false)
			man._ik(ARM_R, Vector3(0.45, 0.10, 0.42), Vector3(0.6, 1.0, -0.4), 1.0, false)
		"prone":
			man._ik(LEG_L, Vector3(0.14, 0.09, -0.84), Vector3(0.3, -0.6, -0.4), 1.0, true)
			man._ik(LEG_R, Vector3(-0.16, 0.09, -0.82), Vector3(-0.3, -0.6, -0.4), 1.0, true)
			man._ik(ARM_L, Vector3(0.30, 0.05, 0.42), Vector3(0.8, 0.7, -0.2), 1.0, false)
			man._ik(ARM_R, Vector3(-0.30, 0.05, 0.42), Vector3(-0.8, 0.7, -0.2), 1.0, false)
		"bear":
			man._ik(LEG_L, Vector3(0.14, 0.09, -0.34), Vector3(0.3, 0.2, 1.2), 1.0, true)
			man._ik(LEG_R, Vector3(-0.14, 0.09, -0.20), Vector3(-0.3, 0.2, 1.2), 1.0, true)
			man._ik(ARM_L, Vector3(0.21, 0.05, 0.40), Vector3(0.9, 0.3, 0.1), 1.0, false)
			man._ik(ARM_R, Vector3(-0.21, 0.05, 0.40), Vector3(-0.9, 0.3, 0.1), 1.0, false)
		"squat":
			man._ik(LEG_L, Vector3(0.13, 0.09, 0.05), Vector3(0.45, 0.6, 1.6), 1.0, true)
			man._ik(LEG_R, Vector3(-0.13, 0.09, -0.10), Vector3(-0.45, 0.6, 1.6), 1.0, true)
			man._ik(ARM_L, Vector3(0.18, 0.46, 0.36), Vector3(0.9, 0.3, -0.6), 1.0, false)
			man._ik(ARM_R, Vector3(-0.22, 0.12, 0.34), Vector3(-1.1, 0.4, -0.6), 1.0, false)
	return _snap(sk)


# أعمق نقطة جوّه الگاع وأكبر تداخل ويه الجسم، للفحص
func bad() -> float:
	var w: float = 0.0
	for i in p.size():
		w = maxf(w, R[i] + fl[i] - p[i].y)
	for l in gaps:
		w = maxf(w, l[2] - p[l[0]].distance_to(p[l[1]]))
	return w
