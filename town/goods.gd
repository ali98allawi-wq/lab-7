extends RefCounted
# كل البضاعة والأسعار. السعر بالألف دينار

# الندرة: الاسم واللون
# البانزين: مدى التانكي بعداد اللعبة، وسعر الفل بالألف
const TANK_KM := 300.0
const TANK_COST := 20.0
const RARE := [["شائع", "9aa7b4"], ["غير شائع", "5fd08a"], ["نادر", "4a7dff"], ["ملحمي", "a855f7"], ["أسطوري", "ffb020"], ["سري", "ff4d4d"]]
# كل القطع: القسم، المفتاح، الاسم، السعر بالألف، الندرة، السعر النادر، القطعة بالملف، اللون، لمنو
const WEAR := [
	["top", "t1", "تيشيرت أزرق", 0, 0, 0, "male_casualsuit04_top", "", "m"],
	["top", "t2", "تيشيرت أسود", 40, 0, 0, "male_casualsuit04_top", "1d1f23", "m"],
	["top", "t3", "تيشيرت أبيض", 60, 0, 0, "male_casualsuit06_top", "", "m"],
	["top", "t4", "تيشيرت أحمر", 50, 0, 0, "male_casualsuit04_top", "a5202c", "m"],
	["top", "t5", "تيشيرت زيتوني", 70, 1, 0, "male_casualsuit04_top", "5b6340", "m"],
	["top", "p1", "بولو رمادي", 80, 0, 0, "namuhekam_male_polo_shirt", "", "m"],
	["top", "p2", "بولو خمري", 95, 1, 0, "namuhekam_male_polo_shirt", "6b1a28", "m"],
	["top", "p3", "بولو كحلي", 95, 1, 0, "namuhekam_male_polo_shirt", "1f3357", "m"],
	["top", "p4", "بولو أبيض", 110, 1, 0, "namuhekam_male_polo_shirt", "e8e8e6", "m"],
	["top", "p5", "بولو أسود", 110, 1, 0, "namuhekam_male_polo_shirt", "1b1d21", "m"],
	["top", "l1", "بلوز أزرق", 90, 0, 0, "male_casualsuit02_top", "", "m"],
	["top", "l2", "بلوز أسود", 110, 1, 0, "male_casualsuit02_top", "1d1f23", "m"],
	["top", "l3", "بلوز رمادي", 110, 1, 0, "male_casualsuit02_top", "8b9096", "m"],
	["top", "l4", "بلوز بيج", 130, 1, 0, "male_casualsuit02_top", "c3ad8a", "m"],
	["top", "s1", "قميص مقلم", 140, 1, 0, "male_casualsuit03_top", "", "m"],
	["top", "s2", "قميص مقلم أزرق", 160, 2, 0, "male_casualsuit03_top", "3d63a0", "m"],
	["top", "s3", "قميص مقلم رمادي", 160, 2, 0, "male_casualsuit03_top", "9aa1a8", "m"],
	["top", "j1", "جاكيت زيتوني", 260, 2, 0, "male_casualsuit05_top", "", "m"],
	["top", "j2", "جاكيت أسود", 380, 3, 0, "male_casualsuit05_top", "23252a", "m"],
	["top", "j3", "جاكيت جلد بني", 460, 3, 0, "male_casualsuit05_top", "5a3a22", "m"],
	["top", "u1", "سترة رسمية وربطة", 520, 3, 0, "male_elegantsuit01_top", "", "m"],
	["top", "u2", "سترة ذهبية", 0, 4, 40, "male_elegantsuit01_top", "c9982f", "m"],
	["top", "u3", "سترة بنفسجية", 0, 5, 65, "male_elegantsuit01_top", "7a2fc4", "m"],
	["top", "w1", "بدلة عمل", 120, 0, 0, "male_worksuit01", "", "m"],
	["top", "ft1", "تيشيرت أزرق", 0, 0, 0, "female_casualsuit01_top", "", "f"],
	["top", "ft2", "تيشيرت أسود", 40, 0, 0, "female_casualsuit01_top", "1d1f23", "f"],
	["top", "ft3", "تيشيرت وردي", 60, 1, 0, "female_casualsuit01_top", "c9607f", "f"],
	["top", "ft4", "تيشيرت أبيض", 60, 0, 0, "female_casualsuit01_top", "e8e8e6", "f"],
	["top", "fk1", "تيشيرت بسيط", 50, 0, 0, "toigo_basic_tucked_t-shirt", "", "f"],
	["top", "fk2", "تيشيرت خمري", 0, 0, 0, "toigo_basic_tucked_t-shirt", "6b1a28", "f"],
	["top", "fw1", "بلوز صوف أحمر", 160, 1, 0, "toigo_fisherman_sweater", "", "f"],
	["top", "fw2", "بلوز صوف بيج", 180, 2, 0, "toigo_fisherman_sweater", "cdb998", "f"],
	["top", "fw3", "بلوز صوف كحلي", 180, 2, 0, "toigo_fisherman_sweater", "24436a", "f"],
	["top", "fb1", "قميص مقلم", 140, 1, 0, "female_elegantsuit01_top", "", "f"],
	["top", "fb2", "قميص أزرق", 160, 2, 0, "female_elegantsuit01_top", "6f8fb8", "f"],
	["top", "fd1", "فستان كاجوال", 240, 2, 0, "toigo_shift_dress", "", "f"],
	["top", "fd2", "فستان طويل", 420, 3, 0, "toigo_halter_dress_midi", "", "f"],
	["top", "fd3", "فستان ذهبي", 0, 4, 40, "toigo_halter_dress_midi", "c9982f", "f"],
	["top", "iq1", "دشداشة بيضة", 220, 2, 0, "dish", "f2f2ee", "m"],
	["top", "iq2", "دشداشة بيج", 220, 2, 0, "dish", "c9b48c", "m"],
	["top", "iq3", "دشداشة رصاصية", 240, 2, 0, "dish", "8d8f92", "m"],
	["top", "iq4", "دشداشة كحلية", 240, 2, 0, "dish", "24334d", "m"],
	["top", "iq5", "دشداشة سودة", 260, 2, 0, "dish", "1b1c20", "m"],
	["top", "ia1", "عباية بتطريز ذهبي", 380, 3, 0, "abaya", "", "f"],
	["top", "ia2", "عباية خمرية", 260, 2, 0, "abaya", "3a1420", "f"],
	["top", "ia3", "عباية كحلية", 260, 2, 0, "abaya", "141f38", "f"],
	["bot", "b1", "جينز أزرق", 0, 0, 0, "male_casualsuit04_bot", "", "m"],
	["bot", "b2", "جينز كحلي", 70, 0, 0, "male_casualsuit04_bot", "22304a", "m"],
	["bot", "b3", "جينز أسود", 90, 1, 0, "male_casualsuit04_bot", "1d1f23", "m"],
	["bot", "b4", "جينز رمادي", 80, 0, 0, "male_casualsuit06_bot", "7d838b", "m"],
	["bot", "b5", "بنطرون بيج", 100, 1, 0, "male_casualsuit04_bot", "b9a67c", "m"],
	["bot", "b6", "بنطرون صوف", 110, 1, 0, "toigo_wool_pants", "", "m"],
	["bot", "b7", "بنطرون صوف بني", 140, 2, 0, "toigo_wool_pants", "5b4632", "m"],
	["bot", "b8", "بنطرون رسمي", 200, 2, 0, "male_elegantsuit01_bot", "", "m"],
	["bot", "b9", "بنطرون رسمي كحلي", 240, 3, 0, "male_elegantsuit01_bot", "1f3357", "m"],
	["bot", "b0", "بنطرون ذهبي", 0, 4, 25, "male_elegantsuit01_bot", "a87d22", "m"],
	["bot", "fj1", "جينز أزرق", 0, 0, 0, "female_casualsuit01_bot", "", "f"],
	["bot", "fj2", "جينز أسود", 80, 1, 0, "female_casualsuit01_bot", "1d1f23", "f"],
	["bot", "fj3", "جينز أبيض", 0, 0, 0, "female_casualsuit01_bot", "dfe1e2", "f"],
	["bot", "fp1", "بنطرون صوف", 110, 1, 0, "toigo_wool_pants", "", "f"],
	["bot", "fp2", "بنطرون رياضي", 90, 0, 0, "female_sportsuit01_bot", "", "f"],
	["bot", "fr1", "تنورة رسمية", 130, 1, 0, "female_elegantsuit01_bot", "", "f"],
	["bot", "fr2", "تنورة طويلة", 180, 2, 0, "toigo_long_full_skirt", "", "f"],
	["bot", "fr3", "تنورة طويلة سودة", 200, 2, 0, "toigo_long_full_skirt", "23252a", "f"],
	["shoes", "h1", "حذاء رياضي", 0, 0, 0, "shoes02", "", "mf"],
	["shoes", "h2", "حذاء رياضي أبيض", 90, 1, 0, "shoes02", "e2e4e6", "mf"],
	["shoes", "h3", "حذاء رياضي أسود", 70, 0, 0, "shoes02", "23252a", "mf"],
	["shoes", "h4", "حذاء رياضي ملون", 110, 1, 0, "shoes05", "", "mf"],
	["shoes", "h5", "حذاء رياضي فاتح", 110, 1, 0, "shoes06", "", "mf"],
	["shoes", "h6", "قندرة بنية", 140, 2, 0, "shoes01", "", "mf"],
	["shoes", "h7", "قندرة سودة", 140, 2, 0, "shoes04", "", "mf"],
	["shoes", "h9", "قندرة ذهبية", 0, 4, 25, "shoes04", "c9982f", "mf"],
	["shoes", "h8", "بوت جلد", 180, 2, 0, "toigo_ankle_boots_male", "", "m"],
	["shoes", "fh1", "بوت أبيض", 0, 0, 0, "toigo_ankle_boots_female", "", "f"],
	["shoes", "fh2", "بوت أسود", 190, 2, 0, "toigo_ankle_boots_female", "23252a", "f"],
	["hat", "fedora", "قبعة كلاسيك", 220, 2, 0, "fedora01", "", "mf"],
	["hat", "ish1", "شماغ أحمر وعگال", 120, 2, 0, "shem_r", "", "m"],
	["hat", "ish2", "شماغ أسود وعگال", 120, 2, 0, "shem_b", "", "m"],
	["hat", "ish3", "غترة بيضة وعگال", 110, 2, 0, "ghutra", "f4f4f2", "m"],
	["hat", "ihj1", "حجاب أسود", 40, 0, 0, "hijab", "17181b", "f"],
	["hat", "ihj2", "حجاب بيج", 45, 0, 0, "hijab", "c9b79a", "f"],
	["hat", "ihj3", "حجاب وردي", 55, 1, 0, "hijab", "c98f98", "f"],
	["hat", "ihj4", "حجاب أزرق", 55, 1, 0, "hijab", "3d5878", "f"],
	["helm", "helm_moto", "خوذة ماطور كاملة", 260, 2, 0, "culturalibre_motorcycle_helmet", "", "mf"],
	["glass", "gm1", "نظارة طبية سودة", 45, 0, 0, "spamrakuen_tbm_glasses_frames_01", "", "mf"],
	["glass", "gm2", "نظارة طبية حمرة", 60, 1, 0, "spamrakuen_sagerfrogs_glasses_02", "", "mf"],
	["hat", "cap_black", "شفقة سودة", 40, 0, 0, "cap_black", "", "mf"],
	["hat", "cap_red", "شفقة حمرة", 45, 0, 0, "cap_red", "", "mf"],
	["hat", "cap_white", "شفقة بيضة", 60, 1, 0, "cap_white", "", "mf"],
	["hat", "cap_blue", "شفقة زرگة", 45, 0, 0, "cap_blue", "", "mf"],
	["hat", "cap_green", "شفقة زيتونية", 70, 1, 0, "cap_green", "", "mf"],
	["hat", "bean_gray", "لفّة رمادية", 55, 1, 0, "bean_gray", "", "mf"],
	["hat", "bean_wine", "لفّة خمرية", 90, 2, 0, "bean_wine", "", "mf"],
	["glass", "gl_black", "نظارة سودة", 35, 0, 0, "gl_black", "", "mf"],
	["glass", "gl_round", "نظارة مدورة", 60, 1, 0, "gl_round", "", "mf"],
	["glass", "gl_blue", "نظارة رياضية", 120, 2, 0, "gl_blue", "", "mf"],
	["glass", "gl_gold", "نظارة طيار ذهبية", 260, 3, 0, "gl_gold", "", "mf"],
	["mask", "mask_blue", "ماسك أزرق", 5, 0, 0, "7fa9c8", "", "mf"],
	["mask", "mask_white", "ماسك أبيض", 8, 0, 0, "eceef0", "", "mf"],
	["mask", "mask_black", "ماسك أسود", 25, 1, 0, "17191d", "", "mf"],
	["helm", "helm_black", "خوذة سودة", 180, 1, 0, "helm_black", "", "mf"],
	["helm", "helm_white", "خوذة بيضة", 240, 2, 0, "helm_white", "", "mf"],
	["helm", "helm_red", "خوذة سباق", 0, 4, 30, "helm_red", "", "mf"],
	["bag", "bag_black", "جنطة سودة", 80, 0, 0, "bag_black", "", "mf"],
	["bag", "bag_army", "جنطة زيتونية", 110, 1, 0, "bag_army", "", "mf"],
	["bag", "bag_blue", "جنطة سفر", 160, 2, 0, "bag_blue", "", "mf"],
	["bag", "bag_red", "جنطة حمرة", 320, 3, 0, "bag_red", "", "mf"],
]
# الي يغطي الجسم كله، فما وياه بنطرون
const FULL := ["male_worksuit01", "toigo_shift_dress", "toigo_halter_dress_midi", "dish", "abaya"]
const CATS := ["top", "bot", "shoes", "hat", "glass", "mask", "bag"]
const HAIRS := {"m": ["", "short04", "short01", "short02", "short03", "culturalibre_hair_05", "cortu_short_messy_hair", "afro01", "cortu_strawberry_cloud_hair"], "f": ["long01", "ponytail01", "braid01", "bob01", "bob02", "toigo_curled_under_bob_with_bangs", "cortu_straight_bangs", "faydaen_hair_1", "short02"]}
const HAIRC := ["17120f", "2f211a", "4a2f1e", "7a4a26", "a8743f", "c9a468", "8e8a86", "dcd8d2", "7a1f1f", "24436a"]
const BEARDS := [["", "حليق"], ["stub", "خفيفة"], ["full", "كاملة"], ["beard_short", "كثيفة"]]
const BROWS := ["eyebrow001", "eyebrow002", "eyebrow003", "eyebrow004", "eyebrow008", "eyebrow009", "eyebrow010", "eyebrow012"]
const EYES := [["brown", "5a3018"], ["brownlight", "8a5a2c"], ["green", "5f7a3c"], ["blue", "4a78a8"], ["grey", "7d868c"]]
const SKINS := ["e3b394", "cf9a78", "b57d5a", "8f5c40", "5e3a28"]
const BODIES := {"m": [["m0", "عادي"], ["m1", "ضعيف"], ["m2", "رياضي"], ["m3", "عريض"]], "f": [["f0", "عادي"], ["f1", "ضعيف"], ["f2", "عريض"]]}
# ملامح الوجه: المفتاح والاسم
const FACE := [["noseSize", "حجم الخشم"], ["noseWidth", "عرض الخشم"], ["noseLength", "طول الخشم"], ["noseDepth", "بروز الخشم"], ["noseHump", "عظمة الخشم"], ["noseTip", "طرف الخشم"], ["headWidth", "عرض الوجه"], ["headLength", "طول الوجه"], ["chinWidth", "عرض الحنك"], ["chinProminent", "بروز الحنك"], ["cheekbones", "الخدود"], ["lips", "الشفايف"], ["mouthWidth", "عرض الحلگ"], ["eyeSize", "حجم العيون"], ["earSize", "حجم الأذن"], ["earWing", "بروز الأذن"], ["old", "العمر"]]
# أسعار الأطقم القديمة: ترجع لصاحبها لأن الأجسام تبدلت
const OLD := {"x7b": [140, 0], "x7c": [190, 0], "x7d": [230, 0], "x7e": [380, 0], "x7g": [0, 40], "x12": [160, 0], "x12b": [180, 0], "x12c": [200, 0], "x12d": [220, 0], "x10": [170, 0], "x10b": [190, 0], "x10c": [190, 0], "x6": [260, 0], "x6b": [280, 0], "x6c": [340, 0], "x6d": [520, 0], "x6g": [0, 65], "x9": [240, 0], "x9b": [260, 0], "x9c": [420, 0], "x11": [210, 0], "x1": [220, 0], "x1b": [260, 0], "x2": [180, 0], "x2b": [200, 0], "x2c": [240, 0], "x3b": [260, 0], "x4": [320, 0], "x4b": [420, 0], "x4g": [0, 40], "x5": [190, 0]}


static func piece(id: String) -> Array:
	for o in WEAR:
		if o[1] == id:
			return o
	return []


static func starter(g: String) -> Dictionary:
	if g == "f":
		return {"g": "f", "b": "f0", "skin": 1, "hair": "long01", "hc": "17120f", "brow": "eyebrow008", "beard": "", "must": false, "eye": "brown", "face": {}, "top": "fk2", "bot": "fj3", "shoes": "fh1", "hat": "", "glass": "", "mask": "", "bag": ""}
	return {"g": "m", "b": "m0", "skin": 1, "hair": "short04", "hc": "17120f", "brow": "eyebrow001", "beard": "stub", "must": false, "eye": "brown", "face": {}, "top": "t1", "bot": "b1", "shoes": "h1", "hat": "", "glass": "", "mask": "", "bag": ""}


# من مفاتيح المتجر إلى القطع الحقيقية
static func dress(w: Dictionary) -> Dictionary:
	var g: String = str(w["g"])
	var o: Dictionary = {"b": w["b"], "skin": g + str(int(w["skin"])) + ("o" if float(w["face"].get("old", 0.0)) > 0.45 and int(w["skin"]) in [1, 2] else ""), "hair": w["hair"], "hc": w["hc"], "brow": w["brow"], "beard": w["beard"], "must": w["must"], "eye": w["eye"], "face": w["face"]}
	for k in CATS:
		var p: Array = piece(str(w[k]))
		if p.is_empty():
			continue
		if k == "bot" and piece(str(w["top"])).size() > 6 and str(piece(str(w["top"]))[6]) in FULL:
			continue
		o[k] = p[6]
		if k != "mask" and p[7] != "":
			o[k + "c"] = p[7]
	return o


# يتأكد إن الشكل صحيح: من الحفظ القديم، أو من لاعب ثاني بالشبكة
static func fix(w: Variant) -> Dictionary:
	if not (w is Dictionary) or not str(w.get("g", "")) in ["m", "f"]:
		return starter("f" if w is Dictionary and str(w.get("hd", "")) in ["x1", "x2", "x3", "x4", "x5"] else "m")
	var g: String = str(w["g"])
	var o: Dictionary = starter(g)
	if BODIES[g].any(func(q: Array) -> bool: return q[0] == str(w.get("b", ""))):
		o["b"] = str(w["b"])
	var n := func(v: Variant, a: float, b: float) -> float:
		return clampf(float(v), a, b) if (v is float or v is int) and is_finite(float(v)) else 0.0
	o["skin"] = int(n.call(w.get("skin", 1), 0.0, 4.0))
	if str(w.get("hair", "-")) in HAIRS[g]:
		o["hair"] = str(w["hair"])
	if str(w.get("hc", "")) in HAIRC:
		o["hc"] = str(w["hc"])
	if str(w.get("brow", "")) in BROWS:
		o["brow"] = str(w["brow"])
	if g == "m":
		for q in BEARDS:
			if q[0] == str(w.get("beard", "-")):
				o["beard"] = q[0]
		o["must"] = w.get("must", false) is bool and bool(w.get("must", false))
	for q in EYES:
		if q[0] == str(w.get("eye", "")):
			o["eye"] = q[0]
	if w.get("face") is Dictionary:
		for q in FACE:
			if w["face"].has(q[0]):
				var z: float = snappedf(n.call(w["face"][q[0]], -1.0 if q[0] != "old" else 0.0, 1.0), 0.05)
				if absf(z) > 0.02:
					o["face"][q[0]] = z
	for k in CATS:
		var p: Array = piece(str(w.get(k, "")))
		if not p.is_empty() and g in str(p[8]) and (p[0] == k or k == "hat" and p[0] == "helm"):
			o[k] = p[1]
		elif not k in ["top", "bot", "shoes"]:
			o[k] = ""
	return o


# الأغراض: اسم، أيقونة، سعر، دم، وصف
const ITEMS := {
	"water": ["ماي", "water", 1, 6.0, "يرجع شوية من دمك"],
	"cola": ["بارد", "cola", 2, 7.0, "بارد ومنعش"],
	"snack": ["چبس", "snack", 2, 8.0, "على السريع"],
	"fruit": ["فاكهة", "fruit", 3, 12.0, "طازجة"],
	"burger": ["همبرگر", "burger", 8, 30.0, "وجبة مشبعة"],
	"kebab": ["كباب", "kebab", 12, 42.0, "نفر كباب وياه خبز"],
	"tea": ["چاي", "tea", 1, 5.0, "چاي مهيّل"],
	"cake": ["كيك", "cake", 5, 16.0, "قطعة كيك"],
	"pill": ["مسكّن", "pill", 6, 25.0, "يخفف الوجع"],
	"band": ["لزگة جروح", "band", 10, 45.0, "للجروح القوية"],
	"can": ["دبة بانزين", "can", 18, 0.0, "تعبي ثلث التانكي بأي مكان"],
	"tools": ["عدة تصليح", "tools", 35, 0.0, "تصلح السيارة شوية بمكانك"],
}
const SHOPS := {
	"market": ["أسواق الندى", "market", "34c26a", ["water", "cola", "snack", "fruit", "can", "tools"]],
	"pharm": ["صيدلية الشفاء", "pharm", "1fb46a", ["pill", "band", "water"]],
	"clinic": ["عيادة النور", "clinic", "2aa9c9", []],
	"clothes": ["أزياء الرافدين", "clothes", "9a7bff", []],
	"food": ["مطعم وكافيه", "food", "ff7a3d", ["tea", "burger", "kebab", "cake", "water", "cola"]],
	"hotel": ["فندق باب الشرجي", "hotel", "e8b04a", []],
	"cars": ["معارض الحبيبية", "cars", "4a90ff", []],
	"fix": ["الفيتر حمودي", "fix", "ffb020", []],
	"tune": ["الحجي المحترف", "tune", "b05cff", []],
	"wash": ["غسل وتشحيم", "wash", "39b6ff", []],
	"gas": ["محطة وقود", "fuel", "ff4d3d", []],
	"jobs": ["مكتب الشغل", "jobs", "ff9d2e", []],
	"lic": ["دائرة الإجازات", "key", "3f7be0", []],
	"guns": ["سلاح الرافدين", "aim", "c8892a", []],
}
# بالمعرض: النوع واللون الأول
const CARS := ["sedan", "taxi", "pickup", "roadster", "classic", "suv", "royal", "tipper", "semi", "sport", "bike", "scooter", "chopper", "tour", "race"]
# الماطورات: تعديلها صبغ ومحرك بس
const BIKES := ["scooter", "chopper", "tour", "race"]
const COLORS := ["e6e8ea", "15181b", "9aa1a8", "a5121c", "24435f", "1f5e3a", "c9851a", "5a1016", "3b2a6b", "c8b48a"]
# تعديلات: المفتاح، الاسم، الأيقونة، والخيارات [اسم، سعر]
const MODS := [
	["h", "الارتفاع", "lift", [["عادي", 0], ["منخفض", 180], ["مرتفع", 260], ["وحش", 520]]],
	["r", "الويلات", "rim", [["أصلي", 0], ["فضي", 90], ["ذهبي", 220], ["أسود", 120], ["كروم", 160]]],
	["t", "التظليل", "tint", [["شفاف", 0], ["خفيف", 40], ["متوسط", 70], ["غامق", 110]]],
	["s", "الجناح", "speed", [["بدون", 0], ["صغير", 110], ["كبير", 240]]],
	["n", "ضوا تحت السيارة", "lamp", [["بدون", 0], ["أزرق", 150], ["أحمر", 150], ["أخضر", 150], ["بنفسجي", 150], ["أبيض", 150]]],
]
const ROOM_F := 5
const ROOM_W := 6
# الغرفة: إيجار الليلة وسعر الشراء حسب الطابق
# الإيجار أسبوع حقيقي كامل
static func room_price(n: int) -> Array:
	var f: int = n / 100
	return [120 + f * 40, 1800 + f * 700]


# مواقف السيارات الي تجي ويه الغرفة
static func room_spots(n: int) -> int:
	return 1 + n / 200


# التعديل الداخلي: المفتاح، الاسم، الأيقونة، شنو يسوي، وأسعار المراحل
const INNER := [
	["en", "الماكنة", "speed", "سرعة وتسارع أعلى", [0, 220, 480, 950]],
	["tu", "التيربو", "gas", "دفعة قوية بالبداية", [0, 260, 560, 1100]],
	["br", "البريك", "brake", "توگف أسرع", [0, 120, 260, 520]],
	["ti", "التايرات", "rim", "مسكة أقوى بالأرض", [0, 140, 300, 620]],
	["su", "الدبلات", "lift", "ميلان أقل بالاستدارة", [0, 130, 280, 560]],
	["ar", "الحماية", "lock", "تتأذى أقل من الدعمات", [0, 150, 320, 640]],
]


# برادات الماي: x, z, الأرض, الاتجاه
const COOLERS := [[-158.31, 198.15, 0.15, 3.056], [476.35, 163.47, 0.15, 0.148], [7.01, -99.11, 0.15, -1.468], [6.47, 125.92, 0.15, 1.597], [431.05, 390.26, 0.15, -2.937], [-244.26, 28.89, 0.15, 1.64], [-519.58, -68.41, 0.15, 0.01], [-354.33, 348.14, 0.15, -1.681], [431.64, -37.12, 0.15, -3.049], [257.12, 262.56, 0.15, -1.571], [246.27, -64.22, 0.15, -1.571], [148.34, 245.71, 0.15, -1.626], [256.62, 54.63, 0.15, -1.571], [340.29, -145.53, 0.15, -3.05], [-207.94, -161.17, 0.15, -0.089], [77.6, 402.21, 0.15, -0.007], [368.68, 197.05, 0.15, -3.018], [582.19, -66.16, 0.15, 0.047], [-49.74, 35.48, 0.15, -1.498], [-353.48, 102.45, 0.15, 1.595], [-49.66, 308.24, 0.15, 3.083], [-333.57, -159.1, 0.15, 3.064], [597.99, 166.97, 0.15, -3.069], [-425.08, 267.26, 0.15, -0.036], [127.97, 47.14, 0.15, 1.641], [-117.82, -74.88, 0.15, -1.469], [247.04, 367.72, 0.15, -1.571], [-444.01, -165.44, 0.15, 3.107], [307.75, -261.84, 0.15, 0.086], [174.38, 141.98, 0.15, 1.571], [-593.97, 310.15, 0.15, 1.464], [-421.95, -269.74, 0.15, 3.093], [122.47, -205.57, 0.15, -1.498], [-572.38, 206.41, 0.15, -1.624]]

# حركات تنشاف عند الباقين غير الرقص
const ACT_NET := ["shake_w", "sit_m", "up_sm", "drink_m", "shake1", "shake2", "throw_m", "box_j", "box_c", "box_h", "die1", "die2"]
const ACTS := [["dn_hip", "هيب هوب", "dance"], ["dn_samba", "سامبا", "dance"], ["dn_belly", "شرقي", "dance"], ["dn_silly", "رقصة مضحكة", "dance"]]


# السعر مختصر: 250K أو 1.8M (الفلوس محفوظة بالألوف)
static func cash(k: int) -> String:
	if absi(k) < 1000:
		return "%dK" % k
	var s: String = "%.3f" % (k / 1000.0)
	return s.rstrip("0").trim_suffix(".") + "M"


# مبلغ صغير بالدينار: 1 500
static func din(d: int) -> String:
	return full(0, d)


# الرصيد كامل: 6 000 000. الفراغ من النوع الي ما يقلب الرقم بالعربي. c: كسور الألف
static func full(k: int, c: int = 0) -> String:
	var s: String = str(absi(k) * 1000 + c)
	var o: String = ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			o += "\u00a0"
		o += s[i]
	return ("-" if k < 0 else "") + o


static func car_price(k: String, cars: Dictionary) -> int:
	return roundi(float(cars[k]["v"]) * 1000.0)


# سعر الرجعة: نص السعر حسب حالتها
static func sell_price(q: Dictionary, cars: Dictionary) -> int:
	return int(car_price(q["k"], cars) * (0.35 + 0.25 * float(q["e"])))
