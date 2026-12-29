extends Node3D
# المدينة: تنقرا جاهزة من data/city.bin و data/kit.bin. القطع القريبة بس تاخذ فيزياء

const Props = preload("res://props.gd")
const CH := 96.0
const SEA := -1.7
const KERB := 0.15

var kit: Dictionary = {}
var kdat: PackedByteArray
var J: Dictionary = {}
var dat: PackedByteArray
var meshes: Dictionary = {}
var shapes: Dictionary = {}
var mat: Dictionary = {}
var props: Props
var sun: DirectionalLight3D
var env: Environment
var skym: ShaderMaterial
var waterm: ShaderMaterial
# فيزياء القطع: مفتاح القطعة -> جسم
var live: Dictionary = {}
var solid: Dictionary = {}
# الي تنكسر: كل قطعة وأعمدتها
var poles: Dictionary = {}
var down: Array = []
var hh: PackedFloat32Array
var hw: int = 0
var hd: int = 0
var hour: float = 9.0
var night: float = 0.0
var lamps: Array = []
var bulbs: Array = []
var bulb_t: float = 0.0
var wet: float = 0.0
var cloud: float = 0.35
var quality: int = 2
var ranged: Array = []
var glow: Array = []

const KIT := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx%s;
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float night;
varying flat vec4 a;
varying flat vec4 b;
varying vec3 wp;
void vertex() { a = CUSTOM0; b = CUSTOM1; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hs(vec3 p) { return fract(sin(dot(p, vec3(12.98, 78.23, 37.71))) * 43758.5); }
void fragment() {
	vec4 t = texture(tex, vec3(UV, floor(b.x * 255.0 + 0.5)));
	vec3 c = t.rgb * pow(a.rgb, vec3(2.2));
	int f = int(b.z * 255.0 + 0.5);
	ROUGHNESS = a.a;
	METALLIC = b.y;
	SPECULAR = 0.4;
%s
	if (f == 1) {
		// زجاج: يعكس السما، وبالليل قسم من الغرف مضوية
		vec3 k = floor(wp / vec3(3.1, 3.3, 3.1));
		float on = step(0.56, hs(k));
		c *= 1.25;
		SPECULAR = 0.9;
		EMISSION = mix(vec3(1.0, 0.72, 0.38), vec3(0.75, 0.88, 1.0), step(0.8, hs(k + 3.0))) * on * night * (0.35 + 0.5 * hs(k + 7.0));
	} else if (f == 2) {
		EMISSION = c * (0.12 + night * 1.5);
	} else if (f == 3) {
		float d = step(dot(t.rgb, vec3(0.33)), 0.035);
		vec3 k = floor(wp / vec3(4.0, 3.3, 4.0));
		EMISSION = vec3(1.0, 0.75, 0.42) * d * step(0.56, hs(k)) * night * 0.5;
	}
	ALBEDO = c;
}
"
# مجسمات وجوهها مقلوبة بالأصل: تنرسم من الجهتين حتى ما تبين أرضيتها وسقوفها مفتوحة
const TWO := ["boat", "yacht", "gas", "office", "corp"]
const LEAF := "
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 0.05;
uniform float cut = 0.4;
uniform bool kit = false;
varying vec4 vc;
void vertex() {
	vc = kit ? vec4(pow(CUSTOM0.rgb, vec3(1.6)), CUSTOM1.a) : COLOR;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = sin(TIME * 1.3 + w.x * 0.35 + w.z * 0.27) + 0.5 * sin(TIME * 2.9 + w.x * 1.7 + w.y);
	VERTEX.x += a * sway * vc.a;
	VERTEX.z += a * sway * 0.6 * vc.a;
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * vc.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	float nd = -VERTEX.z;
	if (nd < 2.8 && fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584)))) > smoothstep(1.0, 2.8, nd)) { discard; }
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), 0.35));
	BACKLIGHT = c.rgb * 0.45;
	ROUGHNESS = 1.0;
}
"
const GROUND := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2DArray ga : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray gn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform float wet = 0.0;
const float SC[14] = {4.0, 4.0, 3.0, 3.0, 3.0, 4.0, 3.2, 3.0, 3.0, 1.0, 1.0, 5.0, 6.0, 9.0};
varying flat float lay;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	lay = floor(CUSTOM0.x * 255.0 + 0.5);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	vec3 t = abs(NORMAL.y) > 0.6 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(NORMAL.z, 0.0, -NORMAL.x) + vec3(1e-5, 0.0, 0.0));
	TANGENT = normalize(t - NORMAL * dot(t, NORMAL));
	BINORMAL = cross(NORMAL, TANGENT);
}
void fragment() {
	vec2 u = abs(wn.y) > 0.6 ? wp.xz : vec2(dot(wp, vec3(wn.z, 0.0, -wn.x)), -wp.y);
	vec3 nz = texture(noi, wp.xz * 0.021).rgb;
	float big = texture(noi, wp.xz * 0.0062).r;
	int l = int(lay + 0.5);
	vec3 c; vec3 n;
	float rough = 0.92; float bump = 1.0;
	if (l == 11) {
		float s = smoothstep(0.80, 0.62, wn.y + (nz.b - 0.5) * 0.18);
		float sand = smoothstep(0.55, -0.15, wp.y + (nz.b - 0.5) * 0.5);
		vec2 u1 = wp.xz / 5.0;
		vec3 g = mix(texture(ga, vec3(u1, 11.0)).rgb, texture(ga, vec3(u1.yx * 0.43 + 0.3, 11.0)).rgb, 0.5);
		g *= mix(vec3(0.92, 0.95, 0.80), vec3(1.14, 1.02, 0.80), smoothstep(0.35, 0.65, big));
		vec3 r = texture(ga, vec3(wp.xz / 11.0, 13.0)).rgb * vec3(1.0, 0.94, 0.86);
		c = mix(g, r, s);
		n = mix(texture(gn, vec3(u1, 11.0)).rgb, texture(gn, vec3(wp.xz / 11.0, 13.0)).rgb, s);
		vec3 sd = texture(ga, vec3(wp.xz / 3.5, 7.0)).rgb;
		// الرمل المبلول يم المي
		sd *= mix(1.0, 0.55, smoothstep(-0.9, -1.5, wp.y));
		c = mix(c, sd, sand);
		n = mix(n, texture(gn, vec3(wp.xz / 3.5, 7.0)).rgb, sand);
	} else {
		vec2 v = u / SC[l];
		c = texture(ga, vec3(v, lay)).rgb;
		n = texture(gn, vec3(v, lay)).rgb;
		if (l == 0 || l == 5 || l == 7) {
			vec2 u2 = mat2(vec2(0.829, 0.559), vec2(-0.559, 0.829)) * v * 0.61 + 0.37;
			float k = smoothstep(0.42, 0.58, nz.b);
			c = mix(c, texture(ga, vec3(u2, lay)).rgb, k);
			n = mix(n, texture(gn, vec3(u2, lay)).rgb, k);
		}
		c *= 1.0 + (big - 0.5) * (l == 0 ? 0.5 : 0.3);
		if (l == 0) { rough = 0.86; }
		if (l == 9 || l == 10) { rough = 0.45; bump = 0.0; }
		if (l == 8) { bump = 0.5; }
	}
	float w = wet * smoothstep(0.5, 0.9, wn.y);
	ALBEDO = c * COLOR.rgb * mix(1.0, 0.62, w);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = bump * mix(1.0, 0.35, w);
	ROUGHNESS = mix(rough, 0.22 + 0.3 * nz.b, w);
	SPECULAR = l == 0 ? 0.35 : 0.25;
}
"
const PAINT := "
shader_type spatial;
render_mode diffuse_burley, depth_draw_never;
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying flat vec3 col;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; col = pow(CUSTOM0.rgb, vec3(2.2)); VERTEX.y += 0.006 + 0.00035 * distance(wp, CAMERA_POSITION_WORLD); }
void fragment() {
	float n = texture(noi, wp.xz * 0.9).b * 0.6 + texture(noi, wp.xz * 0.13).b * 0.55;
	ALBEDO = col * 0.86;
	ALPHA = smoothstep(0.30, 0.48, n) * 0.94;
	ROUGHNESS = 0.75;
}
"
const WATER := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D wave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D deep : filter_linear, repeat_disable;
uniform vec4 box;
// مكان البلام واتجاهها: الماي ما ينرسم جواها
uniform vec4 hull[4];
global uniform float night;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }
void fragment() {
	vec2 p = wp.xz;
	for (int i = 0; i < 4; i++) {
		vec2 o = p - hull[i].xy;
		if (dot(o, o) < 9.0) {
			float z = dot(o, hull[i].zw);
			float x = abs(o.x * hull[i].w - o.y * hull[i].z);
			if (z > -2.0 && z < 1.0 && x < 0.72 - 0.26 * smoothstep(-1.0, -2.0, z) - 0.24 * smoothstep(0.0, 1.0, z)) { discard; }
		}
	}
	float far = smoothstep(30.0, 420.0, -VERTEX.z);
	vec3 a = texture(wave, p * 0.043 + vec2(TIME * 0.013, TIME * 0.007)).rgb;
	vec3 b = texture(wave, p.yx * 0.111 + vec2(-TIME * 0.021, TIME * 0.016)).rgb;
	vec3 e = texture(wave, p * 0.0067 + vec2(TIME * 0.002, -TIME * 0.003)).rgb;
	vec3 n = normalize(vec3((a.xy + b.xy + e.xy) / 3.0 * 2.0 - 1.0, 1.0));
	float h = texture(deep, (p - box.xy) / box.zw).r;
	float d = clamp((-1.7 - h) / 5.0, 0.0, 1.0);
	vec3 c = mix(vec3(0.13, 0.32, 0.31), vec3(0.018, 0.085, 0.125), smoothstep(0.0, 0.8, d));
	// رغوة تروح وتجي على الساحل
	float sh = -1.7 - h;
	float w = sin(sh * 5.0 + TIME * 0.8 + (a.r - 0.5) * 5.0) * 0.5 + 0.5;
	float foam = smoothstep(0.75, 0.0, sh) * smoothstep(0.55, 0.95, w + (b.g - 0.5) * 0.9) + smoothstep(0.16, 0.02, sh) * 0.6;
	ALBEDO = mix(c, vec3(0.85), clamp(foam, 0.0, 1.0) * 0.85);
	NORMAL_MAP = vec3(n.xy * mix(1.0, 0.45, far) * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.55;
	ROUGHNESS = mix(0.07, 0.22, far) + foam * 0.5;
	SPECULAR = 0.6;
}
"
const SKY := "
shader_type sky;
global uniform float sky_t;
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.13, 0.30, 0.62);
uniform vec3 mid : source_color = vec3(0.33, 0.55, 0.80);
uniform vec3 low : source_color = vec3(0.70, 0.80, 0.90);
uniform vec3 glow : source_color = vec3(1.0, 0.86, 0.66);
uniform vec3 cl : source_color = vec3(0.95, 0.96, 0.98);
uniform vec3 sd = vec3(0.0, 1.0, 0.0);
uniform vec3 md = vec3(0.0, -1.0, 0.0);
uniform float cloud = 0.35;
uniform float stars = 0.0;
uniform float sunk = 1.0;
float hs(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void sky() {
	float y = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(low, mid, smoothstep(0.0, 0.17, y));
	c = mix(c, top, smoothstep(0.12, 0.72, y));
	float s = max(dot(EYEDIR, sd), 0.0);
	c += glow * (pow(s, 10.0) * 0.12 + pow(s, 200.0) * 0.5) * sunk;
	c = mix(c, glow * 0.75, pow(max(dot(normalize(vec3(EYEDIR.x, 0.0, EYEDIR.z)), normalize(vec3(sd.x, 0.0001, sd.z))), 0.0), 3.0) * smoothstep(0.35, 0.0, y) * smoothstep(0.42, 0.02, abs(sd.y)) * 0.65 * sunk);
	if (!AT_CUBEMAP_PASS && stars > 0.02 && EYEDIR.y > 0.0) {
		vec2 g = vec2(atan(EYEDIR.x, EYEDIR.z) * 60.0, EYEDIR.y * 95.0);
		vec2 id = floor(g);
		float r = hs(id);
		float d = length(fract(g) - 0.5 - (vec2(hs(id + 3.1), hs(id + 7.7)) - 0.5) * 0.6);
		c += vec3(0.9, 0.95, 1.0) * step(0.93, r) * smoothstep(0.11, 0.0, d) * (0.5 + 0.5 * sin(sky_t * 2.0 + r * 90.0)) * stars * smoothstep(0.0, 0.2, y);
	}
	float m = dot(EYEDIR, md);
	if (!AT_CUBEMAP_PASS && stars > 0.0) { c += vec3(0.95, 0.96, 0.90) * smoothstep(0.99955, 0.9997, m) * stars * 1.3 + vec3(0.3, 0.36, 0.45) * pow(max(m, 0.0), 260.0) * 0.4 * stars; }
	if (EYEDIR.y > 0.02) {
		vec2 u = EYEDIR.xz / (EYEDIR.y + 0.14) * 0.085;
		vec2 t = vec2(sky_t * 0.0006, sky_t * 0.0002);
		float n = texture(noi, u + t).b * 0.55 + texture(noi, u * 2.3 + 0.3 + t * 1.6).b * 0.28 + texture(noi, u * 5.1 + 0.7 + t * 2.2).b * 0.17;
		float lim = mix(0.72, 0.30, cloud);
		float k = smoothstep(lim, lim + 0.20, n) * smoothstep(0.02, 0.16, y);
		float n2 = texture(noi, u + t + sd.xz * 0.018).b * 0.55 + texture(noi, u * 2.3 + 0.3 + t * 1.6 + sd.xz * 0.018).b * 0.45;
		float li = clamp(0.80 + (n - n2) * 1.5, 0.55, 1.12);
		c = mix(c, cl * li, k * 0.86);
	}
	if (EYEDIR.y < 0.0) { c = mix(low * 0.92, low * 0.45, smoothstep(0.0, -0.25, EYEDIR.y)); }
	if (!AT_CUBEMAP_PASS && s > 0.99965) { c = mix(c, vec3(9.0, 8.0, 6.6) * glow, sunk); }
	COLOR = c;
}
"
# الوقت: ساعة، فوگ، وسط، تحت، وهج، غيم، شمس لون، شمس قوة، إضاءة محيط
const DAY := [
	[0.0, "060a16", "0a1122", "141d30", "20304a", "1a2234", "8fa8d8", 0.22, 0.34],
	[4.6, "0a1226", "141f38", "2a3350", "55507a", "252c44", "8fa8d8", 0.22, 0.36],
	[5.8, "243b66", "566a92", "d8a68c", "ff9a5a", "c79a92", "ffb27a", 0.55, 0.60],
	[7.2, "2f60a6", "6c9ac8", "e8d2b0", "ffcf92", "f2dcc8", "ffdcb0", 1.25, 0.85],
	[10.0, "265aa6", "5a92cc", "b4cde2", "ffeccc", "f4f6fa", "fff2dc", 1.70, 0.98],
	[15.0, "285ca8", "5f94cc", "bccfe0", "ffe8c4", "f6f6f8", "fff0d6", 1.70, 0.98],
	[17.2, "2f5a9c", "7a94ba", "ecc08c", "ffb068", "f0c8a4", "ffc890", 1.25, 0.84],
	[18.4, "28345e", "6a5a82", "e07a4c", "ff7a3a", "b87a78", "ff9a5c", 0.55, 0.58],
	[19.4, "0e1630", "1c2644", "4a3c58", "7a4a5a", "34344c", "8fa8d8", 0.22, 0.38],
	[24.0, "060a16", "0a1122", "141d30", "20304a", "1a2234", "8fa8d8", 0.22, 0.34]]


const LIC := 36


# لوحة دائرة الإجازات فوگ لوحة المحل القديمة
func lic_sign(dist: float) -> void:
	var s: Dictionary = J["spot"][LIC]
	var p := Vector3(s["p"][0], 0.0, s["p"][1])
	var y: float = float(s["yaw"])
	var g := Node3D.new()
	add_child(g)
	g.position = p - Vector3(sin(y), 0, cos(y)) * dist + Vector3(0, 4.35, 0)
	g.rotation.y = y
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(8.5, 1.95, 0.16)
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("173a7a")
	mt.roughness = 0.5
	b.material = mt
	m.mesh = b
	g.add_child(m)
	var fr := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(8.7, 2.15, 0.10)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("ffc414")
	fb.material = fm
	fr.mesh = fb
	g.add_child(fr)
	for q in [["دائرة الإجازات", 0.26, 96, 0.0088], ["DRIVING LICENSE CENTER", -0.62, 64, 0.0052]]:
		var l := Label3D.new()
		l.text = q[0]
		l.font = load("res://font.ttf")
		l.font_size = q[2]
		l.outline_size = 0
		l.pixel_size = q[3]
		l.modulate = Color.WHITE
		l.position = Vector3(0, q[1], 0.09)
		l.double_sided = false
		l.visibility_range_end = 90.0
		g.add_child(l)


# لوحة محل السلاح
func board(i: int, dist: float, a: String, b: String, c1: String, c2: String) -> void:
	var s: Dictionary = J["spot"][i]
	var y: float = float(s["yaw"])
	var g := Node3D.new()
	add_child(g)
	g.position = Vector3(s["p"][0], 4.35, s["p"][1]) - Vector3(sin(y), 0, cos(y)) * dist
	g.rotation.y = y
	for q in [[Vector3(8.5, 1.95, 0.16), c1], [Vector3(8.7, 2.15, 0.10), c2]]:
		var m := MeshInstance3D.new()
		var x := BoxMesh.new()
		x.size = q[0]
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(q[1])
		mt.roughness = 0.5
		x.material = mt
		m.mesh = x
		g.add_child(m)
	for q in [[a, 0.26, 96, 0.0088], [b, -0.62, 64, 0.0052]]:
		var l := Label3D.new()
		l.text = q[0]
		l.font = load("res://font.ttf")
		l.font_size = q[2]
		l.outline_size = 0
		l.pixel_size = q[3]
		l.modulate = Color("f3d9a2") if q[1] > 0.0 else Color.WHITE
		l.position = Vector3(0, q[1], 0.09)
		l.double_sided = false
		l.visibility_range_end = 90.0
		g.add_child(l)


func _load() -> void:
	var f := FileAccess.open("res://data/kit.bin", FileAccess.READ)
	var a: int = f.get_32()
	var b: int = f.get_32()
	var c: int = f.get_32()
	kit = JSON.parse_string(f.get_buffer(a).get_string_from_utf8())
	kdat = f.get_buffer(b).decompress(c, FileAccess.COMPRESSION_DEFLATE)
	f = FileAccess.open("res://data/city.bin", FileAccess.READ)
	a = f.get_32()
	var al: int = f.get_32()
	b = f.get_32()
	c = f.get_32()
	J = JSON.parse_string(f.get_buffer(a).decompress(al, FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8())
	dat = f.get_buffer(b).decompress(c, FileAccess.COMPRESSION_DEFLATE)
	# دائرة الإجازات: محل من صف المطاعم صار إلها
	J["spot"][LIC]["k"] = "lic"
	for gi in [30, 43, 51]:
		J["spot"][gi]["k"] = "guns"
	hw = int(J["h"][1])
	hd = int(J["h"][2])
	var o: int = int(J["h"][0])
	hh = dat.slice(o, o + hw * hd * 4).to_float32_array()


func _sh(code: String) -> Shader:
	var s := Shader.new()
	s.code = code
	return s


func _mats() -> void:
	for q in [["s", "", "arr_s.jpg", ""], ["l", "", "arr_l.jpg", ""], ["s2", ", cull_disabled", "arr_s.jpg", "	if (!FRONT_FACING) { NORMAL = -NORMAL; }"], ["c", ", cull_disabled", "arr_c.png", "	ALPHA = t.a;\n	ALPHA_SCISSOR_THRESHOLD = 0.45;"]]:
		var m := ShaderMaterial.new()
		m.shader = _sh(KIT % [q[1], q[3]])
		m.set_shader_parameter("tex", load("res://data/" + q[2]))
		mat[q[0]] = m
	var lf: Shader = _sh(LEAF)
	for n in ["fir", "isl", "dpalm", "cpalm"]:
		var m := ShaderMaterial.new()
		m.shader = lf
		m.set_shader_parameter("tex", load("res://data/t_%s.png" % n))
		m.set_shader_parameter("kit", true)
		m.set_shader_parameter("sway", 0.05 if n != "dpalm" else 0.09)
		m.set_shader_parameter("cut", 0.40)
		mat["@" + n] = m
	var noi: Texture2D = load("res://tex/noise.png")
	var g := ShaderMaterial.new()
	g.shader = _sh(GROUND)
	g.set_shader_parameter("ga", load("res://data/ga.jpg"))
	g.set_shader_parameter("gn", load("res://data/gn.jpg"))
	g.set_shader_parameter("noi", noi)
	mat["g"] = g
	mat["r"] = g
	var p := ShaderMaterial.new()
	p.shader = _sh(PAINT)
	p.set_shader_parameter("noi", noi)
	mat["p"] = p
	props = Props.new()
	props.leafy = lf


func build() -> void:
	_load()
	_mats()
	_light()
	_ground()
	_water()
	_sites()
	_trees()
	_lamps()
	set_hour(hour)


func mesh(n: String) -> ArrayMesh:
	if meshes.has(n):
		return meshes[n]
	var am := ArrayMesh.new()
	var q: Dictionary = kit[n]
	var fl: int = (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	for s in q["s"]:
		var o: int = int(s["o"])
		var nv: int = int(s["nv"])
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = kdat.slice(o, o + nv * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = kdat.slice(o + nv * 12, o + nv * 24).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = kdat.slice(o + nv * 24, o + nv * 32).to_vector2_array()
		a[Mesh.ARRAY_CUSTOM0] = kdat.slice(o + nv * 32, o + nv * 36)
		a[Mesh.ARRAY_CUSTOM1] = kdat.slice(o + nv * 36, o + nv * 40)
		var ix: Array = []
		for i in s["i"]:
			ix.append(kdat.slice(int(i[0]), int(i[0]) + int(i[1]) * 12).to_int32_array())
		if ix[0].is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = ix[0]
		var lods: Dictionary = {}
		for i in range(1, ix.size()):
			if not ix[i].is_empty() and i - 1 < q["e"].size() and ix[i].size() < ix[0].size():
				lods[float(q["e"][i - 1])] = ix[i]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, fl)
		am.surface_set_material(am.get_surface_count() - 1, mat["s2" if s["a"] == "s" and n in TWO else s["a"]])
	meshes[n] = am
	return am


# مجسم من الملفين: المدينة أو القديم
func model(n: String) -> ArrayMesh:
	if n.ends_with("!"):
		return props.mesh(n.trim_suffix("!"))
	return mesh(n) if kit.has(n) else props.mesh(n)


func _shape(n: String) -> ConcavePolygonShape3D:
	if not shapes.has(n):
		var c: Array = kit[n]["col"]
		var s := ConcavePolygonShape3D.new()
		s.backface_collision = true
		s.set_faces(kdat.slice(int(c[0]), int(c[0]) + int(c[1]) * 12).to_vector3_array())
		shapes[n] = s
	return shapes[n]


func ckey(x: float, z: float) -> Vector2i:
	return Vector2i(int(floorf(x / CH)), int(floorf(z / CH)))


# ارتفاع أرض الطبيعة (برّه الشوارع)
func ground_y(x: float, z: float) -> float:
	var u: float = clampf((x - float(J["h"][3])) / 4.0, 0.0, hw - 1.01)
	var v: float = clampf((z - float(J["h"][4])) / 4.0, 0.0, hd - 1.01)
	var i: int = int(u)
	var j: int = int(v)
	var a: float = u - i
	var b: float = v - j
	var k: int = j * hw + i
	return lerpf(lerpf(hh[k], hh[k + 1], a), lerpf(hh[k + hw], hh[k + hw + 1], a), b)


func _light() -> void:
	if not sky_reg:
		sky_reg = true
		RenderingServer.global_shader_parameter_add("sky_t", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sk := Sky.new()
	skym = ShaderMaterial.new()
	skym.shader = _sh(SKY)
	skym.set_shader_parameter("noi", load("res://tex/noise.png"))
	sk.sky_material = skym
	sk.radiance_size = Sky.RADIANCE_SIZE_128
	sk.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.95
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.90
	env.tonemap_white = 5.0
	env.fog_enabled = true
	env.fog_density = 0.0009
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.55
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.10
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 62.0
	sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)


# السما تنعكس على كل شي، وحساب انعكاسها ثقيل. فتتحدث كل ما تتغير فعلاً (تقريباً كل 10 ثواني)
static var sky_reg: bool = false
var sky_k: float = 0.0
var sky_h: float = -9.0
var sky_c: float = -9.0
var sky_live: bool = false


func set_hour(h: float, all: bool = true) -> void:
	hour = fposmod(h, 24.0)
	var i: int = 0
	while i < DAY.size() - 2 and hour >= float(DAY[i + 1][0]):
		i += 1
	var a: Array = DAY[i]
	var b: Array = DAY[i + 1]
	var k: float = (hour - float(a[0])) / (float(b[0]) - float(a[0]))
	var c: Array = []
	for j in range(1, 7):
		c.append(Color(a[j]).lerp(Color(b[j]), k))
	var gr: float = clampf((cloud - 0.55) * 2.2, 0.0, 1.0)
	for j in 3:
		var l: float = c[j].get_luminance()
		c[j] = c[j].lerp(Color(l, l, l * 1.03).lightened(0.10 * (1.0 - night)), gr * 0.8)
	var e: float = lerpf(float(a[7]), float(b[7]), k)
	# الشمس تطلع من الشرق وتغيب بالغرب، وبالليل نفس الضوء يصير قمر
	var ang: float = (hour - 6.0) / 12.4 * PI
	var sd := Vector3(cos(ang), sin(ang) * 0.86, -0.42).normalized()
	var md := Vector3(cos(ang + PI) * 0.8, sin(ang + PI) * 0.8, 0.35).normalized()
	var day: bool = sd.y > -0.03
	var ld: Vector3 = Vector3(sd.x, maxf(sd.y, 0.10), sd.z) if day else Vector3(md.x, maxf(md.y, 0.35), md.z)
	sun.basis = Basis.looking_at(-ld.normalized(), Vector3.UP)
	sun.light_color = c[5]
	sun.light_energy = e * (1.0 - gr * 0.72)
	night = smoothstep(0.10, -0.10, sd.y)
	RenderingServer.global_shader_parameter_set("night", night)
	if all or absf(hour - sky_h) > 0.028 or absf(cloud - sky_c) > 0.02:
		sky_h = hour
		sky_c = cloud
		sky_live = true
	else:
		sky_live = false
	if sky_live:
		for q in [["top", c[0]], ["mid", c[1]], ["low", c[2]], ["glow", c[3]], ["cl", c[4].lerp(Color(0.42, 0.44, 0.48), gr * 0.6)]]:
			skym.set_shader_parameter(q[0], q[1])
		skym.set_shader_parameter("sd", sd)
		skym.set_shader_parameter("md", md)
		skym.set_shader_parameter("stars", smoothstep(0.55, 1.0, night) * (1.0 - gr))
		skym.set_shader_parameter("sunk", smoothstep(-0.12, 0.02, sd.y) * (1.0 - gr))
		skym.set_shader_parameter("cloud", cloud)
	env.ambient_light_color = Color("7d93c4").lerp(Color("cfcdc8"), 1.0 - night)
	env.ambient_light_sky_contribution = lerpf(0.55, 0.35, maxf(night, gr * 0.6))
	env.ambient_light_energy = lerpf(float(a[8]), float(b[8]), k) * lerpf(1.12, 1.5, night) * (1.0 + gr * 0.5 * (1.0 - night))
	env.fog_light_color = c[2].lerp(c[1], 0.45)
	env.fog_density = 0.0009 + gr * 0.0016
	mat["g"].set_shader_parameter("wet", wet)
	for g in glow:
		g.visible = night > 0.03


func _ground() -> void:
	var fl: int = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	for key in J["ch"]:
		var e: Dictionary = J["ch"][key]
		for q in ["g", "p", "r"]:
			if not e.has(q):
				continue
			var o: int = int(e[q][0])
			var nv: int = int(e[q][1])
			var a: Array = []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = dat.slice(o, o + nv * 12).to_vector3_array()
			a[Mesh.ARRAY_NORMAL] = dat.slice(o + nv * 12, o + nv * 24).to_vector3_array()
			a[Mesh.ARRAY_CUSTOM0] = dat.slice(o + nv * 24, o + nv * 28)
			a[Mesh.ARRAY_INDEX] = dat.slice(o + nv * 28, o + nv * 28 + int(e[q][2]) * 12).to_int32_array()
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl)
			am.surface_set_material(0, mat[q])
			var n := MeshInstance3D.new()
			n.mesh = am
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if q == "p":
				n.visibility_range_end = 260.0
			elif q == "r":
				n.visibility_range_end = 120.0
			add_child(n)


func _water() -> void:
	var img := Image.create_from_data(hw, hd, false, Image.FORMAT_RF, hh.to_byte_array())
	img.convert(Image.FORMAT_RH)
	var pm := PlaneMesh.new()
	pm.size = Vector2(3600, 3600)
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	waterm = ShaderMaterial.new()
	waterm.shader = _sh(WATER)
	waterm.set_shader_parameter("wave", load("res://data/wave.png"))
	waterm.set_shader_parameter("deep", ImageTexture.create_from_image(img))
	waterm.set_shader_parameter("box", Vector4(float(J["h"][3]), float(J["h"][4]), hw * 4.0, hd * 4.0))
	pm.material = waterm
	var n := MeshInstance3D.new()
	n.mesh = pm
	n.position = Vector3(0, SEA, 300)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _put(k: Vector2i, s: Shape3D, t: Transform3D) -> void:
	if not solid.has(k):
		solid[k] = []
	solid[k].append([s, t])


func _at(q: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(q[4])).scaled(Vector3.ONE * float(q[5])), Vector3(q[1], q[2], q[3]))


# الي ينكسر من تدعمه: نوع -> [نصف قطر، ارتفاع، وزن]
const BREAK := {"s_stop": [0.05, 3.0, 40.0], "s_nop": [0.05, 3.0, 40.0], "hydrant!": [0.15, 0.8, 60.0], "bin": [0.32, 1.2, 45.0], "info": [0.4, 2.5, 90.0], "planter": [0.4, 0.4, 80.0], "pbench": [0.6, 0.8, 110.0], "ubox": [0.45, 1.1, 120.0]}


func _sites() -> void:
	var many: Dictionary = {}
	for q in J["ins"]:
		var n: String = q[0]
		var t: Transform3D = _at(q)
		var k: Vector2i = ckey(t.origin.x, t.origin.z)
		var z: Array = kit[n]["z"] if kit.has(n) else [1, 1, 1]
		if kit.has(n) and kit.has(n + "_far"):
			var m := MeshInstance3D.new()
			m.mesh = mesh(n)
			m.transform = t
			var d: float = 85.0 + float(z[1]) * 1.3 + float(z[2])
			m.visibility_range_end = d
			m.visibility_range_end_margin = 6.0
			add_child(m)
			var f := MeshInstance3D.new()
			f.mesh = mesh(n + "_far")
			f.transform = t
			f.visibility_range_begin = d
			f.visibility_range_begin_margin = 6.0
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(f)
			ranged.append([m, f, d])
			_put(k, _shape(n), t)
			continue
		if BREAK.has(n):
			_pole(n, t, BREAK[n])
			continue
		var key: String = "%s|%d|%d" % [n, k.x, k.y]
		if not many.has(key):
			many[key] = []
		many[key].append(t)
		if kit.has(n) and int(kit[n]["col"][1]) > 0 and float(z[1]) > 0.2:
			_put(k, _shape(n), t)
	for key in many:
		var n: String = key.split("|")[0]
		var z: Array = kit[n]["z"] if kit.has(n) else [1, 1, 1]
		_multi(model(n), many[key], 45.0 + 16.0 * maxf(float(z[0]), maxf(float(z[1]), float(z[2]))), true)


func _multi_mesh(m: Mesh, l: Array, far: float) -> MultiMeshInstance3D:
	return _multi(m, l, far, false)


func _multi(m: Mesh, l: Array, far: float, sh: bool, near: float = 0.0) -> MultiMeshInstance3D:
	var c := Vector3.ZERO
	for t in l:
		c += t.origin / l.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, Transform3D(l[i].basis, l[i].origin - c))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = c
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = far
	n.visibility_range_begin = near
	add_child(n)
	return n


func _pole(n: String, t: Transform3D, b: Array) -> void:
	var k: Vector2i = ckey(t.origin.x, t.origin.z)
	if not poles.has(k):
		poles[k] = []
	poles[k].append({"k": n, "at": t, "r": float(b[0]), "h": float(b[1]), "kg": float(b[2]), "free": 0.0, "n": null, "mm": null, "i": 0, "cs": null})


func _bake_poles() -> void:
	for k in poles:
		var by: Dictionary = {}
		for p in poles[k]:
			if not by.has(p["k"]):
				by[p["k"]] = []
			by[p["k"]].append(p)
		for n in by:
			var l: Array = []
			for p in by[n]:
				l.append(p["at"])
			var m: MultiMeshInstance3D = _multi(model(n) if n[0] != "#" else pole_mesh(n), l, 150.0 if n[0] == "#" else 95.0, true)
			for i in l.size():
				by[n][i]["mm"] = m
				by[n][i]["i"] = i
				var cy := CylinderShape3D.new()
				cy.radius = by[n][i]["r"]
				cy.height = by[n][i]["h"]
				by[n][i]["s"] = cy


var _pm: Dictionary = {}
# عمود ضوا حديث: ساق معدن وذراع وضوا بيضوي
func pole_mesh(n: String) -> ArrayMesh:
	if _pm.has(n):
		return _pm[n]
	var tall: float = {"#a": 8.2, "#b": 4.2, "#c": 6.4}[n]
	var arm: float = {"#a": 2.4, "#b": 0.0, "#c": 1.6}[n]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("3a3f45")
	steel.roughness = 0.45
	steel.metallic = 0.6
	st.set_material(steel)
	var cy := CylinderMesh.new()
	cy.bottom_radius = 0.10
	cy.top_radius = 0.06
	cy.height = tall
	cy.radial_segments = 10
	cy.rings = 0
	st.append_from(cy, 0, Transform3D(Basis(), Vector3(0, tall / 2.0, 0)))
	var bb := CylinderMesh.new()
	bb.bottom_radius = 0.20
	bb.top_radius = 0.16
	bb.height = 0.35
	bb.radial_segments = 10
	bb.rings = 0
	st.append_from(bb, 0, Transform3D(Basis(), Vector3(0, 0.17, 0)))
	var am: ArrayMesh
	var bx := BoxMesh.new()
	if arm > 0.0:
		bx.size = Vector3(0.07, 0.07, arm)
		st.append_from(bx, 0, Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, tall - 0.02 + arm * 0.05, arm / 2.0)))
		var hd2 := BoxMesh.new()
		hd2.size = Vector3(0.26, 0.09, 0.75)
		st.append_from(hd2, 0, Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, tall + arm * 0.10, arm + 0.25)))
	am = st.commit()
	var s2 := SurfaceTool.new()
	s2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gl := ShaderMaterial.new()
	gl.shader = _sh("shader_type spatial;\nglobal uniform float night;\nvoid fragment() { ALBEDO = vec3(0.86, 0.85, 0.80); ROUGHNESS = 0.4; EMISSION = vec3(1.0, 0.82, 0.55) * night * 3.2; }")
	s2.set_material(gl)
	if arm > 0.0:
		var g2 := BoxMesh.new()
		g2.size = Vector3(0.20, 0.03, 0.62)
		s2.append_from(g2, 0, Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, tall + arm * 0.10 - 0.055, arm + 0.25)))
	else:
		var sp := SphereMesh.new()
		sp.radius = 0.21
		sp.height = 0.42
		sp.radial_segments = 14
		sp.rings = 7
		s2.append_from(sp, 0, Transform3D(Basis(), Vector3(0, tall + 0.18, 0)))
	am = s2.commit(am)
	_pm[n] = am
	return am


func _lamps() -> void:
	for q in J["lamps"]:
		var k: String = ["#a", "#b", "#c"][int(q[2])]
		var y: float = KERB + (float(q[4]) if q.size() > 4 else 0.0)
		var yw: float = float(q[3]) if q.size() > 3 else 0.0
		var t := Transform3D(Basis(Vector3.UP, yw), Vector3(q[0], y, q[1]))
		_pole(k, t, {"#a": [0.10, 8.2, 130.0], "#b": [0.10, 4.2, 80.0], "#c": [0.10, 6.4, 110.0]}[k])
		lamps.append(t * Vector3(0, {"#a": 8.1, "#b": 4.3, "#c": 6.3}[k], {"#a": 2.6, "#b": 0.0, "#c": 1.8}[k]))
	_bake_poles()
	var qm := PlaneMesh.new()
	qm.size = Vector2(17, 17)
	var pm := ShaderMaterial.new()
	pm.shader = _sh("shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;\nglobal uniform float night;\nvoid fragment() { float d = length(UV - 0.5) * 2.0; float k = pow(max(0.0, 1.0 - d), 1.7); ALBEDO = vec3(1.0, 0.70, 0.36) * k * 0.34 * night; }")
	qm.material = pm
	var by: Dictionary = {}
	for q in J["lamps"]:
		if int(q[2]) == 1:
			continue
		var yw2: float = float(q[3]) if q.size() > 3 else 0.0
		var a2 := Vector3(float(q[0]) + sin(yw2) * 2.4, 0.05 + (float(q[4]) if q.size() > 4 else 0.0), float(q[1]) + cos(yw2) * 2.4)
		var k2: Vector2i = ckey(a2.x, a2.z)
		if not by.has(k2):
			by[k2] = []
		by[k2].append(Transform3D(Basis(), a2))
	for k2 in by:
		var gl: MultiMeshInstance3D = _multi_mesh(qm, by[k2], 260.0)
		glow.append(gl)
	for i in 6:
		var o := OmniLight3D.new()
		o.light_color = Color("ffd49a")
		o.omni_range = 15.0
		o.omni_attenuation = 1.1
		o.light_energy = 0.0
		o.shadow_enabled = false
		o.light_specular = 0.4
		add_child(o)
		bulbs.append(o)


func _trees() -> void:
	var by: Dictionary = {}
	for q in J["trees"]:
		var n: String = q[0]
		var x: float = q[1]
		var z: float = q[2]
		var s: float = q[3]
		var y: float = float(q[4]) if q.size() > 4 else KERB
		var t := Transform3D(Basis(Vector3.UP, fposmod(x * 3.7 + z * 1.3, TAU)).scaled(Vector3.ONE * s), Vector3(x, y, z))
		var k: Vector2i = ckey(x, z)
		var key: String = "%s|%d|%d" % [n, k.x, k.y]
		if not by.has(key):
			by[key] = []
		by[key].append(t)
		if n == "boulder":
			_put(k, _shape(n), t)
		else:
			var cy := CylinderShape3D.new()
			cy.radius = 0.2 if n != "cpalm" else 0.35
			cy.height = 5.0 if n != "cpalm" else 1.4
			_put(k, cy, Transform3D(Basis(), Vector3(x, y + cy.height / 2.0, z)))
	for key in by:
		var n: String = key.split("|")[0]
		if n == "boulder":
			_multi(mesh(n), by[key], 170.0, true)
			continue
		var full: ArrayMesh = model(n)
		var c: ArrayMesh = _cards(n, full)
		var so: MultiMeshInstance3D = _multi(c, by[key], 70.0, true)
		so.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		ranged.append([_multi(full, by[key], 52.0, false), _multi(c, by[key], 480.0, false, 52.0), 52.0])


var _cm: Dictionary = {}
# الورق بس، للبعيد
func _cards(n: String, full: ArrayMesh) -> ArrayMesh:
	if not kit.has(n):
		return props.mesh(n, 1)
	if not _cm.has(n):
		var am := ArrayMesh.new()
		for i in full.get_surface_count():
			if full.surface_get_material(i) == mat["@" + n] or n == "dpalm":
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, full.surface_get_arrays(i), [], {}, full.surface_get_format(i) & ((7 << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (7 << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)))
				am.surface_set_material(am.get_surface_count() - 1, full.surface_get_material(i))
		if n == "fir":
			# ساق مبسطة للبعيد حتى ما يبين الشجر طاير
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var bm := StandardMaterial3D.new()
			bm.albedo_color = Color("4a3d31")
			bm.roughness = 1.0
			st.set_material(bm)
			for i in 3:
				var a0: float = TAU * i / 3.0
				var a1: float = TAU * (i + 1) / 3.0
				st.set_normal(Vector3(cos((a0 + a1) * 0.5), 0.2, sin((a0 + a1) * 0.5)))
				st.add_vertex(Vector3(cos(a0) * 0.17, 0, sin(a0) * 0.17))
				st.add_vertex(Vector3(0, 12.0, 0))
				st.add_vertex(Vector3(cos(a1) * 0.17, 0, sin(a1) * 0.17))
			st.commit(am)
		_cm[n] = am
	return _cm[n]


# ============ الفيزياء حوالين اللاعب ============
func _wake(k: Vector2i) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	b.physics_material_override = pm
	var e: Dictionary = J["ch"].get("%d,%d" % [k.x, k.y], {})
	if e.has("f"):
		var o: int = int(e["f"][0])
		var s := ConcavePolygonShape3D.new()
		s.set_faces(dat.slice(o, o + int(e["f"][1]) * 12).to_vector3_array())
		_add(b, s, Transform3D())
	for q in solid.get(k, []):
		_add(b, q[0], q[1])
	for p in poles.get(k, []):
		p["cs"] = _add(b, p["s"], Transform3D(Basis(), p["at"].origin + Vector3(0, float(p["h"]) / 2.0, 0)))
		p["cs"].disabled = p["free"] > 0.0
	add_child(b)
	live[k] = b


func _add(b: StaticBody3D, s: Shape3D, t: Transform3D) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = s
	c.transform = t
	b.add_child(c)
	return c


# ينادى كل إطار: القطع القريبة تصحى والبعيدة تنام
func stream(at: Vector3, all: bool = false) -> void:
	var c: Vector2i = ckey(at.x, at.z)
	var best: Vector2i = Vector2i.MAX
	var bd: float = INF
	for x in range(-2, 3):
		for z in range(-2, 3):
			var k := c + Vector2i(x, z)
			if live.has(k):
				continue
			var d: float = Vector2((k.x + 0.5) * CH - at.x, (k.y + 0.5) * CH - at.z).length()
			if d > 215.0:
				continue
			if all:
				_wake(k)
			elif d < bd:
				bd = d
				best = k
	if best != Vector2i.MAX:
		_wake(best)
	for k in live.keys():
		if absi(k.x - c.x) > 3 or absi(k.y - c.y) > 3:
			live[k].queue_free()
			live.erase(k)
			for p in poles.get(k, []):
				p["cs"] = null


func near_poles(at: Vector3) -> Array:
	var c: Vector2i = ckey(at.x, at.z)
	var o: Array = []
	for x in range(-1, 2):
		for z in range(-1, 2):
			for p in poles.get(c + Vector2i(x, z), []):
				if p["free"] <= 0.0 and absf(p["at"].origin.x - at.x) < 9.0 and absf(p["at"].origin.z - at.z) < 9.0:
					o.append(p)
	return o


# العمود ينكسر: ياخذ جسم حقيقي 20 ثانية ويرجع لمكانه
func strike(p: Dictionary, v: Vector3, at: Vector3) -> void:
	p["free"] = 20.0
	p["mm"].multimesh.set_instance_transform(p["i"], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	if p["cs"] != null and is_instance_valid(p["cs"]):
		p["cs"].set_deferred("disabled", true)
	var n := RigidBody3D.new()
	n.mass = p["kg"]
	n.collision_layer = 1
	n.collision_mask = 1 | 2
	n.linear_damp = 0.1
	n.angular_damp = 0.35
	var mi := MeshInstance3D.new()
	mi.mesh = p["mm"].multimesh.mesh
	n.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = p["s"]
	cs.position.y = float(p["h"]) / 2.0
	n.add_child(cs)
	n.transform = p["at"]
	add_child(n)
	p["n"] = n
	down.append(p)
	n.apply_impulse(v * p["kg"] * 0.55 + Vector3(0, p["kg"] * 1.2, 0), at - p["at"].origin)


func step(dt: float, at: Vector3) -> void:
	sky_k += dt
	RenderingServer.global_shader_parameter_set("sky_t", sky_k)
	for p in down.duplicate():
		p["free"] -= dt
		if p["free"] <= 0.0:
			down.erase(p)
			p["n"].queue_free()
			p["n"] = null
			var m: MultiMeshInstance3D = p["mm"]
			m.multimesh.set_instance_transform(p["i"], Transform3D(p["at"].basis, p["at"].origin - m.position))
			if p["cs"] != null and is_instance_valid(p["cs"]):
				p["cs"].disabled = false
	bulb_t -= dt
	if bulb_t <= 0.0:
		bulb_t = 0.5
		if night > 0.05:
			var l: Array = []
			for q in lamps:
				var d: float = q.distance_squared_to(at)
				if d < 3600.0:
					l.append([d, q])
			l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			for i in bulbs.size():
				bulbs[i].visible = i < l.size()
				if i < l.size():
					bulbs[i].position = l[i][1] - Vector3(0, 0.3, 0)
					bulbs[i].light_energy = night * 2.6 * smoothstep(3600.0, 1800.0, l[i][0])
		else:
			for o in bulbs:
				o.visible = false


# الجودة: 0 خفيف، 1 متوسط، 2 عالي
var far_k: float = 1.0


func set_quality(q: int, cut: int = 0) -> void:
	quality = q
	var k: float = [0.55, 0.8, 1.0][q] * [1.0, 0.85, 0.72, 0.62][cut] * far_k
	for r in ranged:
		r[0].visibility_range_end = r[2] * k
		r[1].visibility_range_begin = r[2] * k
	sun.directional_shadow_max_distance = [34.0, 48.0, 62.0][q] * [1.0, 0.85, 0.70, 0.60][cut]
	# التخفيف وقت اللعب ما يشغّل ظل اللاعب مطفيه
	if cut == 0:
		sun.shadow_enabled = true
	get_viewport().mesh_lod_threshold = [4.0, 3.0, 2.0][q] + cut * 0.7
