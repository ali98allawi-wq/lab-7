extends RefCounted
# الشخصيات: جسم ووجه وشعر وملابس كل وحدة قطعة، من people.bin. القطع تنركب مرة وتنحفظ.
# البناء يمشي بخيط ثاني حتى اللعبة ما تتقطع

const FILE := "res://data/people.bin"
const Fit = preload("res://fit.gd")
static var H: Dictionary = {}
static var o0: int = 0
static var raw: Dictionary = {}
static var meshes: Dictionary = {}
static var order: Array = []
static var wait: Dictionary = {}
static var texs: Dictionary = {}
static var mats: Dictionary = {}
static var lk := Mutex.new()
static var sh: Dictionary = {}

const SKIN := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D hairy : filter_linear_mipmap;
uniform vec4 beard = vec4(0.02, 0.015, 0.01, 0.0);
// الفك السفلي: اتجاه وشگد مفتوح. COLOR.r شگد تتحرك النقطة، و COLOR.g صفر جوّه الحلگ
instance uniform vec3 jaw = vec3(0.0);
void vertex() { VERTEX += jaw * COLOR.r; }
void fragment() {
	vec3 c = texture(tex, UV).rgb * mix(vec3(0.16, 0.05, 0.05), vec3(1.0), COLOR.g);
	float b = texture(hairy, UV).r * beard.a;
	ALBEDO = mix(c, beard.rgb, b);
	ROUGHNESS = mix(0.58, 0.85, b);
	SPECULAR = 0.32;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"
const CLOTH := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 dye = vec4(1.0, 1.0, 1.0, 0.0);
uniform float lum = 0.2;
uniform float rough = 0.88;
uniform float spec = 0.22;
void fragment() {
	vec4 c = texture(tex, UV);
	float l = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 d = dye.rgb * clamp(pow(l / max(lum, 0.004), 0.8), 0.25, 2.0);
	ALBEDO = mix(c.rgb, d, dye.a);
	ROUGHNESS = rough;
	SPECULAR = spec;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	//CUT
}
"
const CUT := "ALPHA = c.a * (1.0 + max(0.0, textureQueryLod(tex, UV).x) * 0.25);
	ALPHA_SCISSOR_THRESHOLD = 0.42;"


static func ok() -> bool:
	if not H.is_empty():
		return true
	var f := FileAccess.open(FILE, FileAccess.READ)
	if f == null:
		return false
	var n: int = f.get_32()
	var h: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	o0 = 4 + n
	for k in ["hairy", "white"]:
		pass
	H = h
	return true


static func bones(b: String) -> Array:
	ok()
	if not hand().is_empty() and not H["b"][b][-1][0].begins_with("f_"):
		# لكل إيد: 4 أصابع × 3 مفاصل، والإبهام 3
		var l: Array = H["b"][b].duplicate()
		for i in 2:
			var j: Array = HN["j"][b][i]
			var hb: int = 9 if i == 0 else 17
			for f in 5:
				for k in 3:
					var p: Array = j[f * 3 + k]
					var q: Array = j[f * 3 + k - 1] if k > 0 else [0.0, 0.0, 0.0]
					l.append(["f_%d_%d_%d" % [i, f, k], l.size() - 1 if k > 0 else hb, p[0] - q[0], p[1] - q[1], p[2] - q[2]])
		H["b"][b] = l
	return H["b"][b]


# الأصابع: مفاصلها وأوزانها ومسكاتها الجاهزة
static var HN: Dictionary = {}
static var hn_i: PackedInt32Array
static var hn_b: PackedInt32Array
static var hn_w: PackedFloat32Array


static func hand() -> Dictionary:
	if HN.is_empty():
		var f := FileAccess.open("res://data/hand.bin", FileAccess.READ)
		if f == null:
			return HN
		var a: int = f.get_32()
		var b: int = f.get_32()
		var c: int = f.get_32()
		var n: int = f.get_32()
		var h: Dictionary = JSON.parse_string(f.get_buffer(a).get_string_from_utf8())
		var r: PackedByteArray = f.get_buffer(b).decompress(c, FileAccess.COMPRESSION_DEFLATE)
		hn_i = r.slice(0, n * 4).to_int32_array()
		hn_b = r.slice(n * 4, n * 20).to_int32_array()
		hn_w = r.slice(n * 20).to_float32_array()
		HN = h
	return HN


static func _bytes(r: Array) -> PackedByteArray:
	var k: int = int(r[0])
	lk.lock()
	var got: Variant = raw.get(k)
	lk.unlock()
	if got != null:
		return got
	var f := FileAccess.open(FILE, FileAccess.READ)
	f.seek(o0 + k)
	var b: PackedByteArray = f.get_buffer(int(r[1])).decompress(int(r[2]), FileAccess.COMPRESSION_DEFLATE)
	lk.lock()
	if raw.size() > 420:
		raw.clear()
	raw[k] = b
	lk.unlock()
	return b


static func _joint(bn: Array, i: int) -> Vector3:
	var o := Vector3.ZERO
	while i >= 0:
		o += Vector3(bn[i][2], bn[i][3], bn[i][4])
		i = int(bn[i][1])
	return o


# القطع الي ينلبسها الشخص: [المفتاح، اللون]
static func list(w: Dictionary, lv: int) -> Array:
	var l: Array = [["skin", ""], ["low-poly", ""]]
	var hc: String = str(w.get("hc", "1b1512"))
	if lv < 2:
		l.append([str(w.get("brow", "eyebrow001")), hc])
	if lv == 0:
		l.append(["eyelashes01", ""])
	var hat: String = str(w.get("hat", ""))
	if str(w.get("hair", "")) != "" and not (H["p"].has(hat) and H["p"][hat].has("hh")) and not hat.begins_with("helm") and hat != "culturalibre_motorcycle_helmet":
		l.append([w["hair"], hc])
	if str(w.get("beard", "")) in ["beard_goatee", "beard_short"]:
		l.append([w["beard"], hc])
	if bool(w.get("must", false)):
		l.append(["rehmanpolanski_moustache_viking", hc])
	for k in ["top", "bot", "shoes"]:
		if str(w.get(k, "")) != "":
			l.append([w[k], str(w.get(k + "c", ""))])
	for k in ["hat", "glass"]:
		if H["p"].has(str(w.get(k, ""))):
			l.append([w[k], str(w.get(k + "c", ""))])
	if hat in ["shem_r", "shem_b", "ghutra"]:
		l.append(["egal", "141416"])
	# قطعة مال ولد على بنت (أو العكس) من لاعب ثاني: تنترك بدل ما تخرب الشخصية كلها
	var b: String = str(w["b"])
	return l.filter(func(q: Array) -> bool: return H["p"].has(str(q[0])) and (H["p"][str(q[0])]["v"].has(b) or H["p"][str(q[0])]["v"].has(b.left(1) + "0")))


# وزن الفك لكل نقطة بالجلد
static var mw := PackedByteArray()


static func _mouth() -> PackedByteArray:
	if mw.is_empty():
		var f := FileAccess.open("res://data/mouth.bin", FileAccess.READ)
		if f != null:
			var a: int = f.get_32()
			var b: int = f.get_32()
			mw = f.get_buffer(a).decompress(b, FileAccess.COMPRESSION_DEFLATE)
	return mw


static func _arrays(p: Dictionary, k: String, w: Dictionary, lv: int, hid: PackedByteArray, dh: Vector3, lim: float, fx: Dictionary = {}) -> Array:
	var b: String = str(w["b"])
	var sx: String = b.left(1)
	var own: bool = p["v"].has(b)
	var v: PackedVector3Array = _bytes(p["v"][b] if own else p["v"][sx + "0"]).to_vector3_array()
	var n: PackedVector3Array = _bytes(p["n"][sx] if p["n"].has(sx) else p["n"][""]).to_vector3_array()
	var u: PackedVector2Array = _bytes(p["uv"]).to_vector2_array()
	var bi: PackedInt32Array = _bytes(p["bi"]).to_int32_array()
	var bw: PackedFloat32Array = _bytes(p["bw"]).to_float32_array()
	var ix: PackedInt32Array = _bytes(p["i"][lv]).to_int32_array()
	if k == "skin" and not HN.is_empty():
		for i in hn_i.size():
			for j in 4:
				bi[hn_i[i] * 4 + j] = hn_b[i * 4 + j]
				bw[hn_i[i] * 4 + j] = hn_w[i * 4 + j]
	# ملامح الوجه
	var fc: Dictionary = w.get("face", {})
	if p.has("d"):
		for q in fc:
			var s: float = float(fc[q])
			if absf(s) < 0.02:
				continue
			var key: String = sx + str(q)
			if not p["d"].has(key):
				key += "+" if s > 0.0 else "-"
			if not p["d"].has(key):
				continue
			var r: Array = p["d"][key]
			var c: int = int(r[0])
			var bb: PackedByteArray = _bytes([r[1], r[2], r[3]])
			var ii: PackedInt32Array = bb.slice(0, c * 4).to_int32_array()
			var dd: PackedVector3Array = bb.slice(c * 4).to_vector3_array()
			s = absf(s)
			for i in c:
				v[ii[i]] += dd[i] * s
	if not own and dh != Vector3.ZERO:
		for i in v.size():
			v[i] += dh
	for i in fx.get("v", {}):
		v[i] = fx["v"][i]
	if fx.has("tuck"):
		_tuck(fx["tuck"], v, 0.004 if lv == 0 else 0.011)
	for i in fx.get("b", {}):
		# الجلد جوّه الردن يتحرك ويه الساعد بس، مثل القماش الي فوگه
		for j in 4:
			bi[i * 4 + j] = int(fx["b"][i])
			bw[i * 4 + j] = 1.0 if j == 0 else 0.0
	# بس المثلثات الي تبين
	var need: int = 1 if lv == 0 else 2
	var o := PackedInt32Array()
	if k == "skin" or lim < 90.0:
		for i in range(0, ix.size(), 3):
			var a: int = ix[i]
			var c: int = ix[i + 1]
			var d: int = ix[i + 2]
			if k == "skin":
				if hid[a] + hid[c] + hid[d] >= need:
					continue
			elif minf(v[a].y, minf(v[c].y, v[d].y)) > lim:
				continue
			o.append(a)
			o.append(c)
			o.append(d)
		ix = o
	if ix.is_empty():
		return []
	# الشعر الي جوّه الشفقة ينضغط على الراس
	if lim < 90.0:
		for i in v.size():
			if v[i].y > lim:
				v[i] = Vector3(v[i].x * 0.84, lim + (v[i].y - lim) * 0.6, (v[i].z - 0.02) * 0.84 + 0.02)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	var cl := PackedColorArray()
	var mo: PackedByteArray = _mouth() if k == "skin" and lv < 2 else PackedByteArray()
	if k == "skin" or lv > 0 or lim < 90.0:
		var mp := PackedInt32Array()
		mp.resize(v.size())
		mp.fill(-1)
		var v2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		var u2 := PackedVector2Array()
		var b2 := PackedInt32Array()
		var w2 := PackedFloat32Array()
		for i in ix.size():
			var q: int = ix[i]
			if mp[q] < 0:
				mp[q] = v2.size()
				v2.append(v[q])
				n2.append(n[q])
				u2.append(u[q])
				if not mo.is_empty():
					cl.append(Color(mo[q * 2] / 255.0, mo[q * 2 + 1] / 255.0, 1.0))
				for j in range(q * 4, q * 4 + 4):
					b2.append(bi[j])
					w2.append(bw[j])
			ix[i] = mp[q]
		v = v2
		n = n2
		u = u2
		bi = b2
		bw = w2
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = u
	if not cl.is_empty():
		arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_BONES] = bi
	arr[Mesh.ARRAY_WEIGHTS] = bw
	arr[Mesh.ARRAY_INDEX] = ix
	return arr


# شغل الخيط: كل المصفوفات والصور
static func _work(w: Dictionary, lv: int) -> Dictionary:
	var l: Array = list(w, lv)
	var b: String = str(w["b"])
	var g: String = b.left(1)
	var hid := PackedByteArray()
	hid.resize(int(H["p"]["skin"]["nv"]))
	for q in l:
		var p: Dictionary = H["p"][q[0]]
		if p.has("h"):
			var h: PackedByteArray = _bytes(p["h"])
			for i in h.size():
				if h[i] > 0:
					hid[i] = 1
	var jb: Vector3 = _joint(bones(b), 5)
	var dh: Vector3 = jb - _joint(bones(g + "0"), 5)
	var hd: Array = H["hd"][g]
	var hat: String = str(w.get("hat", ""))
	var out: Array = []
	var nk: Array = _neck(w, dh, hid)
	# الجلد آخر واحد، لأن الملابس تقرر شنو يبين منه
	l = l.slice(1) + l.slice(0, 1)
	# البعيدين ما يبين عدهم الفرق
	var limb: Array = _limbs(b) if lv < 2 else []
	var body := PackedByteArray()
	if lv < 2:
		body.resize(BR * BS)
	var fx: Dictionary = {}
	for q in l:
		var p: Dictionary = H["p"][q[0]]
		if q[0] == "skin":
			_bare(body, nk[5], hid)
			fx = _cuffs(limb, nk[5], hid, 0.0 if lv == 0 else 0.006)
		var lim: float = 99.0
		if hat != "" and p["slot"] == "hair":
			lim = jb.y + float(hd[0]) + 0.034
		var a: Array = _arrays(p, q[0], w, lv, hid, dh, lim, fx if q[0] == "skin" else ({"tuck": limb} if p["slot"] == "shoes" else {}))
		if a.is_empty():
			continue
		if p["slot"] in ["top", "suit", "dress", "bot", "shoes"]:
			_wrap(limb, a)
			_shell(body, a)
		if p["slot"] in ["top", "suit", "dress"]:
			if q[0] == "namuhekam_male_polo_shirt":
				# ياختها واسعة: الجلد جوّاها يبين أكثر من غيرها
				for i in nk[5].size():
					var z: Vector3 = nk[5][i]
					if z.y > nk[4].y - 0.085 and absf(z.x) < 0.115:
						hid[i] = 0
			if q[0] != "male_worksuit01":
				_collar(a, nk)
				_edge(a, nk, hid)
		var t: String = str(p["tx"])
		if q[0] == "skin":
			t = "skin_" + str(w["skin"])
			_image("beard", 1)
		elif p["slot"] == "eyes":
			t = "eye_" + str(w.get("eye", "brown"))
		if t != "":
			_image(t, 0 if lv == 0 and bool(w.get("me", false)) else 1)
		out.append([a, q, t, p])
	if str(w.get("mask", "")) != "" and not hat.begins_with("helm") and hat != "culturalibre_motorcycle_helmet":
		out.append([_mask(w, dh, lv), ["mask", str(w["mask"])], "", {"slot": "mask", "cut": false, "lum": 1.0}])
	return {"l": out}


# جلد الرگبة: موقع واتجاه ووزن كل نقطة. الياخة تنحسب عليه. وجلد الرگبة ما ينشال أبد حتى ما يبين فراغ
static func _neck(w: Dictionary, dh: Vector3, hid: PackedByteArray) -> Array:
	var b: String = str(w["b"])
	var sx: String = b.left(1)
	var p: Dictionary = H["p"]["skin"]
	var v: PackedVector3Array = _bytes(p["v"][b] if p["v"].has(b) else p["v"][sx + "0"]).to_vector3_array()
	var n: PackedVector3Array = _bytes(p["n"][sx] if p["n"].has(sx) else p["n"][""]).to_vector3_array()
	var bi: PackedInt32Array = _bytes(p["bi"]).to_int32_array()
	var bw: PackedFloat32Array = _bytes(p["bw"]).to_float32_array()
	var j4: Vector3 = _joint(bones(b), 4)
	var j5: Vector3 = _joint(bones(b), 5)
	var o: Array = [[], [], [], [], j4]
	var seen: Dictionary = {}
	for i in v.size():
		var q: Vector3 = v[i]
		if q.y < j4.y - 0.20 or q.y > j5.y + 0.035 or absf(q.x) > 0.20 or q.z > j5.z + 0.075:
			continue
		if q.y > j4.y - 0.03 and absf(q.x) < 0.085:
			hid[i] = 0
		var k := Vector3i(q * 8000.0)
		if seen.has(k):
			continue
		seen[k] = true
		o[0].append(q)
		o[1].append(n[i])
		o[2].append(bi.slice(i * 4, i * 4 + 4))
		o[3].append(bw.slice(i * 4, i * 4 + 4))
	o.append(v)
	return o


# حافة القطعة (الياخة وفتحة الچتف): الجلد الي يمها ما ينشال، والقماش يصير فوگه
static func _edge(a: Array, nk: Array, hid: PackedByteArray) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var y0: float = nk[4].y - 0.20
	var id: Dictionary = {}
	var mp := PackedInt32Array()
	mp.resize(v.size())
	for i in v.size():
		var k := Vector3i(v[i] * 8000.0)
		if not id.has(k):
			id[k] = i
		mp[i] = id[k]
	var es: Dictionary = {}
	for i in range(0, ix.size(), 3):
		if v[ix[i]].y < y0:
			continue
		for j in 3:
			var x: int = mp[ix[i + j]]
			var y: int = mp[ix[i + (j + 1) % 3]]
			var k := Vector2i(mini(x, y), maxi(x, y))
			es[k] = int(es.get(k, 0)) + 1
	# شبكة 2 سم من نقاط الحافة
	var gr: Dictionary = {}
	for k in es:
		if es[k] == 1:
			for q in [v[k.x], v[k.y], (v[k.x] + v[k.y]) / 2.0]:
				gr[Vector3i((q / 0.02).floor())] = true
	if gr.is_empty():
		return
	var near := func(q: Vector3) -> bool:
		var c := Vector3i((q / 0.02).floor())
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]:
				for z in [-1, 0, 1]:
					if gr.has(c + Vector3i(x, y, z)):
						return true
		return false
	var sv: PackedVector3Array = nk[5]
	for i in sv.size():
		if hid[i] > 0 and sv[i].y > y0 and absf(sv[i].x) < 0.20 and near.call(sv[i]):
			hid[i] = 0
	var P: Array = nk[0]
	var done: Dictionary = {}
	for i in v.size():
		if v[i].y < y0 or absf(v[i].x) > 0.21 or not near.call(v[i]):
			continue
		if done.has(mp[i]):
			v[i] = done[mp[i]]
			continue
		var bd: float = 0.0016
		var s: int = -1
		for j in P.size():
			var d: float = v[i].distance_squared_to(P[j])
			if d < bd:
				bd = d
				s = j
		if s >= 0:
			var d: float = (v[i] - P[s]).dot(nk[1][s])
			if d < 0.0045 and d > -0.02:
				v[i] += nk[1][s] * (0.0045 - d)
		done[mp[i]] = v[i]
	a[Mesh.ARRAY_VERTEX] = v


# الياخة: كل نقطة قريبة من الرگبة تصير برّه الجلد، وتتحرك وياه نفس الحركة
static func _collar(a: Array, nk: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var P: Array = nk[0]
	var y0: float = nk[4].y - 0.055
	for i in v.size():
		var q: Vector3 = v[i]
		if q.y < y0 or absf(q.x) > 0.13:
			continue
		var bd: float = 9.0
		var s: int = -1
		for j in P.size():
			var d: float = q.distance_squared_to(P[j])
			if d < bd:
				bd = d
				s = j
		bd = sqrt(bd)
		if s < 0 or bd > 0.06:
			continue
		var n: Vector3 = nk[1][s]
		var up: float = smoothstep(y0, y0 + 0.035, q.y)
		var d: float = (q - P[s]).dot(n)
		if d < 0.016 and d > -0.03:
			v[i] = q + n * (remap(d, -0.03, 0.016, 0.0045, 0.016) - d) * up
		var t: float = up * (1.0 - smoothstep(0.022, 0.06, bd))
		if t <= 0.01:
			continue
		var m: Dictionary = {}
		for j in 4:
			m[bi[i * 4 + j]] = float(m.get(bi[i * 4 + j], 0.0)) + bw[i * 4 + j] * (1.0 - t)
			m[nk[2][s][j]] = float(m.get(nk[2][s][j], 0.0)) + nk[3][s][j] * t
		var ks: Array = m.keys()
		ks.sort_custom(func(x: int, y: int) -> bool: return m[x] > m[y])
		var sum: float = 0.0
		for j in mini(4, ks.size()):
			sum += m[ks[j]]
		for j in 4:
			bi[i * 4 + j] = ks[j] if j < ks.size() else 0
			bw[i * 4 + j] = m[ks[j]] / sum if j < ks.size() else 0.0
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_BONES] = bi
	a[Mesh.ARRAY_WEIGHTS] = bw


# الكمامة: تنبني على وجه صاحبها نفسه (بعد ملامحه)، من الخشم لحد جوّه الحنج
static func _mask(w: Dictionary, dh: Vector3, lv: int) -> Array:
	var b: String = str(w["b"])
	var no := PackedByteArray()
	no.resize(int(H["p"]["skin"]["nv"]))
	var a: Array = _arrays(H["p"]["skin"], "skin", w, 0, no, dh, 99.0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var jb: Vector3 = _joint(bones(b), 5)
	var hd: Array = H["hd"][b.left(1)]
	var ey: float = jb.y + float(hd[0])
	var fz: float = jb.z + float(hd[1])
	var wx: float = 0.078 + 0.02 * absf(float(w.get("face", {}).get("headWidth", 0.0)))
	var NC: int = 45 if lv == 0 else 25
	var NR: int = 17 if lv == 0 else 11
	var zc: float = jb.z + 0.012
	var am: float = deg_to_rad(86.0)
	var cy: float = 9.0
	for q in v:
		if q.z > fz - 0.034 and absf(q.x) < 0.012 and q.y > jb.y - 0.125:
			cy = minf(cy, q.y)
	var st: float = am * 2.0 / (NC - 1)
	var top := PackedFloat32Array()
	var bot := PackedFloat32Array()
	var R: Array = []
	for c in NC:
		var th: float = -am + st * c
		var f: float = absf(th) / am
		top.append(ey - 0.021 - 0.034 * f * f + 0.005 * exp(-pow(th / 0.16, 2.0)))
		bot.append(cy + 0.004 + 0.052 * pow(f, 1.6))
		var e := PackedFloat32Array()
		e.resize(NR)
		R.append(e)
	# كل مثلث من الوجه يرسم بعده على شبكة الكمامة
	for i in range(0, ix.size(), 3):
		var p0: Vector3 = v[ix[i]]
		var p1: Vector3 = v[ix[i + 1]]
		var p2: Vector3 = v[ix[i + 2]]
		var m: Vector3 = (p0 + p1 + p2) / 3.0
		if m.z < jb.z - 0.03 or absf(m.x) > wx or m.y < jb.y - 0.125 or m.y > ey + 0.01:
			continue
		var a0: float = atan2(p0.x, p0.z - zc)
		var a1: float = atan2(p1.x, p1.z - zc)
		var a2: float = atan2(p2.x, p2.z - zc)
		var c0: int = maxi(0, int(floor((minf(a0, minf(a1, a2)) + am) / st)))
		var c1: int = mini(NC - 1, int(ceil((maxf(a0, maxf(a1, a2)) + am) / st)))
		if c1 - c0 > NC / 2:
			continue
		var y0: float = minf(p0.y, minf(p1.y, p2.y))
		var y1: float = maxf(p0.y, maxf(p1.y, p2.y))
		var r3: float = maxf(Vector2(p0.x, p0.z - zc).length(), maxf(Vector2(p1.x, p1.z - zc).length(), Vector2(p2.x, p2.z - zc).length()))
		for c in range(c0, c1 + 1):
			var hs: float = (top[c] - bot[c]) / (NR - 1)
			for r in range(maxi(0, int(floor((top[c] - y1) / hs))), mini(NR - 1, int(ceil((top[c] - y0) / hs))) + 1):
				if r3 > R[c][r]:
					R[c][r] = r3
	for c in NC:
		for r in NR:
			if R[c][r] < 0.02:
				R[c][r] = R[c][r - 1] if r > 0 else 0.07
		# القماش مشدود: الغلاف المحدب للعمود، فما يبين شكل الشفايف
		var o: PackedFloat32Array = R[c].duplicate()
		for r in NR:
			for x in range(0, r):
				for y in range(r + 1, NR):
					o[r] = maxf(o[r], lerpf(R[c][x], R[c][y], float(r - x) / (y - x)))
		R[c] = o
	var W0: Array = R.duplicate(true)
	for it in (6 if lv == 0 else 3):
		var R2: Array = []
		for c in NC:
			var o := PackedFloat32Array()
			for r in NR:
				var m: float = (R[maxi(c - 1, 0)][r] + R[mini(c + 1, NC - 1)][r] + R[c][maxi(r - 1, 0)] + R[c][mini(r + 1, NR - 1)]) / 4.0
				o.append(maxf(W0[c][r], lerpf(R[c][r], m, 0.5)))
			R2.append(o)
		R = R2
	var NX: int = NR + 2
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var U := PackedVector2Array()
	var B := PackedInt32Array()
	var W := PackedFloat32Array()
	var I := PackedInt32Array()
	for c in NC:
		var th: float = -am + st * c
		for r in NX:
			var k: int = mini(r, NR - 1)
			var rr: float = R[c][k] + 0.0036
			var y: float = lerpf(top[c], bot[c], float(k) / (NR - 1))
			var z: float = float(r) / (NR - 1)
			# ثلث طيات خفيفة مثل الكمامة الحقيقية
			rr += 0.0009 * sin(z * TAU * 3.5) * sin(clampf(z, 0.0, 1.0) * PI) * cos(th * 0.8)
			if r == NR:
				rr -= 0.010
				y -= 0.007
			if r == NR + 1:
				rr -= 0.028
				y -= 0.008
			V.append(Vector3(sin(th) * rr, y, zc + cos(th) * rr))
			N.append(Vector3.ZERO)
			U.append(Vector2(float(c) / (NC - 1), z))
			B.append_array([5, 0, 0, 0])
			W.append_array([1.0, 0.0, 0.0, 0.0])
	for c in NC - 1:
		for r in NX - 1:
			var q: int = c * NX + r
			for t in [[q, q + 1, q + NX], [q + NX, q + 1, q + NX + 1]]:
				var n: Vector3 = -(V[t[1]] - V[t[0]]).cross(V[t[2]] - V[t[0]])
				if n.dot(V[t[0]] - Vector3(0, V[t[0]].y, zc)) < 0.0:
					n = -n
				for j in t:
					I.append(j)
					N[j] += n
	for i in N.size():
		N[i] = N[i].normalized()
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_BONES] = B
	arr[Mesh.ARRAY_WEIGHTS] = W
	arr[Mesh.ARRAY_INDEX] = I
	return arr


# ============ حافة الردن والبنطرون والحذاء ============
# لكل إيد ورجل: خريطة وين القماش يغطي وشگد بعده عن العظم. منها الجلد يدخل 7 سم جوّه الردن (فما يبين فراغ من
# تنلوي الإيد) ويبقى أضيق من القماش (فما يطلع منه)

const RING := 0.012
const SEC := 14
const DEEP := 6


# [نقاط العظم، أطوال متجمعة، محورين، الخريطة، عظم الساعد، بداية المنطقة، العظام]
static func _limbs(b: String) -> Array:
	var bn: Array = bones(b)
	var o: Array = []
	for q in [[7, 8, 9], [15, 16, 17], [10, 11, 12], [18, 19, 20]]:
		var j: Array = [_joint(bn, q[0]), _joint(bn, q[1]), _joint(bn, q[2])]
		var arm: bool = q[0] in [7, 15]
		# بعد الرسغ أو الكاحل: يكمل بنفس الاتجاه
		j.append(j[2] + (j[2] - j[1]).normalized() * (0.10 if arm else 0.03))
		var ax: Vector3 = (j[2] - j[0]).normalized()
		var e1: Vector3 = ax.cross(Vector3.BACK).normalized()
		var len: float = j[0].distance_to(j[1]) + j[1].distance_to(j[2]) + j[2].distance_to(j[3])
		var m := PackedFloat32Array()
		m.resize((int(len / RING) + 2) * SEC)
		m.fill(9.0)
		o.append({"j": j, "e1": e1, "e2": ax.cross(e1), "m": m, "n": int(len / RING) + 2, "fore": q[1], "arm": arm, "from": 0.10 if arm else 0.16, "w": j[0].distance_to(j[1]) + j[1].distance_to(j[2])})
	return o


# [المسافة على الطرف، القطاع، البعد عن العظم، أقرب نقطة بالعظم]
static func _along(L: Dictionary, p: Vector3) -> Array:
	var bd: float = 9.0
	var a: float = 0.0
	var c := Vector3.ZERO
	var s: float = 0.0
	for i in 3:
		var u: Vector3 = L["j"][i]
		var d: Vector3 = (L["j"][i + 1] as Vector3) - u
		var ln: float = d.length()
		var t: float = clampf((p - u).dot(d) / (ln * ln), 0.0, 1.0)
		var q: Vector3 = u + d * t
		var ds: float = p.distance_squared_to(q)
		if ds < bd:
			bd = ds
			a = s + ln * t
			c = q
		s += ln
	var v: Vector3 = p - c
	return [a, int(floor((atan2(v.dot(L["e2"]), v.dot(L["e1"])) + PI) / TAU * SEC)) % SEC, sqrt(bd), c]


static func _wrap(limb: Array, a: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for L in limb:
		var lf: bool = L["j"][0].x > 0.0
		var m: PackedFloat32Array = L["m"]
		var top: float = L["j"][0].y + 0.12
		for i in range(0, ix.size(), 3):
			var p0: Vector3 = v[ix[i]]
			if (p0.x > 0.0) != lf or p0.y > top or absf(p0.x) < absf(L["j"][0].x) * (1.0 if L["arm"] else 0.15):
				continue
			var p1: Vector3 = v[ix[i + 1]]
			var p2: Vector3 = v[ix[i + 2]]
			var big: bool = p0.distance_squared_to(p1) > 0.0003 or p1.distance_squared_to(p2) > 0.0003 or p2.distance_squared_to(p0) > 0.0003
			for p in ([p0, p1, p2, (p0 + p1) * 0.5, (p1 + p2) * 0.5, (p2 + p0) * 0.5, (p0 + p1 + p2) / 3.0] if big else [p0, (p1 + p2) * 0.5]):
				var q: Array = _along(L, p)
				if q[2] > (0.13 if L["arm"] else 0.24):
					continue
				var k: int = int(q[0] / RING) * SEC + int(q[1])
				m[k] = minf(m[k], q[2])
		L["m"] = m


# الجذع: كل جلد مغطى بالثوب من كل جهاته ينشال، حتى ما يطلع من القماش (الصدر، الظهر، الخصر)
const BR := 80
const BS := 40


static func _cell(p: Vector3) -> int:
	return clampi(int((p.y - 0.75) / 0.0125), 0, BR - 1) * BS + int((atan2(p.x, p.z - 0.01) + PI) / TAU * BS) % BS


static func _shell(body: PackedByteArray, a: Array) -> void:
	if body.is_empty():
		return
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, ix.size(), 3):
		var p0: Vector3 = v[ix[i]]
		if absf(p0.x) > 0.21 or p0.y < 0.75:
			continue
		var p1: Vector3 = v[ix[i + 1]]
		var p2: Vector3 = v[ix[i + 2]]
		body[_cell(p0)] = 1
		for t in [0.25, 0.5, 0.75]:
			body[_cell(p0.lerp(p1, t))] = 1
			body[_cell(p1.lerp(p2, t))] = 1
			body[_cell(p2.lerp(p0, t))] = 1
		body[_cell((p0 + p1 + p2) / 3.0)] = 1
		if p0.distance_squared_to(p1) + p1.distance_squared_to(p2) > 0.0025:
			for t in 8:
				for q in 8 - t:
					body[_cell(p0 + (p1 - p0) * (t / 7.0) + (p2 - p0) * (q / 7.0))] = 1


static func _bare(body: PackedByteArray, v: PackedVector3Array, hid: PackedByteArray) -> void:
	if body.is_empty():
		return
	var deep := PackedByteArray()
	deep.resize(BR * BS)
	for r in range(3, BR - 3):
		for s in BS:
			var n: int = 0
			for y in range(-3, 4):
				for x in range(-2, 3):
					n += body[(r + y) * BS + (s + x + BS) % BS]
			deep[r * BS + s] = 1 if n >= (33 if r < 40 else 35) else 0
	for i in v.size():
		var p: Vector3 = v[i]
		if hid[i] == 0 and absf(p.x) < 0.17 and p.y > 0.80 and p.y < 1.33 and deep[_cell(p)] == 1:
			hid[i] = 1


# رگبة الجزمة تدخل جوّه البنطرون بدل ما تطلع منه
static func _tuck(limb: Array, v: PackedVector3Array, gap: float) -> void:
	for L in limb:
		if L["arm"]:
			continue
		var m: PackedFloat32Array = L["m"]
		var lf: bool = L["j"][0].x > 0.0
		for i in v.size():
			var p: Vector3 = v[i]
			if (p.x > 0.0) != lf:
				continue
			var q: Array = _along(L, p)
			var up: float = L["w"] - 0.015 - q[0]
			if up < 0.0:
				continue
			var r: int = int(q[0] / RING)
			var c: float = 9.0
			for z in [r - 1, r, r + 1]:
				for s in [q[1], (int(q[1]) + 1) % SEC, (int(q[1]) + SEC - 1) % SEC]:
					if z >= 0 and z < L["n"]:
						c = minf(c, m[z * SEC + s])
			c -= gap
			if c < 8.0 and q[2] > c:
				v[i] = (q[3] as Vector3) + (p - (q[3] as Vector3)) * (maxf(lerpf(q[2], c, minf(up / 0.02, 1.0)), 0.015) / q[2])


static func _cuffs(limb: Array, v: PackedVector3Array, hid: PackedByteArray, more: float) -> Dictionary:
	var o: Dictionary = {"v": {}, "b": {}}
	for L in limb:
		if more > 0.0 and not L["arm"]:
			continue
		var m0: PackedFloat32Array = L["m"]
		var n: int = L["n"]
		# فراغات الخريطة بين نقاط القماش المتباعدة تنسد من الجيران
		var m: PackedFloat32Array = m0.duplicate()
		for r in range(1, n - 1):
			for s in SEC:
				if m0[r * SEC + s] > 8.0:
					var up: float = m0[(r - 1) * SEC + s]
					var dn: float = m0[(r + 1) * SEC + s]
					var sl: float = m0[r * SEC + (s + 1) % SEC]
					var sr: float = m0[r * SEC + (s + SEC - 1) % SEC]
					if up < 8.0 and dn < 8.0:
						m[r * SEC + s] = minf(up, dn)
					elif sl < 8.0 and sr < 8.0:
						m[r * SEC + s] = minf(sl, sr)
		if not Array(m).any(func(z: float) -> bool: return z < 8.0):
			continue
		var lf: bool = L["j"][0].x > 0.0
		for i in v.size():
			var p: Vector3 = v[i]
			if (p.x > 0.0) != lf or p.y > L["j"][0].y + 0.05 or L["arm"] and absf(p.x) < absf(L["j"][0].x) or not L["arm"] and p.y < L["j"][3].y:
				continue
			var q: Array = _along(L, p)
			if q[0] < L["from"] or q[2] > (0.10 if L["arm"] else 0.16):
				continue
			var r: int = int(q[0] / RING)
			var s: int = q[1]
			if m[r * SEC + s] > 8.0:
				# مكشوف: يبين، إلا إذا الثوب واسع وبعيد عنه (دشداشة، عباية)
				if hid[i] > 0:
					for z in range(-3, 4):
						if r + z >= 0 and r + z < n and m[(r + z) * SEC + s] < 8.0:
							hid[i] = 0
							break
				continue
			# أقرب مكان مكشوف على نفس الخط
			var d: int = 99
			for z in range(1, DEEP + 1):
				if r + z < n and m[(r + z) * SEC + s] > 8.0 or r - z >= 0 and (r - z) * RING > L["from"] and m[(r - z) * SEC + s] > 8.0:
					d = z
					break
			if d > DEEP:
				hid[i] = 1
				continue
			# جوّه الحذاء ما يحتاج يبين شي
			if not L["arm"] and q[0] > L["w"] - 0.03:
				continue
			hid[i] = 0
			var lim: float = minf(m[r * SEC + s], minf(m[maxi(r - 1, 0) * SEC + s], m[mini(r + 1, n - 1) * SEC + s])) - (0.0025 if d < 2 else 0.0045) - (more if L["arm"] else more * 2.0)
			if q[2] > lim:
				o["v"][i] = (q[3] as Vector3) + (p - (q[3] as Vector3)) * (maxf(lim, 0.012) / q[2])
			if L["arm"] and q[0] < L["w"] + 0.004:
				o["b"][i] = L["fore"] if q[0] > L["w"] * 0.62 else -1
		for i in o["b"].keys():
			if int(o["b"][i]) < 0:
				o["b"].erase(i)
	return o


# الصورة: k=0 كاملة لشخصيتك، 1 نص الحجم للباقين
static func _image(t: String, k: int) -> void:
	var key: String = "%s|%d" % [t, k]
	lk.lock()
	var has: bool = texs.has(key)
	lk.unlock()
	if has:
		return
	var im := Image.new()
	im.load_webp_from_buffer(_bytes(H["t"][t]))
	lk.lock()
	raw.erase(int(H["t"][t][0]))
	lk.unlock()
	# 2048 غير مضغوطة تاكل 22 ميگا للقطعة. الجلد مالتك بس يبقى كامل
	if k == 1 and im.get_width() > 512 or k == 0 and im.get_width() > 1024 and not t.begins_with("skin"):
		im.shrink_x2()
	im.generate_mipmaps()
	lk.lock()
	if not texs.has(key):
		texs[key] = im
	lk.unlock()


static var used: Dictionary = {}
static var use_n: int = 0


# الصور الي بعد محد يستعملها تنشال من الذاكرة. الي ملبوسة هسه تبقى لأن صاحبها ماسكها
static func trim() -> void:
	if texs.size() <= 34:
		return
	var l: Array = used.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return used[a] < used[b])
	lk.lock()
	for key in l:
		if texs.size() <= 24:
			break
		if use_n - int(used[key]) < 14:
			break
		texs.erase(key)
		used.erase(key)
		var p: PackedStringArray = key.split("|")
		for m in mats.keys():
			if m.begins_with(p[0] + "|") and m.split("|")[2] == p[1]:
				mats.erase(m)
	lk.unlock()


static func _tex(t: String, k: int) -> Texture2D:
	var key: String = "%s|%d" % [t, k]
	use_n += 1
	used[key] = use_n
	_image(t, k)
	lk.lock()
	if texs[key] is Image:
		texs[key] = ImageTexture.create_from_image(texs[key])
	var r: Texture2D = texs[key]
	lk.unlock()
	return r


static func _mat(q: Array, t: String, p: Dictionary, w: Dictionary, k: int) -> ShaderMaterial:
	var slot: String = str(p["slot"])
	var bd: String = str(w.get("beard", ""))
	var hc: String = str(w.get("hc", "1b1512"))
	var ba: float = {"full": 0.92, "stub": 0.42, "beard_goatee": 0.25, "beard_short": 0.7}.get(bd, 0.0)
	var key: String = "%s|%s|%d|%s" % [t, q[1], k, (bd + hc) if slot == "skin" else slot]
	if mats.has(key):
		use_n += 1
		used["%s|%d" % [t, k]] = use_n
		return mats[key]
	var kind: String = "skin" if slot == "skin" else ("cut" if p["cut"] else "cloth")
	if not sh.has(kind):
		var s := Shader.new()
		s.code = SKIN if kind == "skin" else CLOTH.replace("//CUT", CUT if kind == "cut" else "")
		sh[kind] = s
	var m := ShaderMaterial.new()
	m.shader = sh[kind]
	if t != "":
		m.set_shader_parameter("tex", _tex(t, k))
	if slot == "skin":
		m.set_shader_parameter("hairy", _tex("beard", 1))
		var c: Color = Color(hc).srgb_to_linear()
		m.set_shader_parameter("beard", Vector4(c.r, c.g, c.b, ba))
	else:
		if str(q[1]) != "":
			var c: Color = Color(str(q[1])).srgb_to_linear()
			m.set_shader_parameter("dye", Vector4(c.r, c.g, c.b, 1.0))
			m.set_shader_parameter("lum", float(p["lum"]) if t != "" else 1.0)
		var z: Array = {"eyes": [0.12, 0.6], "hair": [0.5, 0.35], "shoes": [0.55, 0.4], "helm": [0.25, 0.5], "glass": [0.3, 0.5]}.get(slot, [0.88, 0.22])
		m.set_shader_parameter("rough", z[0])
		m.set_shader_parameter("spec", z[1])
	mats[key] = m
	return m


static func _make(w: Dictionary, lv: int, r: Dictionary) -> ArrayMesh:
	var am := ArrayMesh.new()
	var k: int = 0 if lv == 0 and bool(w.get("me", false)) else 1
	for q in r["l"]:
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[0])
		am.surface_set_material(am.get_surface_count() - 1, _mat(q[1], q[2], q[3], w, k))
	# القطع القديمة الي بدون صورة: شفقات وخوذ وجنط ونظارات
	if lv < 2:
		_old(am, w)
	am.custom_aabb = AABB(Vector3(-1.1, -0.3, -1.1), Vector3(2.2, 2.7, 2.2))
	return am


static func _old(am: ArrayMesh, w: Dictionary) -> void:
	var hat: String = str(w.get("hat", ""))
	var gl: String = str(w.get("glass", ""))
	var bag: String = str(w.get("bag", ""))
	if hat == "" and gl == "" and bag == "":
		return
	if not Fit._load():
		return
	if Fit.sh2 == null:
		Fit.sh2 = Shader.new()
		Fit.sh2.code = Fit.CODE2
	var b: String = str(w["b"])
	var hd: Array = H["hd"][b.left(1)]
	var fc: Dictionary = w.get("face", {})
	var wd: float = 1.0 + 0.06 * float(fc.get("headWidth", 0.0))
	var j: Vector3 = _joint(bones(b), 5)
	var ey: float = float(hd[0])
	var hw: float = float(hd[2]) * wd
	var dz: float = (float(hd[3]) - float(hd[4])) / 2.0
	var mid: Vector3 = j + Vector3(0, ey, (float(hd[3]) + float(hd[4])) / 2.0 - 0.004)
	var helm: bool = hat.begins_with("helm")
	if hat != "" and not H["p"].has(hat):
		if helm:
			Fit._thing(am, hat, mid + Vector3(0, -0.022, 0.012), Vector3(hw * 1.13, 0.128, dz * 1.10), 5)
		else:
			Fit._thing(am, hat, mid + Vector3(0, 0.040, 0), Vector3(hw * 1.06 + 0.008, float(hd[5]) - ey - 0.040 + 0.012, dz * 1.03 + 0.009), 5)
	if gl != "" and not helm and not H["p"].has(gl):
		Fit._thing(am, gl, j + Vector3(0, ey + 0.002, float(hd[1]) + 0.016), Vector3(maxf(1.0, (hw + 0.004) / 0.077), 1, 1), 5)
	if bag != "":
		var bo: Vector3 = _joint(bones(b), 3) + Vector3(0, 0.03, -0.095)
		Fit._thing(am, bag, bo, Vector3.ONE, 3)


# الشخصية جاهزة؟ now: لازم هسه (اللاعب والقوائم)، وإلا تنبني بالخلف وترجع null
static func mesh(w: Dictionary, lv: int, now: bool) -> ArrayMesh:
	ok()
	var key: String = "%d|%s" % [lv, w]
	if meshes.has(key):
		order.erase(key)
		order.append(key)
		return meshes[key]
	var r: Dictionary = {}
	if wait.has(key):
		var j: Dictionary = wait[key]
		if not now and not WorkerThreadPool.is_task_completed(j["id"]):
			return null
		WorkerThreadPool.wait_for_task_completion(j["id"])
		r = j["r"]
		wait.erase(key)
	elif now:
		r = _work(w, lv)
	else:
		# الي خلص وما رجع صاحبه عليه ينشال، حتى ما يسد الدور على الباقين
		for z in wait.keys():
			if WorkerThreadPool.is_task_completed(wait[z]["id"]):
				WorkerThreadPool.wait_for_task_completion(wait[z]["id"])
				wait.erase(z)
				break
		if wait.size() >= 2 and not w.has("me"):
			return null
		var j: Dictionary = {"r": {}}
		var c: Dictionary = w.duplicate(true)
		j["id"] = WorkerThreadPool.add_task(func() -> void: j["r"].merge(_work(c, lv)))
		wait[key] = j
		return null
	var m: ArrayMesh = _make(w, lv, r)
	meshes[key] = m
	order.append(key)
	# شكل اللاعب نفسه يبقى محفوظ: إعادة بنائه وهو يسوق كانت توگف اللعبة ثواني
	if order.size() > 32:
		var mine: Array = order.filter(func(z: String) -> bool: return z.contains("\"me\": true"))
		var out: String = str(mine[0]) if mine.size() > 8 else ""
		if out == "":
			for z in order:
				if not z in mine:
					out = z
					break
		order.erase(out)
		meshes.erase(out)
	trim()
	return m


# شخص عشوائي للشارع
static func anyone(i: int) -> Dictionary:
	ok()
	var r := RandomNumberGenerator.new()
	r.seed = i * 7919 + 13
	var p := func(l: Array) -> Variant: return l[r.randi() % l.size()]
	var girl: bool = r.randf() < 0.32
	var w: Dictionary = {"b": p.call(["f0", "f0", "f1", "f2"] if girl else ["m0", "m0", "m1", "m2", "m3"]), "eye": p.call(["brown", "brown", "brownlight", "green"]), "hc": p.call(["17120f", "17120f", "241a14", "2f211a", "3a281d"]), "face": {}}
	w["skin"] = ("f" if girl else "m") + str(p.call([1, 1, 2, 2, 0, 3]))
	for q in ["noseWidth", "noseLength", "noseHump", "headWidth", "headLength", "chinWidth", "lips", "eyeSize", "cheekbones"]:
		w["face"][q] = snappedf(r.randf_range(-0.7, 0.7), 0.1)
	if girl and r.randf() < 0.45:
		w["hair"] = "long01"
		w["brow"] = p.call(["eyebrow008", "eyebrow009", "eyebrow012"])
		w["top"] = "abaya"
		w["topc"] = p.call(["", "", "141f38", "3a1420"])
		w["bot"] = ""
		w["hat"] = "hijab"
		w["hatc"] = p.call(["17181b", "17181b", "c9b79a", "3d5878"])
		w["shoes"] = "shoes04"
	elif girl:
		w["hair"] = p.call(["long01", "ponytail01", "braid01", "bob01", "bob02", "cortu_straight_bangs"])
		w["brow"] = p.call(["eyebrow008", "eyebrow009", "eyebrow012"])
		w["top"] = p.call(["female_casualsuit01_top", "toigo_fisherman_sweater", "female_elegantsuit01_top", "toigo_basic_tucked_t-shirt"])
		w["bot"] = p.call(["female_casualsuit01_bot", "female_casualsuit01_bot", "toigo_wool_pants", "toigo_long_full_skirt"])
		w["shoes"] = p.call(["shoes02", "toigo_ankle_boots_female", "shoes05"])
		w["topc"] = p.call(["", "", "8b2e3c", "2d4a6b", "d8cfc0", "3c5a45"])
		w["botc"] = p.call(["", "", "22304a", "23262b"]) if w["bot"] != "toigo_long_full_skirt" else ""
	else:
		w["hair"] = p.call(["short01", "short02", "short04", "short04", "culturalibre_hair_05", "short03", "", "cortu_short_messy_hair"])
		w["brow"] = p.call(["eyebrow001", "eyebrow002", "eyebrow003", "eyebrow004"])
		w["beard"] = p.call(["", "full", "full", "stub", "stub", "beard_short"])
		w["top"] = p.call(["male_casualsuit02_top", "male_casualsuit03_top", "male_casualsuit04_top", "male_casualsuit04_top", "male_casualsuit05_top", "male_casualsuit06_top", "namuhekam_male_polo_shirt", "male_elegantsuit01_top"])
		w["bot"] = p.call(["male_casualsuit02_bot", "male_casualsuit04_bot", "toigo_wool_pants", "male_elegantsuit01_bot"])
		w["shoes"] = p.call(["shoes01", "shoes02", "shoes04", "shoes05", "toigo_ankle_boots_male"])
		w["topc"] = p.call(["", "", "1d1f23", "7d838b", "6b1a28", "2b5fa8", "5b6340"]) if not w["top"] in ["male_casualsuit05_top", "male_elegantsuit01_top", "male_casualsuit03_top"] else ""
		w["botc"] = p.call(["", "", "22304a", "23262b", "6d6a60"]) if w["bot"] != "male_elegantsuit01_bot" else ""
		if r.randf() < 0.22:
			w["top"] = "dish"
			w["topc"] = p.call(["f2f2ee", "f2f2ee", "c9b48c", "8d8f92", "24334d"])
			w["bot"] = ""
			w["shoes"] = "shoes04"
			if r.randf() < 0.65:
				w["hat"] = p.call(["shem_r", "shem_b", "ghutra"])
				if w["hat"] == "ghutra":
					w["hatc"] = "f4f4f2"
		if w["top"] == "male_elegantsuit01_top":
			w["bot"] = "male_elegantsuit01_bot"
			w["botc"] = ""
		if r.randf() < 0.12:
			w["glass"] = "spamrakuen_tbm_glasses_frames_01"
		if r.randf() < 0.10:
			w["face"]["old"] = 0.8
			w["skin"] = "m" + str(p.call([1, 2])) + "o"
			w["hc"] = p.call(["6d6a66", "8e8a86"])
	if r.randf() < 0.15:
		w["face"]["afr"] = 0.8
		w["skin"] = ("f" if girl else "m") + str(p.call([3, 4]))
	return w
