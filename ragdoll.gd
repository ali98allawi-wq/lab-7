extends RefCounted
# الوگعة الفيزيائية: الجسم 15 نقطة مربوطة بطول العظام، ينرمي ويه الضربة ويطيح وحده.
# النقاط ما تدخل بالگاع ولا بالحايط ولا ببعضها، وبعدها يلم نفسه ويگوم.
# الحساب كله بلحظة الوگعة بس، وأخف من محرك فيزياء كامل

const G := 9.8
const H := 1.0 / 90.0
# 0 حوض، 1 صدر، 2 راس، 3-5 إيد يسار، 6-8 إيد يمين، 9-11 رجل يسار، 12-14 رجل يمين
const R := [0.145, 0.15, 0.13, 0.09, 0.055, 0.05, 0.09, 0.055, 0.05, 0.10, 0.075, 0.07, 0.10, 0.075, 0.07]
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
var flip: bool = false
var frame0: Basis
var knock: bool = false
var fl := PackedFloat32Array()
var fn: int = 0
static var ground: Callable = Callable()
# مكان الناس الواگفين، حتى ما يطيح جوّاهم
static var folk: Callable = Callable()
var men: Array = []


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
	gaps = [[3, 5, 0.24], [6, 8, 0.24], [9, 11, 0.42], [12, 14, 0.42], [10, 13, 0.20], [11, 14, 0.21], [10, 14, 0.18], [11, 13, 0.18],
		[2, 5, 0.25], [2, 8, 0.25], [2, 4, 0.23], [2, 7, 0.23], [5, 8, 0.12], [4, 7, 0.24], [2, 10, 0.40], [2, 13, 0.40], [2, 0, 0.55], [5, 10, 0.13], [8, 13, 0.13], [5, 13, 0.13], [8, 10, 0.13]]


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
	if folk.is_valid():
		if fn % 18 == 1:
			men = folk.call(base)
		for m in men:
			var mx: float = float(m[0]) - base.x
			var mz: float = float(m[1]) - base.z
			# هو نفسه مو من ضمنهم
			for i in [0, 1, 2, 5, 8, 10, 11, 13, 14]:
				var d := Vector3(p[i].x - mx, 0, p[i].z - mz)
				var n: float = d.length()
				var rr: float = 0.24 + R[i]
				if n < rr and n > 0.001 and p[i].y < 1.7:
					var out: Vector3 = d * ((rr - n) / n)
					for j in p.size():
						p[j] += out * 0.35
						o[j] += out * 0.35
					p[i] += out * 0.6
					o[i] += out * 0.6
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
	# الإيدين ترتخي ممدودة يم الجسم، وحدة أبعد شوية من الثانية
	for q in [[3, 4, 5, 1.0, 0.34], [6, 7, 8, -1.0, 0.52]]:
		var l1: float = p[q[0]].distance_to(p[q[1]])
		var l2: float = p[q[1]].distance_to(p[q[2]])
		var v: Vector3 = (d + s * float(q[3]) * float(q[4])).normalized()
		var k: Vector3 = p[q[0]] + v * l1
		k.y = R[q[1]] + fl[q[1]] + 0.01
		var a: Vector3 = p[q[0]] + v * (l1 + l2) * 0.97
		a.y = R[q[2]] + fl[q[2]]
		for e in [[q[1], k, 0.030], [q[2], a, 0.038]]:
			var m: Vector3 = ((Vector3(e[1]) - p[e[0]]) * float(e[2])).limit_length(0.012) * lie
			p[e[0]] += m
			o[e[0]] += m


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
	# أي جنب جوّه؟ يتقلب على نفس الجنب
	flip = _basis().x.y < -0.2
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
	var sink: float = 0.0
	for q2 in [[0, 0.14], [3, 0.14], [5, 0.12]]:
		sink = maxf(sink, float(q2[1]) - sk.get_bone_global_pose(q2[0]).origin.y)
	if sink > 0.0 and p[0].y - fl[0] < 0.5:
		# الجذع والراس فوگ الگاع
		var keep: Array = _ends(sk)
		sk.set_bone_pose_position(0, sk.get_bone_pose_position(0) + Vector3(0, minf(sink, 0.12), 0))
		_limbs(man, keep, 1.0)
	else:
		_limbs(man, [], 1.0)
	if up < 0.0:
		return
	# الگومة: ينقلب على جنبه، يسند على إيديه وركبه، يقرفص، ينحني، ويعدل جسمه
	var ks: Array = ["", "side", "knees", "squat", "bend", "end"] if on_back else ["", "prone", "knees", "squat", "bend", "end"]
	var ts: Array = [0.0, 0.20, 0.45, 0.70, 0.83, 1.0]
	var n: int = 0
	while n < 4 and up > ts[n + 1]:
		n += 1
	var two: Array = []
	if n == 0:
		two.append(_snap(sk))
	for m in ([1] if n == 0 else [n, n + 1]):
		if ks[m] == "end":
			for i in sk.get_bone_count():
				sk.set_bone_pose_rotation(i, b0[i])
			sk.set_bone_pose_position(0, stand)
			two.append(_snap(sk))
		else:
			two.append(_pose(man, ks[m]))
	var e: float = smoothstep(0.0, 1.0, clampf((up - ts[n]) / (ts[n + 1] - ts[n]), 0.0, 1.0))
	var x: Array = two[0]
	var y: Array = two[1]
	for i in sk.get_bone_count():
		sk.set_bone_pose_rotation(i, x[0][i].slerp(y[0][i], e))
	sk.set_bone_pose_position(0, x[1].lerp(y[1], e))
	var last: float = 1.0 - smoothstep(0.86, 1.0, up)
	# ولا عظم ينزل جوّه الگاع بنص الحركة
	var low: float = 0.0
	for q2 in [[0, 0.145], [3, 0.145], [5, 0.13], [ARM_L, 0.08], [ARM_R, 0.08]]:
		low = maxf(low, float(q2[1]) - sk.get_bone_global_pose(q2[0]).origin.y)
	sk.set_bone_pose_position(0, sk.get_bone_pose_position(0) + Vector3(0, low * last, 0))
	# الإيدين والرجلين تنتقل من مكانها لمكانها على الگاع، مو تدور بالهوا
	var tg: Array = []
	for l in 4:
		var a: Array = x[2][l]
		var b: Array = y[2][l]
		var t: Vector3 = a[0].lerp(b[0], e)
		t.y = maxf(t.y, 0.095 if l > 1 else 0.05)
		tg.append([t, a[1].lerp(b[1], e), a[2].slerp(b[2], e)])
	_limbs(man, tg, last)


const LM := [ARM_L, ARM_R, LEG_L, LEG_R]
const RU := [0.055, 0.055, 0.08, 0.08]
const RF := [0.055, 0.055, 0.065, 0.065]
const FE := [0.06, 0.06, 0.09, 0.09]
const FW := [0.045, 0.045, 0.095, 0.095]
# نقاط الأطراف: 0-3 كتف/ورك، 4-7 كوع/ركبة، 8-11 رسغ/كاحل، 12-13 كف، 14-15 جذع، 16-17 راس
var z := PackedVector3Array()


# وضع كل طرف: [مكان نهايته، جهة الكوع أو الركبة، دورانها]
func _ends(sk: Skeleton3D) -> Array:
	var out: Array = []
	var f: Vector3 = sk.get_bone_global_pose(0).basis.z
	for l in 4:
		var s: Vector3 = sk.get_bone_global_pose(LM[l]).origin
		var m: Vector3 = sk.get_bone_global_pose(LM[l] + 1).origin
		var w: Transform3D = sk.get_bone_global_pose(LM[l] + 2)
		var q: Vector3 = m - (s + w.origin) * 0.5
		if q.length() < 0.04:
			q = f if l > 1 else -f
		out.append([w.origin, q.normalized(), w.basis.get_rotation_quaternion()])
	return out


# قطعتين قريبات أكثر من r: يتباعدن. القوة على النهايات الي تتحرك بس
func _part(a: int, b: int, c: int, d: int, wa: float, wb: float, wc: float, wd: float, s0: float, t0: float, r: float) -> void:
	var pa: Vector3 = z[a]
	var pc: Vector3 = z[c]
	var u: Vector3 = z[b] - pa
	var v: Vector3 = z[d] - pc
	var w: Vector3 = pa - pc
	var aa: float = maxf(u.length_squared(), 0.000001)
	var bb: float = u.dot(v)
	var cc: float = maxf(v.length_squared(), 0.000001)
	var dd: float = u.dot(w)
	var ee: float = v.dot(w)
	var den: float = aa * cc - bb * bb
	var s: float = clampf((bb * ee - cc * dd) / den, 0.0, 1.0) if den > 0.0000001 else 0.0
	var t: float = clampf((bb * s + ee) / cc, 0.0, 1.0)
	s = maxf(clampf((t * bb - dd) / aa, 0.0, 1.0), s0)
	t = maxf(t, t0)
	var g: Vector3 = pa + u * s - pc - v * t
	var n: float = g.length()
	if n >= r or n < 0.00001:
		return
	var ka: float = (1.0 - s) * wa
	var kb: float = s * wb
	var kc: float = (1.0 - t) * wc
	var kd: float = t * wd
	var sum: float = ka * ka + kb * kb + kc * kc + kd * kd
	if sum < 0.0001:
		return
	g *= (r - n) / n * minf(1.0 / sum, 2.5) * 0.8
	z[a] += g * ka
	z[b] += g * kb
	z[c] -= g * kc
	z[d] -= g * kd


# يوصل الأطراف لأماكنها، ويبعدها عن الجذع والراس وعن بعضها وعن الگاع
func _limbs(man: Node3D, tg: Array, k: float) -> void:
	var sk: Skeleton3D = man.sk
	if tg.is_empty():
		tg = _ends(sk)
	z.resize(18)
	var hd: Array = []
	var l1: Array = []
	var l2: Array = []
	for l in 4:
		var s: Vector3 = sk.get_bone_global_pose(LM[l]).origin
		man._ik(LM[l], tg[l][0], (s + tg[l][0]) * 0.5 + tg[l][1] * 3.0, 1.0, l > 1)
		z[l] = s
		z[4 + l] = sk.get_bone_global_pose(LM[l] + 1).origin
		z[8 + l] = sk.get_bone_global_pose(LM[l] + 2).origin
		l1.append(s.distance_to(z[4 + l]))
		l2.append(z[4 + l].distance_to(z[8 + l]))
		if l < 2:
			hd.append(Basis(tg[l][2]).x * (0.09 if l == 0 else -0.09))
	var ch: Transform3D = sk.get_bone_global_pose(3)
	var h5: Transform3D = sk.get_bone_global_pose(5)
	z[14] = sk.get_bone_global_pose(0).origin
	z[15] = ch * Vector3(0, 0.08, 0)
	z[16] = h5.origin
	z[17] = h5 * Vector3(0, 0.12, 0.02)
	var z0: PackedVector3Array = z.duplicate()
	for it in 18:
		for l in 2:
			z[12 + l] = z[8 + l] + hd[l]
			for q in [[14, 15, 0.155], [16, 17, 0.12]]:
				_part(l, 4 + l, q[0], q[1], 0, 1, 0, 0, 0.55, 0.0, RU[l] + float(q[2]))
				_part(4 + l, 8 + l, q[0], q[1], 1, 1, 0, 0, 0.0, 0.0, RF[l] + float(q[2]))
				var h: Vector3 = z[12 + l]
				_part(8 + l, 12 + l, q[0], q[1], 1, 1, 0, 0, 0.0, 0.0, 0.04 + float(q[2]))
				z[8 + l] += (z[12 + l] - h) * 0.5
			for m in [2, 3]:
				_part(4 + l, 8 + l, m, 4 + m, 1, 1, 0, 0.2, 0.0, 0.35, RF[l] + RU[m])
				_part(4 + l, 8 + l, 4 + m, 8 + m, 1, 1, 0.2, 0.2, 0.0, 0.0, RF[l] + RF[m])
				z[12 + l] = z[8 + l] + hd[l]
				var h: Vector3 = z[12 + l]
				_part(8 + l, 12 + l, m, 4 + m, 1, 1, 0, 0.2, 0.0, 0.35, 0.04 + RU[m])
				z[8 + l] += (z[12 + l] - h) * 0.5
		_part(4, 8, 5, 9, 1, 1, 1, 1, 0.0, 0.0, 0.12)
		z[12] = z[8] + hd[0]
		z[13] = z[9] + hd[1]
		_part(8, 12, 9, 13, 1, 0, 1, 0, 0.0, 0.0, 0.10)
		_part(2, 6, 3, 7, 0, 1, 0, 1, 0.4, 0.4, 0.16)
		_part(6, 10, 7, 11, 1, 1, 1, 1, 0.0, 0.0, 0.15)
		_part(6, 10, 7, 11, 1, 1, 1, 1, 0.0, 0.0, 0.15)
		_part(2, 6, 7, 11, 0, 1, 1, 1, 0.4, 0.0, 0.145)
		_part(6, 10, 3, 7, 1, 1, 0, 1, 0.0, 0.4, 0.145)
		for l in 4:
			var s: Vector3 = z[l]
			z[4 + l].y = maxf(z[4 + l].y, FE[l])
			z[8 + l].y = maxf(z[8 + l].y, FW[l])
			z[4 + l] = s + (z[4 + l] - s).normalized() * float(l1[l])
			z[8 + l] = s + (z[8 + l] - s).limit_length((float(l1[l]) + float(l2[l])) * 0.992)
			z[8 + l] = z[4 + l] + (z[8 + l] - z[4 + l]).normalized() * float(l2[l])
	for l in 4:
		var e: Vector3 = z0[4 + l].lerp(z[4 + l], k)
		var w: Vector3 = z0[8 + l].lerp(z[8 + l], k)
		var m: Vector3 = (z[l] + w) * 0.5
		var q: Vector3 = e - m
		if q.length() > 0.0005:
			man._ik(LM[l], w, m + q.normalized() * 3.0, 1.0, l > 1)
		var par: Basis = sk.get_bone_global_pose(LM[l] + 1).basis.orthonormalized()
		sk.set_bone_pose_rotation(LM[l] + 2, par.get_rotation_quaternion().inverse() * Quaternion(tg[l][2]))


func _snap(sk: Skeleton3D) -> Array:
	var l: Array = []
	for i in sk.get_bone_count():
		l.append(sk.get_bone_pose_rotation(i))
	return [l, sk.get_bone_pose_position(0), _ends(sk)]


func _turn(sk: Skeleton3D, i: int, q: Quaternion) -> void:
	var par: Basis = sk.get_bone_global_pose(i - 1).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, par.get_rotation_quaternion().inverse() * q)


# وضعيات الگومة بمكان الشخص (z لگدام)
func _pose(man: Node3D, k: String) -> Array:
	var sk: Skeleton3D = man.sk
	var at := Vector3.ZERO
	var rot := Quaternion.IDENTITY
	var bend: float = 0.0
	var hd: float = 0.0
	# [مكان الكاحل أو الرسغ، جهة المفصل، ميلان القدم]
	var g: Array = []
	var palm: float = 0.0
	match k:
		"side":
			# على جنبه اليمين وصدره للـ+x: اليسار فوگ واليمين جوّه، والركب والإيدين گدام صدره
			at = Vector3(0, 0.235, 0)
			rot = Quaternion(Vector3.BACK, PI / 2.0) * Quaternion(Vector3.RIGHT, PI / 2.0)
			bend = 0.08
			hd = 0.05
			g = [[Vector3(0.40, 0.05, 0.24), Vector3(0.6, 0.9, -0.3)], [Vector3(0.42, 0.05, 0.56), Vector3(0.5, 0.05, -0.1)], [Vector3(0.20, 0.20, -0.62), Vector3(1.3, 0.25, -0.15), 0.5], [Vector3(0.02, 0.10, -0.76), Vector3(0.9, 0.09, -0.3), 0.5]]
			if flip:
				rot = Quaternion(Vector3.BACK, -PI / 2.0) * Quaternion(Vector3.RIGHT, PI / 2.0)
				var mr := Vector3(-1, 1, 1)
				g = [[g[1][0] * mr, g[1][1] * mr], [g[0][0] * mr, g[0][1] * mr], [g[3][0] * mr, g[3][1] * mr, 0.5], [g[2][0] * mr, g[2][1] * mr, 0.5]]
		"prone":
			at = Vector3(0, 0.145, 0)
			rot = Quaternion(Vector3.RIGHT, PI / 2.0)
			hd = -0.3
			palm = 1.4
			g = [[Vector3(0.32, 0.05, 0.30), Vector3(0.8, 0.7, -0.2)], [Vector3(-0.32, 0.05, 0.36), Vector3(-0.8, 0.7, -0.2)], [Vector3(0.14, 0.10, -0.82), Vector3(0.3, -0.6, -0.4), 1.1], [Vector3(-0.16, 0.10, -0.80), Vector3(-0.3, -0.6, -0.4), 1.1]]
		"knees":
			at = Vector3(0, 0.50, 0)
			rot = Quaternion(Vector3.RIGHT, 1.42)
			bend = 0.05
			hd = -0.18
			palm = 1.3
			g = [[Vector3(0.24, 0.05, 0.44), Vector3(0.7, 0.4, -0.2)], [Vector3(-0.24, 0.05, 0.52), Vector3(-0.7, 0.4, -0.2)], [Vector3(0.13, 0.13, -0.46), Vector3(0.16, -0.6, 0.6), 1.0], [Vector3(-0.13, 0.13, -0.40), Vector3(-0.16, -0.6, 0.6), 1.0]]
		"squat":
			at = Vector3(0, 0.60, -0.26)
			rot = Quaternion(Vector3.RIGHT, 0.95)
			bend = 0.08
			hd = -0.16
			g = [[Vector3(0.26, 0.33, 0.26), Vector3(0.9, 0.3, -0.8)], [Vector3(-0.26, 0.33, 0.22), Vector3(-0.9, 0.3, -0.8)], [Vector3(0.13, 0.097, -0.04), Vector3(0.35, 0.5, 1.6), 0.0], [Vector3(-0.13, 0.097, -0.20), Vector3(-0.35, 0.5, 1.6), 0.0]]
		"bend":
			at = Vector3(0, 0.74, -0.20)
			rot = Quaternion(Vector3.RIGHT, 0.66)
			bend = 0.08
			hd = -0.12
			g = [[Vector3(0.25, 0.56, 0.17), Vector3(0.9, 0.4, -0.8)], [Vector3(-0.25, 0.56, 0.11), Vector3(-0.9, 0.4, -0.8)], [Vector3(0.12, 0.097, -0.02), Vector3(0.3, 0.6, 1.6), 0.0], [Vector3(-0.12, 0.097, -0.14), Vector3(-0.3, 0.6, 1.6), 0.0]]
	sk.set_bone_pose_position(0, at)
	sk.set_bone_pose_rotation(0, rot)
	for i in [1, 2, 3, 4, 5]:
		sk.set_bone_pose_rotation(i, Quaternion(Vector3.RIGHT, bend if i < 4 else hd))
	sk.set_bone_pose_rotation(ARM_L - 1, Quaternion.IDENTITY)
	sk.set_bone_pose_rotation(ARM_R - 1, Quaternion.IDENTITY)
	for l in 4:
		man._ik(LM[l], g[l][0], g[l][1], 1.0, l > 1)
		if l > 1:
			_turn(sk, LM[l] + 2, Quaternion(Vector3.RIGHT, float(g[l][2])))
		elif palm > 0.0:
			# الكف مفروش عالگاع والأصابع لگدام
			_turn(sk, LM[l] + 2, Quaternion(Vector3.UP, -palm if l == 0 else palm))
		else:
			sk.set_bone_pose_rotation(LM[l] + 2, Quaternion.IDENTITY)
	return _snap(sk)


# أكبر تداخل بين أطراف الجسم والجذع هسه، للفحص (سالب = تداخل)
func gap_now(man: Node3D) -> Array:
	var sk: Skeleton3D = man.sk
	var g: Array = []
	for i in 22:
		g.append(sk.get_bone_global_pose(i))
	var c: Dictionary = {"torso": [g[0].origin, g[3] * Vector3(0, 0.08, 0), 0.135], "head": [g[5].origin, g[5] * Vector3(0, 0.12, 0.02), 0.10]}
	for l in 4:
		var a: Vector3 = g[LM[l]].origin
		var b: Vector3 = g[LM[l] + 1].origin
		c["u%d" % l] = [a.lerp(b, 0.55 if l < 2 else 0.4), b, 0.05 if l < 2 else 0.075]
		c["f%d" % l] = [b, g[LM[l] + 2].origin, 0.045 if l < 2 else 0.06]
	var best: float = 1.0
	var who: String = ""
	var fl2: float = 1.0
	var low_k: String = ""
	for k in c:
		var y1: float = minf(c[k][0].y, c[k][1].y) - float(c[k][2])
		if y1 < fl2:
			fl2 = y1
			low_k = k
	for q in [["u0", "torso"], ["f0", "torso"], ["u1", "torso"], ["f1", "torso"], ["f0", "head"], ["f1", "head"], ["f0", "u2"], ["f0", "u3"], ["f1", "u2"], ["f1", "u3"], ["f0", "f1"], ["u2", "u3"], ["f2", "f3"], ["u2", "f3"], ["f2", "u3"]]:
		var a: Array = c[q[0]]
		var b: Array = c[q[1]]
		var r: PackedVector3Array = Geometry3D.get_closest_points_between_segments(a[0], a[1], b[0], b[1])
		var d: float = r[0].distance_to(r[1]) - float(a[2]) - float(b[2])
		if d < best:
			best = d
			who = q[0] + " " + q[1]
	return [best, who, fl2, low_k]


# أعمق نقطة جوّه الگاع وأكبر تداخل ويه الجسم، للفحص
func bad() -> float:
	var w: float = 0.0
	for i in p.size():
		w = maxf(w, R[i] + fl[i] - p[i].y)
	for l in gaps:
		w = maxf(w, l[2] - p[l[0]].distance_to(p[l[1]]))
	return w
