extends RefCounted
# السيارات والماطورات والأشخاص. المجسمات من art/ والبايسكل مرسوم بالكود

const Buf = preload("res://meshbuf.gd")
const M3d = preload("res://m3d.gd")
const Human = preload("res://human.gd")
const COLORS := ["8e1220", "0e2742", "d9a21a", "17432f", "c9ced2", "f1efe8", "15181b", "6a4a2c", "31566e"]
const KINDS := ["sedan", "pickup", "roadster", "classic", "royal", "sport", "suv"]
# art ملف المجسم، seat مكان حوض السايق، pas مكان الراكب، l نص الطول و w نص العرض، top السقف، deck مكان السبويلر
const DATA := {
	"sedan": {"n": "Tigra", "t": "صالون", "v": 0.1, "mx": 175.0, "acc": 5.2, "art": "sedan", "floor": 0.22, "rec": -0.3, "seat": [0.36, 0.55, -0.22], "back": [-0.42, 0.55, -1.10], "l": 2.4, "w": 1.0, "top": 1.45, "deck": [1.02, -2.1], "side": 1.75},
	"pickup": {"n": "Titan", "t": "بيك أب", "v": 1.0, "mx": 180.0, "acc": 4.8, "art": "truck", "floor": 0.52, "rec": -0.1, "seat": [0.42, 0.96, -0.20], "back": [-0.42, 0.96, -0.95], "l": 2.85, "w": 1.08, "top": 1.85, "deck": [1.32, -3.0], "side": 1.85, "off": -0.45},
	"roadster": {"n": "Nocturne", "t": "مكشوفة خمسينات", "v": 1.5, "mx": 180.0, "acc": 5.6, "art": "roadster", "floor": 0.24, "rec": -0.22, "seat": [0.31, 0.54, -0.32], "back": [-0.31, 0.54, -0.32], "l": 2.2, "w": 0.89, "top": 0.95, "deck": [0.80, -1.95], "side": 1.6, "open": true},
	"classic": {"n": "Heritage", "t": "كلاسيك ستينات", "v": 2.2, "mx": 195.0, "acc": 6.0, "art": "gt", "floor": 0.22, "rec": -0.25, "seat": [0.31, 0.53, -0.45], "back": [-0.31, 0.53, -0.45], "l": 2.35, "w": 0.87, "top": 0.95, "deck": [0.80, -2.05], "side": 1.6, "open": true},
	"royal": {"n": "Majesty", "t": "صالون فخم", "v": 5.0, "mx": 215.0, "acc": 6.4, "art": "saloon", "floor": 0.27, "rec": -0.14, "seat": [0.40, 0.72, 0.08], "back": [-0.44, 0.72, -1.30], "l": 2.75, "w": 1.08, "top": 1.64, "deck": [1.16, -2.5], "side": 1.9, "off": -0.14},
	"sport": {"n": "Meteor", "t": "سوبر سبورت", "v": 8.0, "mx": 300.0, "acc": 11.0, "art": "super", "floor": 0.17, "rec": -0.52, "seat": [0.35, 0.36, -0.18], "back": [-0.35, 0.36, -0.18], "l": 2.25, "w": 1.05, "top": 1.14, "deck": [0.92, -1.9], "side": 1.8},
	"suv": {"n": "Stallion", "t": "جيب عالي", "v": 3.5, "mx": 185.0, "acc": 5.6, "art": "suv", "floor": 0.48, "rec": -0.1, "seat": [0.42, 0.88, -0.20], "back": [-0.42, 0.88, -0.95], "l": 2.56, "w": 1.08, "top": 1.86, "side": 1.85, "off": -0.16},
	"bike": {"n": "Cruiser", "t": "بلا بانزين", "v": 0.025, "mx": 30.0, "acc": 2.4, "top": 1.1, "floor": 0.0, "seat": [0, 0.97, -0.30], "grip": [0.30, 1.09, 0.19], "peg": [0.12, 0.30, 0.0], "lean": 0.22, "l": 0.95, "w": 0.35, "side": 1.2},
	"scooter": {"n": "Pigeon", "t": "سكوتر", "v": 0.15, "mx": 95.0, "acc": 3.6, "art": "scooter", "top": 1.15, "seat": [0, 0.90, -0.24], "grip": [0.30, 1.012, 0.135], "peg": [0.16, 0.36, 0.26], "lean": 0.06, "l": 1.0, "w": 0.4, "side": 1.3},
	"chopper": {"n": "Falcon", "t": "چوپر", "v": 0.55, "mx": 165.0, "acc": 6.0, "art": "chopper", "top": 1.2, "seat": [0, 0.84, -0.48], "grip": [0.41, 1.20, 0.10], "peg": [0.24, 0.40, 0.44], "lean": 0.02, "l": 1.4, "w": 0.45, "side": 1.4},
	"tour": {"n": "Nomad", "t": "ماطور سفر", "v": 0.8, "mx": 190.0, "acc": 6.4, "art": "tour", "top": 1.3, "seat": [0, 0.90, -0.40], "grip": [0.37, 1.08, 0.13], "peg": [0.25, 0.38, 0.10], "lean": 0.12, "l": 1.2, "w": 0.5, "side": 1.4},
	"race": {"n": "Gale", "t": "ماطور سباق", "v": 1.2, "mx": 285.0, "acc": 10.5, "art": "race", "top": 1.15, "seat": [0, 0.95, -0.34], "grip": [0.32, 0.918, 0.25], "peg": [0.20, 0.46, -0.16], "lean": 0.62, "l": 1.0, "w": 0.4, "side": 1.3},
	"taxi": {"n": "City Cab", "t": "تكسي", "v": 0.5, "mx": 150.0, "acc": 5.0, "art": "taxi", "floor": 0.22, "rec": -0.3, "seat": [0.36, 0.55, -0.22], "back": [-0.42, 0.55, -1.10], "l": 2.4, "w": 1.0, "top": 1.45, "side": 1.75},
	"tipper": {"n": "Hauler", "t": "شاحنة", "v": 6.0, "mx": 95.0, "acc": 2.6, "art": "tipper", "floor": 1.36, "rec": -0.05, "seat": [0.66, 1.80, 2.72], "back": [-0.66, 1.9, 2.72], "l": 4.0, "w": 1.35, "top": 3.2, "side": 2.4},
	"semi": {"n": "Roadmaster", "t": "رأس تريلة", "v": 7.0, "mx": 125.0, "acc": 3.2, "art": "semi", "floor": 1.22, "rec": -0.05, "seat": [0.52, 1.60, 0.70], "back": [-0.52, 1.60, 0.70], "l": 3.85, "w": 1.3, "top": 3.4, "side": 2.4},
}
const TWO := ["bike", "scooter", "chopper", "tour", "race"]
# الزحمة: نوع ولون لكل سيارة، وبالترتيب حتى الجودة الخفيفة تاخذ الأول
const TRAFFIC := [["taxi", ""], ["sedan", "c9ced2"], ["pickup", "8a7b5e"], ["sedan", "15181b"], ["taxi", ""], ["royal", "0e2742"], ["tipper", ""], ["sedan", "8e1220"], ["suv", "15181b"], ["pickup", "f1efe8"], ["classic", "17432f"], ["taxi", ""], ["semi", ""], ["sedan", "f1efe8"], ["roadster", "15181b"]]

const CAR_SHADER := "
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;
uniform vec3 paint = vec3(0.5);
uniform vec3 rim = vec3(-1.0);
uniform float lamp = 0.0;
uniform float stop = 0.0;
uniform float dirt = 0.0;
// إشارة يسار ويمين
uniform vec2 turn = vec2(0.0);
global uniform vec3 sky_top;
global uniform vec3 sky_hor;
varying flat float kind;
varying vec3 lp;
uniform float foam_on = 0.0;
uniform float foam[8];
uniform vec3 foam_at;
uniform vec2 foam_h;
uniform vec3 foam_z;
varying vec3 fp;
float fh(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float fn(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(fh(i), fh(i + vec3(1,0,0)), f.x), mix(fh(i + vec3(0,1,0)), fh(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(fh(i + vec3(0,0,1)), fh(i + vec3(1,0,1)), f.x), mix(fh(i + vec3(0,1,1)), fh(i + vec3(1,1,1)), f.x), f.y), f.z);
}
// طعجات: مكان كل وحدة بالعالم وعمقها، ومركز السيارة
// كم رغوة بهذي النقطة: الجهة المرشوشة، وتسيل لجوّه بخطوط
float foam_of(vec3 p, out float puff) {
	vec3 q = abs(p) / foam_z;
	if (q.x > 1.12 || q.z > 1.08 || q.y > 1.15 || p.y < -0.1) { puff = 0.0; return 0.0; }
	float s = atan(p.x, p.z) / 6.2831853 * 8.0 - 0.5;
	s = s < 0.0 ? s + 8.0 : s;
	int a = int(s) % 8;
	float v = mix(foam[a], foam[(a + 1) % 8], smoothstep(0.0, 1.0, fract(s)));
	float drip = fn(vec3(p.x * 15.0, p.y * 1.6, p.z * 15.0));
	float fine = fn(p * 24.0);
	puff = fn(p * 11.0) * 0.4 + fine * 0.35 + fn(p * 62.0) * 0.25;
	float need = drip * 0.42 + fine * 0.33 + (1.0 - clamp(p.y / foam_z.y, 0.0, 1.0)) * 0.12;
	// بين الفقاعات يبقى فلم صابون خفيف، فالصبغ يبين باهت مو بقع
	return max(smoothstep(need - 0.10, need + 0.10, v * 1.12 - 0.05), smoothstep(0.0, 0.5, v) * (0.5 + 0.2 * fine));
}
// انعكاس المدينة على الصبغ: سما وغيم، صف بنايات بشبابيك، وشارع. يتحرك ويه السيارة
varying vec3 wp;
float h1(float n) { return fract(sin(n * 91.7) * 4375.5); }
vec3 city(vec3 r, float soft) {
	float az = atan(r.x, r.z) * 3.8197 + (wp.x + wp.z) * 0.10;
	float i = floor(az);
	float u = fract(az);
	float hb = mix(0.06, 0.30, h1(i));
	float hn = mix(0.06, 0.30, h1(i + 1.0));
	hb = mix(hb, hn, smoothstep(0.86 - soft, 0.86 + soft, u));
	vec3 sky = mix(sky_hor * 1.12, sky_top, smoothstep(0.05, 0.75, r.y));
	float cl = smoothstep(0.35, 0.95, sin(r.x * 5.0 + wp.x * 0.05) * sin(r.z * 4.0 + 1.3 + wp.z * 0.05) + 0.35 * sin(r.x * 11.0 - r.z * 7.0));
	sky += sky_hor * cl * 0.30 * smoothstep(0.15, 0.5, r.y);
	vec3 b = sky_hor * mix(0.06, 0.30, h1(i * 1.7 + 3.0));
	b += sky_hor * 0.22 * step(0.45, fract(r.y * 42.0)) * step(0.35, fract(u * 6.0)) * (1.0 - smoothstep(0.05, 0.4, soft));
	vec3 c = mix(b, sky, smoothstep(hb - soft * 0.4, hb + 0.015 + soft * 0.4, r.y));
	vec3 road = mix(sky_hor * 0.22, sky_hor * 0.06, smoothstep(0.0, -0.45, r.y));
	return mix(road, c, smoothstep(-0.03 - soft * 0.2, 0.02 + soft * 0.2, r.y));
}
void vertex() {
	if (foam_on > 0.5) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - foam_at;
		fp = vec3(w.x * foam_h.y - w.z * foam_h.x, w.y, w.x * foam_h.x + w.z * foam_h.y);
	}
	kind = floor(COLOR.a * 8.0 + 0.5);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float rough = UV.x;
	float metal = UV.y;
	if (kind == 1.0) { c = min(paint * 1.45, vec3(0.95)); rough = 0.2; metal = 0.35; }
	if (kind == 6.0) { c = paint * 0.7; }
	if (kind == 8.0 && rim.r >= 0.0) { c = rim; }
	if (kind == 1.0 || kind == 8.0) {
		c = mix(c, vec3(0.36, 0.25, 0.14), dirt * (0.35 + 0.5 * smoothstep(0.9, 0.2, lp.y)));
		rough = mix(rough, 0.95, dirt);
		metal *= 1.0 - dirt;
	}
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float f = 0.04 + 0.96 * pow(1.0 - nv, 5.0);
	float gl = 1.0 - rough;
	vec3 env = city(r, 0.02 + rough * 0.7);
	SPECULAR = 0.5;
	ROUGHNESS = clamp(rough, 0.12, 1.0);
	if (kind == 1.0) {
		// صبغ معدني: يغمگ بالحافات، وفوگه طبقة لماعة شفافة تعكس المدينة
		float cc = (1.0 - dirt * 0.85);
		c *= mix(1.12, 0.62, pow(1.0 - nv, 1.6));
		ALBEDO = c * (0.78 / max(0.78, max(c.r, max(c.g, c.b)))) * mix(0.55, 0.86, smoothstep(-0.55, 0.35, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));
		vec3 deep = mix(vec3(dot(c, vec3(0.33))), c, 0.8);
		EMISSION = city(r, 0.45) * deep * 0.30 + env * (0.24 + 0.72 * pow(1.0 - nv, 2.6)) * cc;
		ROUGHNESS = mix(0.13, 0.95, dirt);
		SPECULAR = 0.65;
	} else {
		ALBEDO = c * (1.0 - metal * 0.75);
		EMISSION = env * (metal * c * (0.35 + 0.65 * gl) + f * gl * 0.7);
	}
	if (kind == 2.0) { EMISSION += vec3(1.0, 0.95, 0.82) * lamp * 1.6; }
	if (kind == 3.0) { EMISSION += vec3(0.9, 0.02, 0.01) * (lamp * 0.35 + stop * 1.6); }
	if (kind == 5.0) { EMISSION += c * 0.6; }
	if (kind == 2.0 || kind == 3.0) {
		// الإشارة: الجهة الي برّه من كل مصباح
		float tk = abs(lp.x) < 0.12 ? max(turn.x, turn.y) : (lp.x > 0.0 ? turn.x : turn.y);
		tk *= abs(lp.x) < 0.12 ? 1.0 : smoothstep(0.30, 0.52, abs(lp.x));
		ALBEDO = mix(ALBEDO, vec3(0.8, 0.22, 0.0), tk);
		EMISSION = mix(EMISSION, vec3(1.9, 0.52, 0.0), tk);
	}
	if (foam_on > 0.5) {
		float pf;
		float k = foam_of(fp, pf);
		if (k > 0.01) {
			// انتفاخ: نميّل السطح حسب شكل الفقاعات
			vec3 g = vec3(dFdx(pf), dFdy(pf), 0.0);
			vec3 fnm = normalize(NORMAL - vec3(clamp(g.xy * 5.0, vec2(-0.6), vec2(0.6)), 0.0) * k);
			NORMAL = normalize(mix(NORMAL, fnm, k));
			vec3 fc = mix(vec3(0.80, 0.85, 0.90), vec3(0.98, 0.99, 1.0), smoothstep(0.28, 0.58, pf));
			ALBEDO = mix(ALBEDO, fc, k);
			ROUGHNESS = mix(ROUGHNESS, 0.8, k);
			SPECULAR = mix(SPECULAR, 0.3, k);
			EMISSION = mix(EMISSION, fc * 0.10, k);
		}
	}

}
"
const GLASS_SHADER := "
shader_type spatial;
render_mode diffuse_lambert, cull_back, depth_draw_never;
uniform vec4 tint = vec4(0.02, 0.03, 0.035, 0.26);
global uniform vec3 sky_top;
global uniform vec3 sky_hor;
uniform float foam_on = 0.0;
uniform float foam[8];
uniform vec3 foam_at;
uniform vec2 foam_h;
uniform vec3 foam_z;
varying vec3 fp;
float fh(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float fn(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(fh(i), fh(i + vec3(1,0,0)), f.x), mix(fh(i + vec3(0,1,0)), fh(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(fh(i + vec3(0,0,1)), fh(i + vec3(1,0,1)), f.x), mix(fh(i + vec3(0,1,1)), fh(i + vec3(1,1,1)), f.x), f.y), f.z);
}
// كم رغوة بهذي النقطة: الجهة المرشوشة، وتسيل لجوّه بخطوط
float foam_of(vec3 p, out float puff) {
	vec3 q = abs(p) / foam_z;
	if (q.x > 1.12 || q.z > 1.08 || q.y > 1.15 || p.y < -0.1) { puff = 0.0; return 0.0; }
	float s = atan(p.x, p.z) / 6.2831853 * 8.0 - 0.5;
	s = s < 0.0 ? s + 8.0 : s;
	int a = int(s) % 8;
	float v = mix(foam[a], foam[(a + 1) % 8], smoothstep(0.0, 1.0, fract(s)));
	float drip = fn(vec3(p.x * 7.0, p.y * 1.3, p.z * 7.0));
	float big = fn(p * 5.0);
	puff = big * 0.5 + fn(p * 13.0) * 0.32 + fn(p * 34.0) * 0.18;
	float need = drip * 0.45 + big * 0.35 + (1.0 - clamp(p.y / foam_z.y, 0.0, 1.0)) * 0.12;
	return smoothstep(need - 0.06, need + 0.1, v * 1.12 - 0.04);
}
// انعكاس المدينة على الصبغ: سما وغيم، صف بنايات بشبابيك، وشارع. يتحرك ويه السيارة
varying vec3 wp;
float h1(float n) { return fract(sin(n * 91.7) * 4375.5); }
vec3 city(vec3 r, float soft) {
	float az = atan(r.x, r.z) * 3.8197 + (wp.x + wp.z) * 0.10;
	float i = floor(az);
	float u = fract(az);
	float hb = mix(0.06, 0.30, h1(i));
	float hn = mix(0.06, 0.30, h1(i + 1.0));
	hb = mix(hb, hn, smoothstep(0.86 - soft, 0.86 + soft, u));
	vec3 sky = mix(sky_hor * 1.12, sky_top, smoothstep(0.05, 0.75, r.y));
	float cl = smoothstep(0.35, 0.95, sin(r.x * 5.0 + wp.x * 0.05) * sin(r.z * 4.0 + 1.3 + wp.z * 0.05) + 0.35 * sin(r.x * 11.0 - r.z * 7.0));
	sky += sky_hor * cl * 0.30 * smoothstep(0.15, 0.5, r.y);
	vec3 b = sky_hor * mix(0.06, 0.30, h1(i * 1.7 + 3.0));
	b += sky_hor * 0.22 * step(0.45, fract(r.y * 42.0)) * step(0.35, fract(u * 6.0)) * (1.0 - smoothstep(0.05, 0.4, soft));
	vec3 c = mix(b, sky, smoothstep(hb - soft * 0.4, hb + 0.015 + soft * 0.4, r.y));
	vec3 road = mix(sky_hor * 0.22, sky_hor * 0.06, smoothstep(0.0, -0.45, r.y));
	return mix(road, c, smoothstep(-0.03 - soft * 0.2, 0.02 + soft * 0.2, r.y));
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (foam_on > 0.5) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - foam_at;
		fp = vec3(w.x * foam_h.y - w.z * foam_h.x, w.y, w.x * foam_h.x + w.z * foam_h.y);
	}
}
void fragment() {
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 env = city(r, 0.03);
	float f = 0.05 + 0.95 * pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	// الجام: تضليل واحد على كل الشبابيك، طبقة وحدة بس (الوجه الي يمك)، والمصابيح ما تتضلل
	float win = step(max(abs(COLOR.r - 0.0627), max(abs(COLOR.g - 0.0863), abs(COLOR.b - 0.102))), 0.012);
	win = max(win, step(COLOR.a, 0.01));
	ALBEDO = mix(pow(COLOR.rgb, vec3(2.2)), tint.rgb, win);
	EMISSION = env * f * mix(0.75, 0.42, win);
	ROUGHNESS = 0.2;
	ALPHA = clamp(mix(COLOR.a * 0.8, tint.a, win) + f * mix(0.35, 0.22, win), 0.0, 0.97);
	if (foam_on > 0.5) {
		float pf;
		float k = foam_of(fp, pf);
		vec3 fc = mix(vec3(0.80, 0.85, 0.90), vec3(0.98, 0.99, 1.0), smoothstep(0.28, 0.58, pf));
		ALBEDO = mix(ALBEDO, fc, k);
		EMISSION = mix(EMISSION, fc * 0.10, k);
		ROUGHNESS = mix(ROUGHNESS, 0.8, k);
		ALPHA = mix(ALPHA, 0.97, k);
	}
}
"

var mat: Material
var shadow_mat: ShaderMaterial
var car_sh: Shader
var glass_sh: Shader
var clear_glass: ShaderMaterial
var parts: Dictionary = {}
var far_mats: Dictionary = {}
var lite: int = 1


func _init(m: Material) -> void:
	mat = m
	RenderingServer.global_shader_parameter_add("sky_top", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(0.1, 0.35, 0.5))
	RenderingServer.global_shader_parameter_add("sky_hor", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(0.8, 0.7, 0.5))
	car_sh = Shader.new()
	car_sh.code = CAR_SHADER
	glass_sh = Shader.new()
	glass_sh.code = GLASS_SHADER
	clear_glass = ShaderMaterial.new()
	clear_glass.shader = glass_sh
	# ظل ناعم تحت السيارة
	var ss := Shader.new()
	ss.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never;\nvoid fragment() { vec2 p = abs(UV - 0.5) * 2.0; float a = (1.0 - smoothstep(0.55, 1.0, p.x)) * (1.0 - smoothstep(0.7, 1.0, p.y)); ALBEDO = vec3(0.01, 0.03, 0.04); ALPHA = a * 0.62; }"
	shadow_mat = ShaderMaterial.new()
	shadow_mat.shader = ss


var lids: Dictionary = {}


static func half_len(k: String) -> float:
	return DATA[k]["l"]


static func lin(hex: String) -> Vector3:
	var c: Color = Color(hex).srgb_to_linear()
	return Vector3(c.r, c.g, c.b)


func sky(top: Color, hor: Color) -> void:
	var a: Color = top.srgb_to_linear()
	var b: Color = hor.srgb_to_linear()
	RenderingServer.global_shader_parameter_set("sky_top", Vector3(a.r, a.g, a.b))
	RenderingServer.global_shader_parameter_set("sky_hor", Vector3(b.r, b.g, b.b))


# مجسم مشترك بين كل السيارات من نفس النوع
func _mesh(art: String, key: String, l: Array) -> ArrayMesh:
	var k: String = art + key
	if parts.has(k):
		return parts[k]
	var m := ArrayMesh.new()
	for r in l:
		var ar: Array = M3d.arrays(art, r, false)
		if art == "suv" and int(r["g"]) != 1:
			_open_back(ar)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		m.surface_set_name(m.get_surface_count() - 1, "g" if int(r["g"]) == 1 else "b")
	if l.is_empty():
		m = null
	parts[k] = m
	return m


# الجيب: شبابيكه الي ورا جانت مرسومة سودة على صندوق مسدود. ينفتح مكانها ويصير جام حقيقي
func _open_back(a: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var dark: Array = []
	var side: Array = []
	for i in range(0, ix.size() - 5, 3):
		# كل لوح أربع نقاط ورا بعض
		var q: int = mini(ix[i], mini(ix[i + 1], ix[i + 2]))
		if maxi(ix[i], maxi(ix[i + 1], ix[i + 2])) - q > 3 or v[q].z > -0.9 or v[q].y < 0.9:
			continue
		var ar: float = (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]]).length()
		var o: Array = [q, i]
		if ar > 0.5 and c[q].r < 0.06 and c[q].g < 0.07 and absf(n[q].y) < 0.5:
			dark.append(o)
		elif ar > 0.8 and absf(c[q].r - 0.5) < 0.02 and absf(n[q].y) < 0.5:
			side.append(o)
	var kill: Dictionary = {}
	var pairs: Dictionary = {}
	for d in dark:
		for z in side:
			if n[d[0]].dot(n[z[0]]) > 0.95 and signf(v[d[0]].x + v[d[0] + 1].x + v[d[0] + 2].x) == signf(v[z[0]].x + v[z[0] + 1].x + v[z[0] + 2].x) or absf(n[d[0]].z) > 0.8 and absf(n[z[0]].z) > 0.8:
				kill[d[1]] = true
				kill[z[1]] = true
				pairs[z[0]] = d[0]
	if pairs.is_empty():
		return
	var o := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		if not kill.has(i):
			o.append_array([ix[i], ix[i + 1], ix[i + 2]])
	for z in pairs:
		var d: int = pairs[z]
		var b0: int = v.size()
		# زوايا الشباك: أقرب زاوية لكل زاوية من اللوح
		for w in 2:
			for k in 4:
				v.append(v[z + k])
				n.append(n[z] * (1.0 if w == 0 else -1.0))
				c.append(c[z] if w == 0 else c[d])
				u.append(u[z])
			for k in 4:
				var best: int = d
				for j in 4:
					if v[d + j].distance_to(v[z + k]) < v[best].distance_to(v[z + k]):
						best = d + j
				v.append(v[best])
				n.append(n[z] * (1.0 if w == 0 else -1.0))
				c.append(c[z] if w == 0 else c[d])
				u.append(u[z])
			for k in 4:
				var e: Array = [b0 + w * 8 + k, b0 + w * 8 + (k + 1) % 4, b0 + w * 8 + 4 + (k + 1) % 4, b0 + w * 8 + 4 + k]
				for t in [[e[0], e[1], e[2]], [e[0], e[2], e[3]]]:
					# الوجه لبرّه حسب اتجاه السطح
					var f: Vector3 = (v[t[1]] - v[t[0]]).cross(v[t[2]] - v[t[0]])
					o.append_array([t[0], t[2], t[1]] if f.dot(n[t[0]]) > 0.0 else t)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = o


func _inst(m: ArrayMesh, body_m: Material, glass_m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	for i in m.get_surface_count():
		mi.set_surface_override_material(i, glass_m if m.surface_get_name(i) == "g" else body_m)
	return mi


func paint_mat(art: String, hex: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = car_sh
	if hex == "":
		var p: Array = M3d.head(art)["paint"]
		var c := Color(p[0], p[1], p[2]).srgb_to_linear()
		m.set_shader_parameter("paint", Vector3(c.r, c.g, c.b))
	else:
		m.set_shader_parameter("paint", lin(hex))
	return m


func _shadow(w: float, l: float, y: float) -> MeshInstance3D:
	var sh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, l)
	pm.material = shadow_mat
	sh.mesh = pm
	sh.position.y = y
	return sh


# سيارة بعيدة: مجسمين بس، للزحمة والمعارض
func make(kind: String, hex: String, _still: bool = true) -> Node3D:
	var d: Dictionary = DATA[kind]
	var art: String = d["art"]
	var g := Node3D.new()
	var key: String = art + hex
	if not far_mats.has(key):
		far_mats[key] = paint_mat(art, hex)
	var mi: MeshInstance3D = _inst(_mesh(art, "far", M3d.head(art)["far"]), far_mats[key], clear_glass)
	g.add_child(mi)
	g.add_child(_shadow(d["w"] * 2.0 + 0.7, d["l"] * 2.0 + 0.9, 0.05))
	for q in M3d.head(art)["plate"]:
		if float(q[2]) < 0.0:
			_plate(g, q)
	g.set_meta("far", mi)
	g.set_meta("wheels", [])
	g.set_meta("r", 0.36)
	return g


const UP := [0.0, -0.07, 0.16, 0.42]
const WHEEL_K := [1.0, 1.0, 1.16, 1.5]
const OUT := [0.0, 0.0, 0.05, 0.22]
const NEON := ["", "2aa8ff", "ff3b30", "35e06f", "b04dff", "ffffff"]
const RIMS := ["", "e9eef0", "d9a520", "101316", "b9c6ca"]
const TINT := [Vector4(0.03, 0.045, 0.05, 0.10), Vector4(0.02, 0.03, 0.035, 0.26), Vector4(0.01, 0.015, 0.02, 0.42), Vector4(0.0, 0.0, 0.0, 0.58)]


func _glass(_tint: int) -> Material:
	return clear_glass


# لون البدي حسب الصبغ والنظافة
func tone(c: Dictionary) -> String:
	var col := Color(c["c"])
	var p: float = c["p"]
	if p < 0.5:
		col = col.lerp(Color("8a6a52"), 0.4 * (1.0 - p * 2.0))
	return col.to_html(false)


# مركبة كاملة بقطعها: أبواب تنفتح وتايرات تلف وستيرن
func model(kind: String, hex: String, lv: int) -> Node3D:
	var d: Dictionary = DATA[kind]
	var art: String = d["art"]
	var h: Dictionary = M3d.head(art)
	var bm: ShaderMaterial = paint_mat(art, hex)
	var gm := ShaderMaterial.new()
	gm.shader = glass_sh
	var g := Node3D.new()
	var hull := Node3D.new()
	g.add_child(hull)
	var nodes: Array = []
	var wheels: Array = []
	var doors: Dictionary = {}
	var r: float = 0.36
	for i in h["parts"].size():
		var p: Dictionary = h["parts"][i]
		var nm: String = p["n"]
		var n := Node3D.new()
		var t := Vector3(p["t"][0], p["t"][1], p["t"][2])
		var q := Quaternion(p["q"][0], p["q"][1], p["q"][2], p["q"][3]).normalized()
		var hold: Node3D = n
		var wheel: bool = nm.begins_with("Wheel")
		n.position = t
		if wheel:
			# محور يلف بالاستدارة، وجوّاه محور يدور، وجوّاه المجسم
			var s := Node3D.new()
			n.add_child(s)
			hold = Node3D.new()
			hold.quaternion = q
			s.add_child(hold)
			wheels.append([n, s, nm])
			if int(p["p"]) <= 0:
				r = t.y
		else:
			n.quaternion = q
		# النقلات محسوبة على الأب، وكل القطع بنفس اتجاه البدي
		var pr: int = int(p["p"])
		if pr < 0:
			hull.add_child(n)
		elif wheel and pr == 0 and h["parts"][0]["n"] != "Motorcycle" and h["parts"][0]["n"] != "Scooter":
			g.add_child(n)
		else:
			nodes[pr].add_child(n)
		nodes.append(hold if not wheel else n)
		var m: ArrayMesh = _mesh(art, "%d_%d" % [i if not wheel else _same(h, i), lv], p["l"][lv])
		if m != null:
			var mi: Node3D = _inst(m, bm, gm)
			hold.add_child(mi)
			# فواصل الأبواب أنعم: الباب يكبر 3 ملم من كل جهة حوالين مركزه
			if nm.begins_with("Door") or nm in ["Hood", "Trunk", "Tailgate", "Bonnet"]:
				var ab: AABB = m.get_aabb()
				var sc := Vector3(1.0, 1.0 + 0.007 / maxf(ab.size.y, 0.3), 1.0 + 0.007 / maxf(ab.size.z, 0.3))
				mi.transform = Transform3D(Basis.from_scale(sc), ab.get_center() * (Vector3.ONE - sc)) * mi.transform
		if p.has("open") and nm.begins_with("Door"):
			var ax: Array = p["open"]["axis"]
			var bb: AABB = m.get_aabb() if m != null else AABB(Vector3(-0.1, -0.3, -1.0), Vector3(0.2, 0.8, 1.0))
			var sx: float = signf(t.x)
			var hn := Vector3(bb.position.x + (bb.size.x if sx > 0.0 else 0.0), bb.position.y + bb.size.y * (0.56 if bb.size.y > 0.75 else 0.75), bb.position.z + 0.14)
			doors[nm] = [n, deg_to_rad(float(p["open"]["deg"])), 0.0, 0.0, Vector3(ax[0], ax[1], ax[2]).normalized(), q, hn]
		elif nm == "Steering_Wheel":
			g.set_meta("sw", [n, q])
		elif nm == "Fork":
			g.set_meta("fork", [n, q])
	g.set_meta("hull", hull)
	g.set_meta("wheels", wheels)
	g.set_meta("doors", doors)
	g.set_meta("r", r)
	g.set_meta("mat", bm)
	g.set_meta("glass", gm)
	g.set_meta("kind", kind)
	var sh: MeshInstance3D = _shadow(d["w"] * 2.0 + (0.7 if not TWO.has(kind) else 0.15), d["l"] * 2.0 + (0.9 if not TWO.has(kind) else 0.3), 0.05)
	g.add_child(sh)
	if TWO.has(kind):
		g.set_meta("sh", sh)
	return g


# مقعد راكب: مكان فارغ جوّه السيارة، والي يركب ينحط عليه بالضبط
class Seat extends Node3D:
	var grips: Array = []
	var pegs: Array = []
	var lean: float = 0.0
	var door: String = ""
	var stand: Vector2 = Vector2.ZERO
	# نفس مكان راكب التكسي
	var back: bool = false


# التايرات المتشابهة تشترك بنفس المجسم
func _same(h: Dictionary, i: int) -> int:
	var l: Array = h["parts"][i]["l"]
	for k in i:
		if h["parts"][k]["n"].begins_with("Wheel") and h["parts"][k]["l"] == l:
			return k
	return i


func _rider(look: Dictionary, _at: Vector3, hands: Array, pegs: Array, lean: float) -> Node3D:
	var man: Node3D = person(look)
	man.state("ride" if not pegs.is_empty() else "drive")
	man.lean = lean
	man.set_meta("h", hands)
	man.set_meta("p", pegs)
	return man


# نكعّد الشخص: حوضه بهاي النقطة، ونحوّل أماكن اليدين لمكانه
func _sit_at(man: Node3D, at: Vector3, k: float = 1.0) -> void:
	man.scale = Vector3.ONE * k
	man.position = at + Human.seat_off(man.g == "f") * k
	man.grips = []
	man.pegs = []
	for v in man.get_meta("h"):
		man.grips.append((v - man.position) / k)
	for v in man.get_meta("p"):
		man.pegs.append((v - man.position) / k)


# معلومات الصعود: ماطور، ارتفاع الأرضية، نص العرض، ومكشوفة لو لا
func _mount(n: Node3D, kind: String, seat: Vector3) -> void:
	var d: Dictionary = DATA[kind]
	n.set_meta("mount", {"two": TWO.has(kind), "floor": float(d.get("floor", 0.0)), "seat": seat, "w": float(d["w"]), "duck": 0.0 if d.has("open") or TWO.has(kind) or float(d.get("floor", 0.0)) > 0.9 else 1.0})


# السگف فوگ راس السايق والراكب الي ورا. الي راسه يطلع ينزل بمقعده ويرجع ليورا
static var RIM_Y: float = 0.02
static var RIM_Z: float = -0.122
# مقود الدراجات: وسط المسكة اليسار واتجاهها، مقاسة من المجسم
const BAR := {"scooter": [Vector3(0.310, 0.985, 0.198), Vector3(1, 0, -0.25)], "race": [Vector3(0.315, 0.889, 0.320), Vector3(1, -0.10, -0.35)], "tour": [Vector3(0.355, 1.058, 0.165), Vector3(0.78, -0.10, -0.62)], "chopper": [Vector3(0.390, 1.193, 0.138), Vector3(0.80, -0.10, -0.60)]}
# نص قطر حافة الستيرن وميلانه لكل نوع، مقاسة من المجسم
const SW_RIM := {"classic": [0.2001, Vector3(0, -0.344, 0.939)], "pickup": [0.1992, Vector3(0, -0.468, 0.884)], "roadster": [0.2013, Vector3(0, -0.377, 0.926)], "royal": [0.2036, Vector3(0, -0.375, 0.927)], "sedan": [0.1917, Vector3(0, -0.379, 0.925)], "semi": [0.2251, Vector3(0, -0.642, 0.767)], "sport": [0.1745, Vector3(0, -0.298, 0.954)], "suv": [0.1992, Vector3(0, -0.468, 0.884)], "taxi": [0.1917, Vector3(0, -0.379, 0.925)], "tipper": [0.2254, Vector3(0, -0.528, 0.849)]}
const SW_UP := {"classic": [0.07, 0.03], "roadster": [0.065, 0.025], "semi": [0.07, 0.04], "suv": [0.042, 0.015], "pickup": [0.02, 0.01], "tipper": [0.22, 0.03]}
const ROOF := {"sedan": [1.32, 1.18], "taxi": [1.32, 1.18], "sport": [1.07, 1.07], "royal": [1.58, 1.46]}


# يرجع [نزول المقعد، الحجم، الميلان]
static func _fit(kind: String, back: bool, rec: float) -> Array:
	if TWO.has(kind):
		return [0.0, 1.0, rec]
	var k: float = 0.93
	var le: float = minf(rec, -0.42) if back and ROOF.has(kind) else rec
	if not ROOF.has(kind):
		return [0.0, k, le]
	var y: float = DATA[kind]["back" if back else "seat"][1]
	var tall: float = 0.99 * cos(le)
	var more: float = y + tall * k - float(ROOF[kind][1 if back else 0])
	var drop: float = clampf(more, 0.0, 0.09)
	return [drop, maxf(0.80, k - maxf(0.0, more - drop) / tall), le]


func _seat(hull: Node3D, kind: String, p: Vector3, door_n: String, grips: Array, pegs: Array, lean: float, side: float, back: bool) -> Seat:
	var q := Seat.new()
	var ft: Array = _fit(kind, p.z < float(DATA[kind]["seat"][2]) - 0.3, lean)
	var k: float = ft[1]
	p.y -= float(ft[0])
	lean = ft[2]
	q.scale = Vector3.ONE * k
	q.position = p + Human.seat_off(false) * k
	for v in grips:
		q.grips.append((v - q.position) / k)
	for v in pegs:
		q.pegs.append((v - q.position) / k)
	q.lean = lean
	q.door = door_n
	q.stand = Vector2(side, p.z + 0.1)
	q.back = back
	hull.add_child(q)
	_mount(q, kind, p)
	return q


# مقاعد الركاب: صالون 3، ذات البابين والشاحنة 1، الماطور الكبير 1
func _seats(g: Node3D, hull: Node3D, kind: String) -> void:
	var d: Dictionary = DATA[kind]
	var out: Array = []
	if TWO.has(kind):
		if kind != "bike" and kind != "scooter":
			var s: Vector3 = v3(d["seat"])
			var pg: Vector3 = v3(d["peg"])
			out.append(_seat(hull, kind, s + Vector3(0, 0.08, -0.36), "", [Vector3(0.17, s.y + 0.24, s.z + 0.06), Vector3(-0.17, s.y + 0.24, s.z + 0.06)], [Vector3(0.25, pg.y + 0.06, s.z - 0.02), Vector3(-0.25, pg.y + 0.06, s.z - 0.02)], minf(0.18, float(d["lean"]) + 0.06), float(d["side"]), true))
		g.set_meta("seats", out)
		return
	var ds: Dictionary = g.get_meta("doors")
	var a: Vector3 = v3(d["seat"])
	var b: Vector3 = v3(d["back"])
	var fl: float = d["floor"]
	var side: float = d["side"]
	var l: Array = [["Door_R", b, -1.0, true]]
	if ds.has("Door_RL"):
		l = [["Door_FR", Vector3(-a.x, a.y, a.z), -1.0, false], ["Door_RR", b, -1.0, true], ["Door_RL", Vector3(-b.x, b.y, b.z), 1.0, false]]
	for q in l:
		var p: Vector3 = q[1]
		var fz: float = 0.74 if q[0] == "Door_FR" or q[0] == "Door_R" else 0.55
		out.append(_seat(hull, kind, p, q[0], [], [Vector3(p.x + 0.12, fl, p.z + fz), Vector3(p.x - 0.12, fl, p.z + fz + 0.02)], d["rec"], side * float(q[2]), q[3]))
	g.set_meta("seats", out)


# أوقات الصعود: a من يبدي يدخل، d شگد ياخذ
static func times(n: Node3D) -> Dictionary:
	var m: Dictionary = n.get_meta("mount", {})
	if m.get("two", false):
		return {"a": 0.2, "d": 1.25}
	return {"a": 0.8, "d": 2.1 if float(m.get("floor", 0.0)) > 0.9 else 1.3}


static func door_goal(n: Node3D, nm: String) -> float:
	return n.get_meta("doors")[nm][3] if n.has_meta("doors") and n.get_meta("doors").has(nm) else 0.0


# مكان يدة الباب هسه إذا الباب يتحرك، حتى الإيد تبقى عليها
static func hand_on(n: Node3D, nm: String) -> Vector3:
	if nm == "" or not n.has_meta("doors") or not n.get_meta("doors").has(nm):
		return Vector3.INF
	var d: Array = n.get_meta("doors")[nm]
	if d[2] == d[3]:
		return Vector3.INF
	return d[0].global_transform * d[6]


static func v3(a: Array, m: float = 1.0) -> Vector3:
	return Vector3(a[0] * m, a[1], a[2])


# سيارة اللاعب بكل تعديلاتها، من جوّه وبرّه
func make_player(c: Dictionary, look: Dictionary, lv: int = -1) -> Node3D:
	var kind: String = c["k"]
	if kind == "bike":
		return _bicycle(c, look)
	var d: Dictionary = DATA[kind]
	if lv < 0:
		lv = lite
	var g: Node3D = model(kind, tone(c), lv)
	var hull: Node3D = g.get_meta("hull")
	var bm: ShaderMaterial = g.get_meta("mat")
	bm.set_shader_parameter("dirt", clampf(1.0 - float(c["d"]) * 1.25, 0.0, 1.0) * 0.85)
	var two: bool = TWO.has(kind)
	if two:
		var gr: Vector3 = v3(d["grip"])
		var pg: Vector3 = v3(d["peg"])
		if kind != "scooter":
			look = look.duplicate()
			look["cover"] = "helmet"
			look["coverc"] = tone(c)
		if look.has("mh") and not str(look["mh"].get("hat", "")).begins_with("helm") and str(look["mh"].get("hat", "")) != "culturalibre_motorcycle_helmet":
			look = look.duplicate()
			look["mh"] = look["mh"].duplicate()
			look["mh"]["hat"] = "culturalibre_motorcycle_helmet"
			look["mh"].erase("hatc")
		var man: Node3D = _rider(look, Vector3.ZERO, [gr, Vector3(-gr.x, gr.y, gr.z)], [pg, Vector3(-pg.x, pg.y, pg.z)], d["lean"])
		hull.add_child(man)
		_sit_at(man, v3(d["seat"]))
		if str(c.get("job", "")) == "box":
			var bo := Buf.new()
			var st: Array = d["seat"]
			bo.box(0, st[1] + 0.02, st[2] - 0.52, 0.46, 0.42, 0.42, "c8261c")
			bo.box(0, st[1] + 0.44, st[2] - 0.52, 0.49, 0.04, 0.45, "ffffff")
			var bi := MeshInstance3D.new()
			bi.mesh = bo.mesh(mat)
			hull.add_child(bi)
		g.set_meta("driver", man)
		g.set_meta("two", true)
		g.set_meta("pedal", false)
		_mount(man, kind, v3(d["seat"]))
		_seats(g, hull, kind)
		return g
	var mods: Dictionary = c["m"]
	var h: int = clampi(int(mods["h"]), 0, 3)
	var r0: float = g.get_meta("r")
	hull.position.y = UP[h] + r0 * (WHEEL_K[h] - 1.0)
	g.set_meta("hull_y", hull.position.y)
	for w in g.get_meta("wheels"):
		w[0].position.y = r0 * WHEEL_K[h]
		w[0].position.x += signf(w[0].position.x) * OUT[h]
		w[1].scale = Vector3(WHEEL_K[h] * (1.12 if h >= 2 else 1.0), WHEEL_K[h], WHEEL_K[h])
	g.set_meta("r", r0 * WHEEL_K[h])
	var rm: String = RIMS[clampi(int(mods["r"]), 0, 4)]
	if rm != "":
		bm.set_shader_parameter("rim", lin(rm))
	var gm: ShaderMaterial = g.get_meta("glass")
	gm.set_shader_parameter("tint", TINT[clampi(int(mods["t"]), 0, 3)])
	var o := Buf.new()
	# السبويلر
	var sp: int = int(mods["s"])
	if sp > 0 and d.has("deck"):
		var y: float = d["deck"][0]
		var z: float = d["deck"][1]
		var w2: float = d["w"] * 1.6
		if sp == 1:
			o.box(0, y, z, w2, 0.05, 0.22, tone(c))
			o.box(0, y + 0.05, z - 0.07, w2, 0.045, 0.10, "15191c")
		else:
			for s in [-0.45, 0.45]:
				o.box(s, y - 0.06, z, 0.05, 0.36, 0.14, "15191c")
			o.box(0, y + 0.30, z - 0.03, w2, 0.04, 0.34, "15191c")
			for s in [-1.0, 1.0]:
				o.box(s * w2 / 2.0, y + 0.22, z - 0.03, 0.035, 0.2, 0.38, tone(c))
	if kind == "sport":
		# قواعد الجناح الي ويه السيارة
		for s in [-0.47, 0.47]:
			o.box(s, 0.84, -1.95, 0.045, 0.23, 0.17, "15191c")
	var sg: String = str(c.get("job", ""))
	if sg == "taxi" and HOOD.has(kind):
		# لمبة صفرة صغيرة على البنيد: هذا يشتغل تكسي
		var hd: Array = HOOD[kind]
		o.box(0, float(hd[0]) - 0.01, hd[1], 0.15, 0.03, 0.10, "20262a")
		var lm := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.12, 0.055, 0.075)
		var ym := StandardMaterial3D.new()
		ym.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ym.albedo_color = Color("ffd21f")
		bx.material = ym
		lm.mesh = bx
		lm.position = Vector3(0, float(hd[0]) + 0.045, hd[1])
		hull.add_child(lm)
	elif sg == "box":
		_trunk(g, kind, int(c.get("load", 0)))
	if o.v.size() > 0:
		var om := MeshInstance3D.new()
		om.mesh = o.mesh(mat)
		hull.add_child(om)
	# لوحة الأرقام
	for q in M3d.head(d["art"])["plate"]:
		_plate(hull, q)
	# النيون تحت السيارة
	var ne: int = clampi(int(mods["n"]), 0, 5)
	if ne > 0:
		var np := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(d["w"] * 2.0 + 1.3, d["l"] * 2.0 + 1.2)
		var nm := ShaderMaterial.new()
		var ns := Shader.new()
		ns.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never;\nuniform vec3 col;\nvoid fragment() { vec2 p = abs(UV - 0.5) * 2.0; float a = (1.0 - smoothstep(0.35, 1.0, p.x)) * (1.0 - smoothstep(0.55, 1.0, p.y)); ALBEDO = col * a; }"
		nm.shader = ns
		nm.set_shader_parameter("col", lin(NEON[ne]))
		pm.material = nm
		np.mesh = pm
		np.position.y = 0.07
		g.add_child(np)
	# السايق والراكب
	var seat: Vector3 = v3(d["seat"])
	var fl: float = d["floor"]
	var ft: Array = _fit(kind, false, d["rec"])
	seat.y -= float(ft[0])
	# الركب مفتوحة شوية، والستيرن مرفوع: ما يدخل بالفخذ
	var man2: Node3D = _rider(look, seat, [], [Vector3(seat.x + 0.185, fl, seat.z + 0.76), Vector3(seat.x - 0.185, fl, seat.z + 0.78)], ft[2])
	hull.add_child(man2)
	var sw: Array = g.get_meta("sw")
	sw[0].position += Vector3(0, SW_UP.get(kind, [0.0, 0.0])[0], SW_UP.get(kind, [0.0, 0.0])[1])
	# المعصم على حافة الستيرن من جهة السايق، والأصابع تلف عليها
	var rr: float = 0.205 if kind in ["tipper", "semi"] else (0.175 if kind == "sport" else 0.195)
	man2.set_meta("rim", rr)
	var ry: float = 0.05 if kind == "sport" else RIM_Y
	man2.set_meta("h", [Vector3(sw[0].position.x + rr, sw[0].position.y + ry, sw[0].position.z + RIM_Z), Vector3(sw[0].position.x - rr, sw[0].position.y + ry, sw[0].position.z + RIM_Z)])
	_sit_at(man2, seat, ft[1])
	g.set_meta("driver", man2)
	_mount(man2, kind, seat)
	_seats(g, hull, kind)
	var pas: Dictionary = c.get("pas", {})
	if not pas.is_empty():
		var pn: Node3D = person(pas)
		pn.state("sit")
		hull.add_child(pn)
		var bf: Array = _fit(kind, float(d["back"][2]) < float(d["seat"][2]) - 0.3, d["rec"])
		pn.lean = bf[2]
		pn.set_meta("h", [])
		var bk: Vector3 = v3(d["back"])
		pn.set_meta("p", [Vector3(bk.x + 0.12, fl, bk.z + 0.55), Vector3(bk.x - 0.12, fl, bk.z + 0.57)])
		_sit_at(pn, bk - Vector3(0, float(bf[0]), 0), bf[1])
	return g


# غطا الصندوق الي ورا: [بداية الغطا z، ارتفاعه، نص العرض، نهاية السيارة]
const LID := {"sedan": [-1.52, 1.12, 0.70, -2.5], "taxi": [-1.52, 1.12, 0.70, -2.5], "roadster": [-1.25, 0.79, 0.56, -2.2], "classic": [-1.3, 0.79, 0.56, -2.34], "royal": [-1.95, 1.17, 0.74, -2.9], "sport": [-1.3, 0.97, 0.62, -2.25]}
# سيارة مكشوفة من ورا: الصناديق تنحط على الگاع مالتها [z، ارتفاع، نص العرض، نص الطول]
const HATCH := {"suv": [-2.38, 1.83, 1.10]}
const BED := {"suv": [-2.06, 0.80, 0.62, 0.42], "pickup": [-2.72, 0.47, 0.66, 0.42], "tipper": [-1.2, 1.5, 0.8, 1.4], "semi": [-2.75, 1.12, 0.5, 0.6]}
# لمبة شغل التكسي على البنيد: [ارتفاع، z]
const HOOD := {"suv": [1.07, 1.6], "sedan": [0.93, 1.55], "taxi": [0.93, 1.55], "pickup": [1.17, 1.6], "roadster": [0.79, 1.4], "classic": [0.78, 1.45], "royal": [1.12, 1.75], "sport": [0.70, 1.45], "tipper": [3.04, 3.4], "semi": [1.73, 3.0]}
const BOXC := ["c98d4f", "2b6c8f", "e0b070", "b5402f", "3f7f57", "a8743c", "8a4fd0", "e9d3a4", "d08a35"]


# صناديق البضاعة: أحجام وألوان حسب الرقم. ترجع [مكان، قياس، لون]
static func cargo_list(sd: int, hx: float, hz: float, top: float) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = sd * 7919 + 3
	var out: Array = []
	var x: float = -hx
	while x < hx - 0.16:
		var w: float = minf(r.randf_range(0.20, 0.52), hx - x)
		var z: float = -hz
		while z < hz - 0.16 and out.size() < 7:
			var d: float = minf(r.randf_range(0.22, 0.50), hz - z)
			var h: float = minf(r.randf_range(0.14, 0.42), top)
			out.append([Vector3(x + w / 2.0, 0, z + d / 2.0), Vector3(w - 0.03, h, d - 0.03), BOXC[r.randi() % BOXC.size()]])
			if h < top - 0.16 and r.randf() < 0.5:
				out.append([Vector3(x + w / 2.0, h, z + d / 2.0), Vector3(w * 0.7, minf(0.15, top - h), d * 0.7), BOXC[r.randi() % BOXC.size()]])
			z += d
		x += w
	return out


func cargo_box(q: Array) -> MeshInstance3D:
	var s: Vector3 = q[1]
	var o := Buf.new()
	o.box(0, 0, 0, s.x, s.y, s.z, q[2])
	# شريط لاصق وورقة العنوان
	o.box(0, -0.002, 0, minf(0.05, s.x * 0.3), s.y + 0.006, s.z + 0.006, "efe4c8")
	o.box(s.x * 0.24, s.y * 0.45, 0, s.x * 0.24, s.y * 0.3, s.z + 0.01, "ffffff")
	var i := MeshInstance3D.new()
	i.mesh = o.mesh(mat)
	i.position = q[0]
	return i


# يفصل غطا الصندوق عن البدي حتى ينفتح، ويحط الصناديق جوّاه
func _trunk(g: Node3D, kind: String, sd: int) -> void:
	var hull: Node3D = g.get_meta("hull")
	var hold := Node3D.new()
	hull.add_child(hold)
	var hx: float
	var hz: float
	var top: float = 0.36
	if BED.has(kind):
		var e: Array = BED[kind]
		hold.position = Vector3(0, e[1], e[0])
		hx = e[2]
		hz = e[3]
		top = 0.6
		if HATCH.has(kind):
			_split(g, kind, HATCH[kind])
			# المكان من جوّه لما ينفتح الباب الوراني
			var u := Buf.new()
			var k := Color("1b1e21")
			var p := Vector3(-0.68, 0.79, -2.34)
			var q := Vector3(0.68, 1.76, -1.15)
			u.quad(Vector3(p.x, p.y, q.z), Vector3(q.x, p.y, q.z), Vector3(q.x, p.y, -2.52), Vector3(p.x, p.y, -2.52), k)
			u.quad(Vector3(p.x, q.y, p.z), Vector3(q.x, q.y, p.z), Vector3(q.x, q.y, q.z), Vector3(p.x, q.y, q.z), k)
			u.quad(Vector3(q.x, p.y, q.z), Vector3(p.x, p.y, q.z), Vector3(p.x, q.y, q.z), Vector3(q.x, q.y, q.z), k)
			u.quad(Vector3(p.x, p.y, q.z), Vector3(p.x, p.y, -2.5), Vector3(p.x, q.y, p.z), Vector3(p.x, q.y, q.z), k)
			u.quad(Vector3(q.x, p.y, -2.5), Vector3(q.x, p.y, q.z), Vector3(q.x, q.y, q.z), Vector3(q.x, q.y, p.z), k)
			var ui := MeshInstance3D.new()
			ui.mesh = u.mesh(mat)
			hull.add_child(ui)
	else:
		var l: Array = LID[kind]
		var hy: float = l[1]
		hx = float(l[2]) - 0.10
		hz = (float(l[0]) - float(l[3])) / 2.0 - 0.16
		var mz: float = (float(l[0]) + float(l[3])) / 2.0 + 0.04
		hold.position = Vector3(0, hy - 0.50, mz)
		top = 0.38
		_split(g, kind, l)
		# حوض الصندوق من جوّه
		var o := Buf.new()
		var c := Color("1b1e21")
		var a := Vector3(-hx - 0.05, hy - 0.52, mz - hz - 0.05)
		var b := Vector3(hx + 0.05, hy - 0.06, mz + hz + 0.05)
		o.quad(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z), c)
		o.quad(Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), c)
		o.quad(Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), c)
		o.quad(Vector3(a.x, a.y, b.z), Vector3(a.x, a.y, a.z), Vector3(a.x, b.y, a.z), Vector3(a.x, b.y, b.z), c)
		o.quad(Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), c)
		var ti := MeshInstance3D.new()
		ti.mesh = o.mesh(mat)
		hull.add_child(ti)
	var list: Array = []
	for q in cargo_list(maxi(1, sd), hx, hz, top):
		var i: MeshInstance3D = cargo_box(q)
		i.visible = sd > 0
		hold.add_child(i)
		list.append(i)
	g.set_meta("hold", hold)
	g.set_meta("cargo", list)
	g.set_meta("room", [hx, hz, top])


func _split(g: Node3D, kind: String, l: Array) -> void:
	var hull: Node3D = g.get_meta("hull")
	var part: Node3D = hull.get_child(0)
	var mi: MeshInstance3D = null
	for q in part.get_children():
		if q is MeshInstance3D and mi == null:
			mi = q
	if mi == null or mi.mesh == null:
		return
	var key: String = "%s_%d" % [kind, mi.mesh.get_instance_id()]
	if not lids.has(key):
		var t: Transform3D = part.transform
		var m0: ArrayMesh = mi.mesh
		var body := ArrayMesh.new()
		var lid := ArrayMesh.new()
		for s in m0.get_surface_count():
			var a: Array = m0.surface_get_arrays(s)
			var nm: String = m0.surface_get_name(s)
			if nm == "b" or HATCH.has(kind):
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				var i0 := PackedInt32Array()
				var i1 := PackedInt32Array()
				var zf: float = float(l[0]) - t.origin.z
				var ylow: float = float(l[1]) - 0.17 - t.origin.y
				var hh: bool = HATCH.has(kind)
				for k in range(0, ix.size(), 3):
					var p: Vector3 = v[ix[k]]
					var up: bool = false
					if hh:
						var h3: Vector3 = (p + v[ix[k + 1]] + v[ix[k + 2]]) / 3.0
						up = h3.z < zf + 0.08 and h3.y > float(l[2]) - t.origin.y
					elif p.z < zf + 0.3 and p.y > ylow - 0.2:
						var p1: Vector3 = v[ix[k + 1]]
						var p2: Vector3 = v[ix[k + 2]]
						var c: Vector3 = (p + p1 + p2) / 3.0
						up = c.z < zf and c.y > ylow and c.y < float(l[1]) + 0.12 - t.origin.y and absf(c.x) < float(l[2]) and absf((p1 - p).cross(p2 - p).normalized().y) > 0.45
					if up:
						i1.append_array([ix[k], ix[k + 1], ix[k + 2]])
					else:
						i0.append_array([ix[k], ix[k + 1], ix[k + 2]])
				if i1.size() > 0:
					var b: Array = a.duplicate()
					b[Mesh.ARRAY_INDEX] = i1
					lid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
					lid.surface_set_name(lid.get_surface_count() - 1, nm)
				a[Mesh.ARRAY_INDEX] = i0
			body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			body.surface_set_name(body.get_surface_count() - 1, nm)
		lids[key] = [body, lid]
	var r: Array = lids[key]
	if r[1].get_surface_count() == 0:
		return
	mi.mesh = r[0]
	var hinge := Vector3(0, l[1], l[0])
	var n := Node3D.new()
	n.position = hinge
	hull.add_child(n)
	var li := MeshInstance3D.new()
	li.mesh = r[1]
	for w in r[1].get_surface_count():
		li.set_surface_override_material(w, g.get_meta("glass" if r[1].surface_get_name(w) == "g" else "mat"))
	li.transform = Transform3D(Basis.IDENTITY, -hinge) * part.transform * mi.transform
	n.add_child(li)
	g.get_meta("doors")["Trunk"] = [n, deg_to_rad(84.0 if HATCH.has(kind) else 66.0), 0.0, 0.0, Vector3.RIGHT, Quaternion.IDENTITY, Vector3.ZERO]


# اللوحة: سودة بإطار أصفر واسم اللعبة بالأصفر، بدون رقم
static var pl_mat: ShaderMaterial = null


func _plate(hull: Node3D, q: Array) -> void:
	if pl_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode cull_back, specular_schlick_ggx;\nvarying vec2 s;\nvoid vertex() { s = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)); }\nfloat bx(vec2 p, vec2 b, float r) { vec2 d = abs(p) - b + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }\nvoid fragment() { vec2 p = (UV - 0.5) * s; float d = bx(p, s * 0.5, 0.014); if (d > 0.0) { discard; } float e = fwidth(d) + 0.0002; float f = smoothstep(-0.0115 - e, -0.0115 + e, d) * (1.0 - smoothstep(-0.0035 - e, -0.0035 + e, d)); ALBEDO = mix(vec3(0.006, 0.007, 0.009), vec3(0.95, 0.56, 0.02), f); ROUGHNESS = 0.42; }"
		pl_mat = ShaderMaterial.new()
		pl_mat.shader = sh
	var w: float = maxf(float(q[3]) + 0.016, 0.36)
	var h: float = maxf(float(q[4]) + 0.016, 0.135)
	var f: float = 1.0 if float(q[2]) > 0.0 else -1.0
	var n := Node3D.new()
	n.position = Vector3(q[0], q[1], float(q[2]) + 0.014 * f)
	n.rotation.y = 0.0 if f > 0.0 else PI
	hull.add_child(n)
	var m := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.material = pl_mat
	m.mesh = qm
	m.scale = Vector3(w, h, 1.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 45.0
	n.add_child(m)
	var l := Label3D.new()
	l.text = "AKKR STARS"
	l.font = load("res://font.ttf")
	l.font_size = 72
	l.outline_size = 0
	l.modulate = Color("ffc414")
	# يملي عرض اللوحة وما يطلع عن الإطار
	var tw: float = l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x
	l.pixel_size = minf((w - 0.055) / tw, h * 0.52 / 54.0)
	l.position = Vector3(0, 0, 0.004)
	l.double_sided = false
	l.visibility_range_end = 26.0
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(l)



# البايسكل والسايق فوگه
func _bicycle(c: Dictionary, look: Dictionary) -> Node3D:
	var kind: String = c["k"]
	var hex: String = tone(c)
	var bike: bool = kind == "bike"
	var race: bool = kind == "race"
	var r: float = 0.34 if bike else 0.33
	var b: float = 0.55 if bike else 0.72
	var g := Node3D.new()
	var hull := Node3D.new()
	g.add_child(hull)
	g.set_meta("hull", hull)
	var o := Buf.new()
	var dk: String = "20292e"
	var st: String = "b9c6ca"
	var seat: float = 0.88 if bike else (0.84 if race else 0.78)
	# الشوكة والمقود
	for e in [-0.09, 0.09]:
		o.bar(Vector3(e, r, b), Vector3(e, 0.98, b - 0.24), 0.045, st)
	var hy: float = 0.93 if race else 1.06
	o.bar(Vector3(-0.32, hy, b - 0.32), Vector3(0.32, hy, b - 0.32), 0.04, dk)
	for e in [-0.3, 0.3]:
		o.box(e, hy - 0.03, b - 0.34, 0.12, 0.06, 0.07, dk)
	if bike:
		o.bar(Vector3(0, 0.95, b - 0.24), Vector3(0, 0.36, 0.02), 0.05, hex)
		o.bar(Vector3(0, 0.88, b - 0.22), Vector3(0, 0.78, -0.24), 0.05, hex)
		o.bar(Vector3(0, 0.36, 0.02), Vector3(0, 0.86, -0.28), 0.05, hex)
		o.bar(Vector3(0, 0.36, 0.02), Vector3(0, r, -b), 0.04, hex)
		o.bar(Vector3(0, 0.8, -0.26), Vector3(0, r, -b), 0.04, hex)
		o.box(0, 0.84, -0.3, 0.17, 0.06, 0.28, dk)
		o.box(0, 0.3, 0.02, 0.3, 0.05, 0.12, st)
	if str(c.get("job", "")) == "box":
		o.box(0, seat + 0.02, -0.68, 0.5, 0.46, 0.44, "e8432e")
		o.box(0, seat + 0.48, -0.68, 0.53, 0.04, 0.47, "ffffff")
	var bm := MeshInstance3D.new()
	bm.mesh = o.mesh(mat)
	hull.add_child(bm)
	var wo := Buf.new()
	if bike:
		for q in 18:
			var a0: float = TAU * q / 18.0
			var a1: float = TAU * (q + 1) / 18.0
			wo.bar(Vector3(0, cos(a0) * (r - 0.02), sin(a0) * (r - 0.02)), Vector3(0, cos(a1) * (r - 0.02), sin(a1) * (r - 0.02)), 0.045, "1b2529")
			if q % 3 == 0:
				wo.bar(Vector3.ZERO, Vector3(0, cos(a0) * r, sin(a0) * r), 0.012, "dfe9ea")
	else:
		wo.rim_wheel(r, 0.15, 1 if not race else 3, false)
	var wm: ArrayMesh = wo.mesh(mat)
	var wheels: Array = []
	for z in [b, -b]:
		var piv := Node3D.new()
		piv.position = Vector3(0, r, z)
		var mi := MeshInstance3D.new()
		mi.mesh = wm
		piv.add_child(mi)
		hull.add_child(piv)
		wheels.append([piv, mi])
	var man: Node3D = _rider(look, Vector3(0, seat + 0.09, -0.30), [Vector3(0.30, hy + 0.03, b - 0.36), Vector3(-0.30, hy + 0.03, b - 0.36)], [Vector3(0.12, 0.30, 0.0), Vector3(-0.12, 0.30, 0.0)], 0.22)
	hull.add_child(man)
	_sit_at(man, Vector3(0, seat + 0.09, -0.30))
	var sh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.7, 2.1)
	pm.material = shadow_mat
	sh.mesh = pm
	sh.position.y = 0.07
	g.add_child(sh)
	g.set_meta("sh", sh)
	g.set_meta("wheels", wheels)
	g.set_meta("r", r)
	g.set_meta("driver", man)
	g.set_meta("two", true)
	g.set_meta("pedal", bike)
	_mount(man, "bike" if bike else "scooter", Vector3(0, seat + 0.09, -0.30))
	g.set_meta("seats", [])
	return g


# حركة العجلات والميلان والستيرن. كل القيم من السياقة نفسها
static func roll(n: Node3D, spin: float, steer: float, v: float, on: bool) -> float:
	var wheels: Array = n.get_meta("wheels")
	var two: bool = n.has_meta("two")
	var pedal: bool = two and n.get_meta("pedal")
	for i in wheels.size():
		wheels[i][1].rotation.x = spin
		if two:
			if pedal and i == 0:
				wheels[i][0].rotation.y = -steer * 0.45
		elif wheels[i][2].contains("_F") or wheels[i][2].begins_with("Wheel_1"):
			wheels[i][0].rotation.y = -steer * 0.5
	if n.has_meta("fork"):
		var fk: Array = n.get_meta("fork")
		fk[0].quaternion = Quaternion(Vector3.UP, -steer * 0.28) * fk[1]
		bars(n)
	if n.has_meta("sw"):
		var sw: Array = n.get_meta("sw")
		sw[0].quaternion = sw[1] * Quaternion(Vector3.BACK, steer * 1.7)
	var man: Node3D = n.get_meta("driver")
	man.turn = steer
	if not two and man.has_meta("h"):
		# اليدين تلف ويه الستيرن
		var c: Vector3 = ((man.get_meta("h")[0] + man.get_meta("h")[1]) * 0.5 - man.position) / man.scale.x
		var a: float = clampf(steer * 0.9, -0.62, 0.62)
		for i in 2:
			var s: float = float(man.get_meta("rim", 0.16)) / man.scale.x * (1.0 if i == 0 else -1.0)
			man.grips[i] = c + Vector3(cos(a) * s, -sin(a) * s, 0)
		if n.has_meta("sw"):
			# الستيرن نفسه: مركزه وميلانه، والإيد على حافته عند العشرة والثنتين
			var hub: Transform3D = _in_hull(n.get_meta("sw")[0], man.get_parent())
			var rs: Array = SW_RIM.get(str(n.get_meta("kind", "")), [0.1995, Vector3(0, -0.45, 0.89)])
			var zz: Vector3 = (rs[1] as Vector3).normalized()
			var wb := Basis(Vector3.RIGHT, zz.cross(Vector3.RIGHT), zz)
			var rm: float = float(rs[0]) - 0.1995
			var sc: float = man.scale.x
			man.hold2 = ["rim"]
			for i in 2:
				var ph: float = 0.20 * (1.0 if i == 0 else -1.0) - a
				var rb: Basis = wb * Basis(Vector3.BACK, ph)
				man.hold2.append(Transform3D(rb, (hub.origin - man.position + rb * Vector3(rm * (1.0 if i == 0 else -1.0), 0, 0)) / sc))
	if not two:
		return steer * minf(1.0, absf(v) / 20.0) * 0.012 if on else 0.0
	if pedal:
		for i in 2:
			var a2: float = spin * 0.42 + (0.0 if i == 0 else PI)
			man.pegs[i] = Vector3(0.10 if i == 0 else -0.10, 0.36 + cos(a2) * 0.15, 0.02 + sin(a2) * 0.15) - man.position
	var a3: float = steer * minf(1.0, absf(v) / 9.0) * 0.42 if on else 0.10
	# الظل يبقى على الگاع
	if n.has_meta("sh"):
		n.get_meta("sh").rotation.z = -n.rotation.z
	return a3


# رفع التاير الأمامي: الدراجة كلها تدور حول التاير الي ورا
static func stunt(n: Node3D, k: float, up: float) -> void:
	if not n.has_meta("two"):
		return
	n.get_meta("driver").rise = up
	var hull: Node3D = n.get_meta("hull")
	var back: float = -0.6
	for w in n.get_meta("wheels"):
		back = minf(back, w[0].position.z)
	var a: float = smoothstep(0.0, 1.0, k) * 0.72
	hull.transform = Transform3D(Basis(Vector3.RIGHT, -a), Vector3(0, 0, back)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -back))
	# التاير الي ورا يبقى لازگ بالگاع
	var r: float = n.get_meta("r")
	hull.transform.origin += Vector3(0, r - (hull.transform * Vector3(0, r, back)).y, 0)


# نوابض: البدي ينزل كدامه بالبريك ويميل بالاستدارة
static func sway(n: Node3D, ax: float, ay: float, dt: float) -> void:
	if n.has_meta("two") or not n.has_meta("hull"):
		return
	var hull: Node3D = n.get_meta("hull")
	var st: Array = n.get_meta("sway", [0.0, 0.0, 0.0, 0.0])
	var tx: float = clampf(-ax * 0.0042, -0.038, 0.045)
	var tz: float = clampf(ay * 0.0030, -0.05, 0.05)
	st[1] += ((tx - st[0]) * 95.0 - st[1] * 11.0) * dt
	st[0] += st[1] * dt
	st[3] += ((tz - st[2]) * 95.0 - st[3] * 11.0) * dt
	st[2] += st[3] * dt
	n.set_meta("sway", st)
	hull.rotation.x = clampf(st[0], -0.07, 0.07)
	hull.rotation.z = clampf(st[2], -0.08, 0.08)


# لايتات: lamp ليل، stop بريك
static func lights(n: Node3D, lamp: float, stop: float) -> void:
	if n.has_meta("mat"):
		var m: ShaderMaterial = n.get_meta("mat")
		m.set_shader_parameter("lamp", lamp)
		m.set_shader_parameter("stop", stop)


# إشارات: يسار ويمين، صفر أو واحد
static func turns(n: Node3D, l: float, r: float) -> void:
	if n.has_meta("mat") and n.get_meta("turn", Vector2.ZERO) != Vector2(l, r):
		n.set_meta("turn", Vector2(l, r))
		(n.get_meta("mat") as ShaderMaterial).set_shader_parameter("turn", Vector2(l, r))


# السايق يبدل مقعده: i رقم مقعد الراكب، وناقص واحد يرجع لمكان السايق
static func sit_driver(n: Node3D, i: int) -> void:
	var man: Node3D = n.get_meta("driver")
	var l: Array = n.get_meta("seats", [])
	if not man.has_meta("home"):
		man.set_meta("home", [man.position, man.scale, man.lean, man.grips.duplicate(), man.pegs.duplicate()])
	var h: Array = man.get_meta("home")
	if i < 0 or i >= l.size():
		man.position = h[0]
		man.scale = h[1]
		man.lean = h[2]
		man.grips = h[3].duplicate()
		man.pegs = h[4].duplicate()
		man.state("ride" if n.has_meta("two") else "drive")
		return
	var q: Node3D = l[i]
	man.position = q.position
	man.scale = q.scale
	man.lean = q.lean
	man.grips = q.grips.duplicate()
	man.pegs = q.pegs.duplicate()
	man.turn = 0.0
	man.state("ride" if n.has_meta("two") else "sit")


# الإيدين لازمة المقود: تتحرك وياه بالضبط من يلف
static func bars(n: Node3D) -> void:
	var man: Node3D = n.get_meta("driver")
	if not man.has_meta("h") or not n.has_meta("fork") or man.grips.size() < 2:
		return
	var fk: Array = n.get_meta("fork")
	var hull: Node3D = man.get_parent()
	var up_t := Transform3D()
	var p: Node3D = (fk[0] as Node3D).get_parent()
	while p != null and p != hull:
		up_t = p.transform * up_t
		p = p.get_parent()
	if p == null:
		return
	var o: Vector3 = up_t * (fk[0] as Node3D).position
	var bq: Basis = up_t.basis.orthonormalized()
	var r: Basis = bq * Basis((fk[0] as Node3D).quaternion * (fk[1] as Quaternion).inverse()) * bq.inverse()
	for i in 2:
		man.grips[i] = (o + r * (Vector3(man.get_meta("h")[i]) - o) - man.position) / man.scale.x
	var kd: String = n.get_meta("kind", "")
	if BAR.has(kd):
		man.hold2 = ["bar"]
		for i in 2:
			var s: float = 1.0 if i == 0 else -1.0
			var bc: Vector3 = BAR[kd][0] * Vector3(s, 1, 1)
			var bx: Vector3 = (BAR[kd][1] as Vector3).normalized() * Vector3(1, s, s)
			var bz: Vector3 = bx.cross(Vector3.UP).normalized()
			man.hold2.append(Transform3D(r * Basis(bx, bz.cross(bx), bz), (o + r * (bc - o) - man.position) / man.scale.x))


# مكان قطعة بمحاور الهيكل
static func _in_hull(p: Node3D, hull: Node3D) -> Transform3D:
	var t: Transform3D = p.transform
	var q: Node3D = p.get_parent()
	while q != null and q != hull:
		t = q.transform * t
		q = q.get_parent()
	return t


static func door(n: Node3D, nm: String, k: float) -> void:
	if n.has_meta("doors") and n.get_meta("doors").has(nm):
		n.get_meta("doors")[nm][3] = k


static func door_step(n: Node3D, dt: float) -> void:
	if not n.has_meta("doors"):
		return
	var ds: Dictionary = n.get_meta("doors")
	for k in ds:
		var d: Array = ds[k]
		if d[2] != d[3]:
			d[2] = move_toward(d[2], d[3], dt * 2.6)
			d[0].quaternion = Quaternion(d[4], d[1] * smoothstep(0.0, 1.0, d[2])) * d[5]


# اسم باب السايق وباب الراكب حسب السيارة
static func door_name(n: Node3D, driver: bool) -> String:
	var ds: Dictionary = n.get_meta("doors", {})
	# شغل التوصيل: «الباب الثاني» هو غطا الصندوق
	if not driver and n.has_meta("cargo"):
		return "Trunk" if ds.has("Trunk") else ""
	for k in (["Door_FL", "Door_L"] if driver else ["Door_RR", "Door_R"]):
		if ds.has(k):
			return k
	return ""


func person(look: Dictionary) -> Node3D:
	var h: Node3D = Human.new()
	# غير اللاعب نفسه ينبني بالخلف، حتى ما توگف اللعبة من تقرب سيارة لاعب ثاني
	h.sync = not (look.get("mh") is Dictionary) or look["mh"].has("me")
	h.setup(look)
	return h


static func walk(g: Node3D, _t: float, _a: float, hold: bool = false) -> void:
	g.state("walk" if not hold else "holdwalk")


static func pose(g: Node3D, kind: String, _t: float) -> void:
	g.state(kind)
