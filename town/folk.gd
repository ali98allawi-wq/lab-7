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
void fragment() {
	vec3 c = texture(tex, UV).rgb;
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
	return H["b"][b]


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
	if str(w.get("mask", "")) != "" and not hat.begins_with("helm"):
		l.append(["mask", str(w["mask"])])
	return l.filter(func(q: Array) -> bool: return H["p"].has(str(q[0])))


static func _arrays(p: Dictionary, k: String, w: Dictionary, lv: int, hid: PackedByteArray, dh: Vector3, lim: float) -> Array:
	var b: String = str(w["b"])
	var sx: String = b.left(1)
	var own: bool = p["v"].has(b)
	var v: PackedVector3Array = _bytes(p["v"][b] if own else p["v"][sx + "0"]).to_vector3_array()
	var n: PackedVector3Array = _bytes(p["n"][sx] if p["n"].has(sx) else p["n"][""]).to_vector3_array()
	var u: PackedVector2Array = _bytes(p["uv"]).to_vector2_array()
	var bi: PackedInt32Array = _bytes(p["bi"]).to_int32_array()
	var bw: PackedFloat32Array = _bytes(p["bw"]).to_float32_array()
	var ix: PackedInt32Array = _bytes(p["i"][lv]).to_int32_array()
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
	for q in l:
		var p: Dictionary = H["p"][q[0]]
		var lim: float = 99.0
		if hat != "" and p["slot"] == "hair":
			lim = jb.y + float(hd[0]) + 0.034
		var a: Array = _arrays(p, q[0], w, lv, hid, dh, lim)
		if a.is_empty():
			continue
		var t: String = str(p["tx"])
		if q[0] == "skin":
			t = "skin_" + str(w["skin"])
			_image("beard", 1)
		elif p["slot"] == "eyes":
			t = "eye_" + str(w.get("eye", "brown"))
		if t != "":
			_image(t, 0 if lv == 0 and bool(w.get("me", false)) else 1)
		out.append([a, q, t, p])
	return {"l": out}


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
	if k == 1 and im.get_width() > 512:
		im.shrink_x2()
	im.generate_mipmaps()
	lk.lock()
	if not texs.has(key):
		texs[key] = im
	lk.unlock()


static func _tex(t: String, k: int) -> Texture2D:
	var key: String = "%s|%d" % [t, k]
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
		Fit._thing(am, "strap_x7" if b.begins_with("m") else "strap_x3", bo, Vector3(1.04, 1.0, 1.10), 3)


# الشخصية جاهزة؟ now: لازم هسه (اللاعب والقوائم)، وإلا تنبني بالخلف وترجع null
static func mesh(w: Dictionary, lv: int, now: bool) -> ArrayMesh:
	ok()
	var key: String = "%d|%s" % [lv, w]
	if meshes.has(key):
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
	if order.size() > 60:
		meshes.erase(order.pop_front())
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
