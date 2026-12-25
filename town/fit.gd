extends RefCounted
# الملابس: وجه الشخصية ثابت، والطقم يتبدل عليه. الراس من شخصية والجسم من شخصية، بنفس الهيكل.
# fit.bin: تقسيم كل شخصية (راس، شعر، فوگاني، تحتاني، جلد) والشفقات والنظارات والجنط

static var H: Dictionary = {}
static var B := PackedByteArray()
static var meshes: Dictionary = {}
static var mats: Dictionary = {}
static var pcs: Dictionary = {}
static var sh: Shader
static var sh2: Shader
const HAT_CUT := 0.030

const CODE := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D xt : filter_linear_mipmap_anisotropic;
uniform vec3 gain = vec3(1.0);
uniform vec4 dye = vec4(1.0, 1.0, 1.0, 0.0);
uniform float lum = 0.2;
uniform float thin = 0.0;
void vertex() {
	VERTEX -= NORMAL * thin;
	float w = UV.x * 2560.0;
	float a = w < 1024.0 ? 0.0 : (w < 2048.0 ? 1024.0 : 2048.0);
	float z = w < 2048.0 ? 1024.0 : 512.0;
	UV.x = (a + 16.0 + (w - a) / z * (z - 32.0)) / 2560.0;
}
void fragment() {
	vec4 c = texture(tex, UV);
	vec4 x = texture(xt, UV);
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) { n = -n; }
	vec3 px = dFdx(VERTEX); vec3 py = dFdy(VERTEX);
	vec2 ux = dFdx(UV); vec2 uy = dFdy(UV);
	vec3 a = cross(py, n); vec3 b = cross(n, px);
	vec3 t = a * ux.x + b * uy.x;
	vec3 bt = a * ux.y + b * uy.y;
	float k = inversesqrt(max(max(dot(t, t), dot(bt, bt)), 1e-12));
	vec3 m = vec3(x.rg * 2.0 - 1.0, 0.0);
	m.z = sqrt(max(0.05, 1.0 - dot(m.xy, m.xy)));
	NORMAL = normalize(t * k * m.x * 1.25 - bt * k * m.y * 1.25 + n * m.z);
	float l = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 d = dye.rgb * clamp(pow(l / max(lum, 0.004), 0.8), 0.25, 2.0);
	ALBEDO = mix(c.rgb * gain, d, dye.a);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	float s = clamp(x.b * 5.0, 0.0, 1.0);
	ROUGHNESS = mix(0.88, 0.45, s);
	SPECULAR = mix(0.22, 0.5, s);
}
"
const CODE2 := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = COLOR.a;
	SPECULAR = 0.5;
}
"


static func _load() -> bool:
	if not H.is_empty():
		return true
	var f := FileAccess.open("res://data/fit.bin", FileAccess.READ)
	if f == null:
		return false
	var a: int = f.get_32()
	var b: int = f.get_32()
	var c: int = f.get_32()
	H = JSON.parse_string(f.get_buffer(a).get_string_from_utf8())
	B = f.get_buffer(b).decompress(c, FileAccess.COMPRESSION_DEFLATE)
	return true


static func ok(av: String, f: Dictionary) -> bool:
	return _load() and H["k"].has(av) and H["k"].has(str(f.get("hd", av)))


static func _ix(q: Array) -> PackedInt32Array:
	return B.slice(int(q[0]), int(q[0]) + int(q[1]) * 4).to_int32_array()


static func _mat(k: String, gain: Vector3, dye: String, lum: float, thin: float) -> ShaderMaterial:
	var key: String = "%s|%s|%s|%.3f" % [k, gain, dye, thin]
	if mats.has(key):
		return mats[key]
	if sh == null:
		sh = Shader.new()
		sh.code = CODE
		sh2 = Shader.new()
		sh2.code = CODE2
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", load("res://data/pp_%s.png" % k))
	m.set_shader_parameter("xt", load("res://data/pp_%s_x.png" % k))
	m.set_shader_parameter("gain", gain)
	if dye != "":
		var c: Color = Color(dye).srgb_to_linear()
		m.set_shader_parameter("dye", Vector4(c.r, c.g, c.b, 1.0))
		m.set_shader_parameter("lum", lum)
	m.set_shader_parameter("thin", thin)
	mats[key] = m
	return m


# قطعة من مجسم موجود: بس المثلثات المطلوبة، ونقاطها بدون الزايد
static func _piece(am: ArrayMesh, a: Array, ix: PackedInt32Array, off: Vector3, m: Material, ck: String = "", at: PackedVector3Array = PackedVector3Array()) -> void:
	if ix.is_empty():
		return
	# نفس القطعة ما تنحسب مرتين
	if ck != "" and pcs.has(ck):
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pcs[ck])
		am.surface_set_material(am.get_surface_count() - 1, m)
		return
	var mp: Dictionary = {}
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var ni := PackedInt32Array()
	ni.resize(ix.size())
	var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var au: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ab: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var aw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in ix.size():
		var q: int = ix[i]
		var k: int = mp.get(q, -1)
		if k < 0:
			k = v.size()
			mp[q] = k
			v.append((av[q] if at.is_empty() else at[k]) + off)
			n.append(an[q])
			u.append(au[q])
			for j in range(q * 4, q * 4 + 4):
				b.append(ab[j])
				w.append(aw[j])
		ni[i] = k
	var o: Array = []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = v
	o[Mesh.ARRAY_NORMAL] = n
	o[Mesh.ARRAY_TEX_UV] = u
	o[Mesh.ARRAY_BONES] = b
	o[Mesh.ARRAY_WEIGHTS] = w
	o[Mesh.ARRAY_INDEX] = ni
	if ck != "":
		pcs[ck] = o
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
	am.surface_set_material(am.get_surface_count() - 1, m)


static func _thing(am: ArrayMesh, k: String, at: Vector3, z: Vector3, bone: int) -> void:
	if not H["a"].has(k):
		return
	var q: Dictionary = H["a"][k]
	var o: int = int(q["o"])
	var nv: int = int(q["nv"])
	var v: PackedVector3Array = B.slice(o, o + nv * 12).to_vector3_array()
	var n: PackedVector3Array = B.slice(o + nv * 12, o + nv * 24).to_vector3_array()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	for i in nv:
		v[i] = at + v[i] * z
		n[i] = (n[i] / z).normalized()
		b.append_array([bone, 0, 0, 0])
		w.append_array([1.0, 0.0, 0.0, 0.0])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = B.slice(o + nv * 24, o + nv * 40).to_color_array()
	a[Mesh.ARRAY_BONES] = b
	a[Mesh.ARRAY_WEIGHTS] = w
	a[Mesh.ARRAY_INDEX] = B.slice(o + nv * 40, o + nv * 40 + int(q["ni"]) * 4).to_int32_array()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var key: String = "thing"
	if not mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = sh2
		mats[key] = m
	am.surface_set_material(am.get_surface_count() - 1, mats[key])


static func _joint(bn: Array, i: int) -> Vector3:
	var o := Vector3.ZERO
	while i >= 0:
		o += Vector3(bn[i][2], bn[i][3], bn[i][4])
		i = int(bn[i][1])
	return o


# arr: دالة ترجع مصفوفات الشخصية بالدقة المطلوبة، bones: عظامها
static func mesh(av: String, f: Dictionary, lv: int, arr: Callable, bones: Callable) -> ArrayMesh:
	_load()
	var key: String = "%s|%d|%s" % [av, lv, f]
	if meshes.has(key):
		return meshes[key]
	var hd: String = str(f.get("hd", av))
	var qa: Dictionary = H["k"][hd]
	var qb: Dictionary = H["k"][av]
	var ga: Dictionary = qa["l"][lv]
	var gb: Dictionary = qb["l"][lv]
	var ba: Array = arr.call("av_" + av, lv)
	var bb: Array = bones.call("av_" + av)
	var ha: Array = ba if hd == av else arr.call("av_" + hd, lv)
	var hb: Array = bones.call("av_" + hd)
	var off: Vector3 = _joint(bb, 4) - _joint(hb, 4)
	var am := ArrayMesh.new()
	var hat: String = str(f.get("hat", ""))
	var helm: bool = hat.begins_with("helm")
	var d: Array = qa["d"]
	var ey: float = d[0]
	var hm: ShaderMaterial = _mat(hd, Vector3.ONE, "", 0.2, 0.0)
	var hi: PackedInt32Array = _ix(ga["head"])
	var hr: PackedInt32Array = _ix(ga["face"])
	hr.append_array(_ix(ga["hair"]))
	if hat != "":
		var lim: float = ey - 0.05 if helm else ey + HAT_CUT
		var vv: PackedVector3Array = ha[Mesh.ARRAY_VERTEX]
		var o := PackedInt32Array()
		# خوذة العامل تنشال من يلبس شفقة
		var own: Dictionary = {}
		if hd == "x11":
			for q in _ix(ga["acc"]):
				own[q] = true
		for i in range(0, hr.size(), 3):
			if own.has(hr[i]):
				continue
			if (vv[hr[i]].y + vv[hr[i + 1]].y + vv[hr[i + 2]].y) / 3.0 < lim:
				o.append(hr[i])
				o.append(hr[i + 1])
				o.append(hr[i + 2])
		hr = o
	hi.append_array(hr)
	_piece(am, ha, hi, off, hm, "%s|%s|%d|%d" % [av, hd, lv, 0 if hat == "" else (2 if helm else 1)])
	var lu: Array = qb["lum"]
	_piece(am, ba, _ix(gb["top"]), Vector3.ZERO, _mat(av, Vector3.ONE, str(f.get("top", "")), lu[0], 0.0), "t%s%d" % [av, lv])
	_piece(am, ba, _ix(gb["bot"]), Vector3.ZERO, _mat(av, Vector3.ONE, str(f.get("bot", "")), lu[1], 0.0), "b%s%d" % [av, lv])
	var tf: Array = qa["tone"][0]
	var tb: Array = qb["tone"][1]
	var gn := Vector3.ONE
	if hd != av:
		gn = Vector3(clampf(tf[0] / maxf(tb[0], 0.01), 0.35, 2.6), clampf(tf[1] / maxf(tb[1], 0.01), 0.35, 2.6), clampf(tf[2] / maxf(tb[2], 0.01), 0.35, 2.6))
	_piece(am, ba, _ix(gb["limb"]), Vector3.ZERO, _mat(av, gn, "", 0.2, 0.005), "s%s%d" % [av, lv])
	# الصدر والرگبة من نفس صورة الوجه، فلونها يتعدل ويه الوجه مو ويه الإيدين
	var tc: Array = qb["tone"][0]
	var gc := Vector3.ONE
	if hd != av:
		gc = Vector3(clampf(tf[0] / maxf(tc[0], 0.01), 0.2, 5.0), clampf(tf[1] / maxf(tc[1], 0.01), 0.2, 5.0), clampf(tf[2] / maxf(tc[2], 0.01), 0.2, 5.0))
		if lv < 2:
			_thing(am, "neck_" + hd, _joint(bb, 4), Vector3.ONE, 4)
	_piece(am, ba, _ix(gb["chest"]), Vector3.ZERO, _mat(av, gc, "", 0.2, 0.003), "c%s%d" % [av, lv])
	if lv < 2:
		var mid := Vector3(0, ey, (float(d[3]) + float(d[4])) / 2.0 - 0.004) + off
		var hw: float = d[2]
		var dz: float = (float(d[3]) - float(d[4])) / 2.0
		if hat != "":
			if helm:
				_thing(am, hat, mid + Vector3(0, -0.022, 0.012), Vector3(hw * 1.13, 0.128, dz * 1.10), 5)
			else:
				_thing(am, hat, mid + Vector3(0, 0.040, 0), Vector3(hw * 1.06 + 0.008, float(d[5]) - ey - 0.040 + 0.012, dz * 1.03 + 0.009), 5)
		if str(f.get("glass", "")) != "" and not helm:
			_thing(am, str(f["glass"]), Vector3(0, ey + 0.002, float(d[1]) + 0.016) + off, Vector3(maxf(1.0, (hw + 0.004) / 0.077), 1, 1), 5)
		if str(f.get("mask", "")) != "" and not helm:
			var ma: Array = arr.call("av_x9", lv)
			var mq: Array = ga["mask"]
			var mp: PackedVector3Array = B.slice(int(mq[0]), int(mq[0]) + int(mq[1]) * 12).to_vector3_array()
			_piece(am, ma, _ix(H["k"]["x9"]["l"][lv]["acc"]), off, _mat("x9", Vector3.ONE, {"mask_black": "17191d", "mask_white": "eceef0"}.get(str(f["mask"]), ""), 0.45, 0.0), "", mp)
		if str(f.get("bag", "")) != "":
			var bo: Vector3 = _joint(bb, 3) + Vector3(0, 0.03, -0.075)
			_thing(am, str(f["bag"]), bo, Vector3.ONE, 3)
			_thing(am, "strap_" + av, bo, Vector3.ONE, 3)
	am.custom_aabb = AABB(Vector3(-1.1, -0.3, -1.1), Vector3(2.2, 2.7, 2.2))
	meshes[key] = am
	return am
