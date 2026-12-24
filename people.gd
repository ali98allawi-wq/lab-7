extends RefCounted
# كتالوج المظهر: شعر، لحية، شوارب، نظارات، أغطية، ملابس. والناس العشوائيين

const HAIR_M := [["short", "قصير كلاسيك", 0], ["fade", "فيد", 10], ["quiff", "مرفوع", 15], ["curly", "كيرلي", 20], ["long", "طويل", 15], ["side", "فرق جانبي", 12], ["bald", "أصلع", 5]]
const HAIR_F := [["long", "طويل", 0], ["bob", "كاريه", 25], ["pony", "ذيل حصان", 20], ["bun", "كعكة", 25], ["curly", "كيرلي", 30], ["braid", "ظفيرة", 30]]
const BEARD := [["none", "بدون", 0], ["stubble", "خفيفة", 5], ["short", "مرتبة", 10], ["full", "كثيفة", 15], ["goatee", "سكسوكة", 10]]
const MUS := [["none", "بدون", 0], ["thin", "خفيف", 4], ["thick", "كثيف", 6], ["handle", "مبروم", 10]]
const HAIRC := [["231815", "أسود", 0], ["4a2c1a", "بني", 20], ["7a4a26", "كستنائي", 25], ["c99a4b", "أشقر", 35], ["9a9a9a", "رمادي", 25], ["8f2a1c", "أحمر", 35], ["f0ece2", "أبيض", 30], ["2a5fa8", "أزرق", 45]]
const GLASS := [["none", "بدون", 0], ["clear", "طبية", 20], ["sun", "شمسية سودة", 30], ["round", "دائرية", 28], ["gold", "طيار ذهبية", 60], ["sport", "رياضية", 45]]
const COVER_M := [["none", "بدون", "", 0], ["cap", "قبعة صفرة", "ffb11f", 25], ["cap2", "قبعة سودة", "20292e", 25], ["shemagh", "شماغ أبيض وعقال", "f4f1e8", 35], ["shemagh2", "شماغ أحمر وعقال", "c2453a", 35]]
const COVER_F := [["none", "بدون", "", 0], ["hijab", "حجاب كحلي", "1d2f5c", 0], ["hijab2", "حجاب وردي", "c76b8f", 15], ["hijab3", "حجاب بيج", "d8c3a0", 15], ["hijab4", "حجاب أسود", "20292e", 15]]
const SHIRT := [["red", "أحمر", "e8432e", 0], ["blue", "أزرق", "1f7fd1", 15], ["green", "أخضر", "1fa56b", 15], ["white", "أبيض", "f4f1e8", 20], ["black", "أسود", "20292e", 20], ["yellow", "أصفر", "ffb11f", 25], ["purple", "بنفسجي", "8a4fd0", 25], ["navy", "كحلي رسمي", "1d2f5c", 60], ["pink", "وردي", "e08aa8", 25], ["olive", "زيتوني", "6a7a42", 25]]
# ثوب كامل: دشداشة للرجال وعباية للنساء
const ROBE_M := [["dish", "دشداشة بيضاء", "ece8de", 60], ["dish2", "دشداشة رصاصية", "7d858c", 60], ["dish3", "دشداشة كحلية", "22304a", 65]]
const ROBE_F := [["abaya", "عباية سودة", "17181c", 60], ["abaya2", "عباية كحلية", "1c2745", 65], ["abaya3", "عباية بيج", "a89478", 65]]
const PANTS := [["dark", "رصاصي", "2c3a42", 0], ["jeans", "جينز", "2f5d8a", 20], ["beige", "بيج", "c9b48a", 20], ["black", "أسود", "15191c", 25], ["olive", "زيتوني", "5b6b3a", 25], ["white", "أبيض", "e8e6df", 30]]
# أشكال جاهزة لصنع الشخصية: كل واحد بشرته وشعره ولحيته وجسمه
const PRE_M := [
	{"skin": "cf9a72", "hair": "short", "hairc": "231815", "beard": "stubble", "mus": "none", "body": "fit"},
	{"skin": "e9bd98", "hair": "quiff", "hairc": "4a2c1a", "beard": "none", "mus": "none", "body": "slim"},
	{"skin": "a9744c", "hair": "curly", "hairc": "231815", "beard": "full", "mus": "thick", "body": "big"},
	{"skin": "bb8660", "hair": "fade", "hairc": "231815", "beard": "goatee", "mus": "thin", "body": "fit"},
	{"skin": "cf9a72", "hair": "side", "hairc": "9a9a9a", "beard": "none", "mus": "thick", "body": "big"},
	{"skin": "7a4e30", "hair": "bald", "hairc": "231815", "beard": "short", "mus": "thin", "body": "fit"},
]
const PRE_F := [
	{"skin": "e9bd98", "hair": "long", "hairc": "4a2c1a", "body": "slim"},
	{"skin": "cf9a72", "hair": "bun", "hairc": "231815", "body": "fit"},
	{"skin": "a9744c", "hair": "curly", "hairc": "231815", "body": "big"},
	{"skin": "cf9a72", "hair": "bob", "hairc": "7a4a26", "body": "fit"},
	{"skin": "bb8660", "hair": "braid", "hairc": "231815", "body": "slim"},
	{"skin": "7a4e30", "hair": "pony", "hairc": "231815", "body": "fit"},
]
# ملابس البداية المجانية: القميص والبنطلون سوا
const START_M := [["red", "jeans"], ["white", "dark"], ["yellow", "black"], ["blue", "beige"], ["navy", "black"], ["dish", "dark"]]
const START_F := [["red", "jeans"], ["white", "black"], ["pink", "white"], ["blue", "dark"], ["purple", "black"], ["abaya", "dark"]]
# حركات الوگوف بترتيب الأرقام بالهيكل (تبدي من 6)
const MOVES := [["يتصفح الموبايل", "mv_phone"], ["يباوع الساعة", "mv_watch"], ["إيد بالخصر", "mv_hip"], ["يكتّف إيديه", "mv_arms"], ["يتمطّى", "mv_stretch"], ["يرتّب نفسه", "mv_fix"], ["مكالمة", "mv_call"], ["يباوع حواليه", "mv_look"]]


static func presets(g: String) -> Array:
	return PRE_F if g == "f" else PRE_M


static func preset_face(p: Dictionary) -> Dictionary:
	var f: Dictionary = {"hair": p["hair"], "hairc": p["hairc"], "beard": p.get("beard", "none"), "beardc": p["hairc"], "mus": p.get("mus", "none"), "musc": p["hairc"], "body": p["body"]}
	return f


const SKINS := ["e9bd98", "cf9a72", "a9744c", "7a4e30"]


static func default_face(g: String) -> Dictionary:
	return {"hair": "short" if g == "m" else "long", "hairc": "231815", "beard": "none", "beardc": "231815", "mus": "none", "musc": "231815", "body": "fit"}


# كل القمصان المتوفرة لهذا الجنس. ماكو خيار بدون ملابس
static func shirts(g: String) -> Array:
	return SHIRT + (ROBE_M if g == "m" else ROBE_F)


static func top_of(g: String, id: String) -> String:
	if id.begins_with("dish") or id.begins_with("abaya"):
		return "robe"
	return "shirt" if g == "f" or id == "navy" or id == "white" else "tee"


static func default_wear(g: String) -> Dictionary:
	return {"shirt": "red", "pants": "dark", "cover": "none" if g == "m" else "hijab", "glass": "none"}


static func find(list: Array, id: String) -> Array:
	for q in list:
		if q[0] == id:
			return q
	return list[0]


static func covers(g: String) -> Array:
	return COVER_M if g == "m" else COVER_F


static func hairs(g: String) -> Array:
	return HAIR_M if g == "m" else HAIR_F


# اختيارات اللاعب ← شكل للمجسم
static func look(g: String, skin: String, wear: Dictionary, face: Dictionary) -> Dictionary:
	var c: Array = find(covers(g), str(wear.get("cover", "none")))
	var st: Array = find(shirts(g), str(wear.get("shirt", "red")))
	return {
		"g": g, "skin": skin, "top": top_of(g, st[0]),
		"shirt": st[2], "pants": find(PANTS, str(wear.get("pants", "dark")))[2],
		"cover": str(c[0]).rstrip("234"), "coverc": c[2], "glass": find(GLASS, str(wear.get("glass", "none")))[0],
		"hair": find(hairs(g), str(face.get("hair", "short")))[0], "hairc": face.get("hairc", "231815"),
		"beard": face.get("beard", "none") if g == "m" else "none", "beardc": face.get("beardc", "231815"),
		"mus": face.get("mus", "none") if g == "m" else "none", "musc": face.get("musc", "231815"),
		"body": face.get("body", "fit"), "watch": true,
	}


# الشخصيات الجاهزة للناس والبايعين. الي يتكرر أكثر يطلع أكثر
const AV_M := ["m1", "m2", "m3", "m4", "m4", "m5", "m6", "m6", "m7", "m8", "m8", "m9", "m10", "m10", "m11", "m12", "m13", "m13", "m14"]
const AV_F := ["f1", "f1", "f1", "f2", "f2", "f2", "f3", "f4", "f5", "f6", "f7"]
const AV_ALL := ["m1", "m2", "m3", "m4", "m5", "m6", "m7", "m8", "m9", "m10", "m11", "m12", "m13", "m14", "m15", "m16", "f1", "f2", "f3", "f4", "f5", "f6", "f7"]
# شخصية كل بايع حسب محله
const JOB := {"fix": "m15", "tune": "m9", "paint": "m15", "food": "m13", "clinic": "m13", "hotel": "m14", "auction": "m2", "show": "m10", "market": "m11", "wash": "m7", "fuel": "m5", "clothes": "f7", "home": "m4"}


# شخص عشوائي للشارع والمحلات
static func random_look(g: String) -> Dictionary:
	var hc: String = ["231815", "231815", "3a2218", "4a2c1a", "9a9a9a"].pick_random()
	var face: Dictionary = {"hair": hairs(g).pick_random()[0], "hairc": hc, "beard": ["none", "none", "stubble", "short", "full", "goatee"].pick_random(), "beardc": hc, "mus": ["none", "none", "thin", "thick", "handle"].pick_random(), "musc": hc}
	var cover: String = "none"
	if g == "f":
		cover = ["hijab", "hijab2", "hijab3", "hijab4", "none", "none"].pick_random()
	else:
		cover = ["none", "none", "none", "none", "cap", "cap2", "shemagh", "shemagh2"].pick_random()
	var wear: Dictionary = {"shirt": (SHIRT + shirts(g)).pick_random()[0], "pants": PANTS.pick_random()[0], "cover": cover, "glass": ["none", "none", "none", "clear", "sun"].pick_random()}
	var l: Dictionary = look(g, ["e9bd98", "cf9a72", "cf9a72", "a9744c", "bb8660"].pick_random(), wear, face)
	l["av"] = (AV_F if g == "f" else AV_M).pick_random()
	l["watch"] = false
	return l


# نفس الرقم يعطي نفس الشخص على كل الأجهزة
static func seeded(id: int, g: String) -> Dictionary:
	seed(id * 7919 + 13)
	var l: Dictionary = random_look(g)
	randomize()
	return l


# ينظف شكل وصل من الشبكة أو من حفظ قديم
static func clean(l: Dictionary) -> Dictionary:
	var d: Dictionary = look("f" if str(l.get("g", "m")) == "f" else "m", "cf9a72", {}, {})
	for k in ["skin", "shirt", "pants", "coverc", "hairc", "beardc", "musc"]:
		var s: String = str(l.get(k, ""))
		if s != "" and Color.html_is_valid(s):
			d[k] = s
	if ["tee", "shirt", "robe"].has(str(l.get("top", ""))):
		d["top"] = str(l["top"])
	if AV_ALL.has(str(l.get("av", ""))):
		d["av"] = str(l["av"])
	d["pack"] = bool(l.get("pack", false))
	for k in ["cover", "glass", "hair", "beard", "mus", "body"]:
		d[k] = str(l.get(k, d[k])).substr(0, 10)
	return d
