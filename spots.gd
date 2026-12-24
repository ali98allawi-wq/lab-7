extends Node3D
# أماكن المهن والخدمات الموزعة بالمدينة. taxi و deliver شغالات، والباقي «قريباً»

const City = preload("res://city.gd")
const Buf = preload("res://meshbuf.gd")
# المجموعة، ومكانها بصورة الخريطة
const AT := [
	["taxi", 660, 272], ["taxi", 428, 300], ["fish", 598, 102], ["fish", 955, 215], ["fish", 918, 300], ["fish", 262, 412],
	["wood", 662, 45], ["mine", 775, 72], ["cash", 655, 535], ["deliver", 650, 590], ["deliver", 465, 350], ["truck", 740, 600],
	["truck", 560, 725], ["mech", 495, 523], ["teach", 590, 540], ["fuel", 358, 275], ["fuel", 778, 122], ["fuel", 815, 350],
	["fuel", 845, 410], ["fuel", 690, 478], ["fuel", 595, 612], ["fuel", 880, 528], ["charge", 385, 300], ["charge", 462, 287],
	["charge", 868, 378], ["charge", 618, 450], ["charge", 680, 625], ["charge", 780, 655], ["fix", 330, 308], ["fix", 340, 140],
	["fix", 410, 76], ["fix", 755, 18], ["fix", 530, 503], ["fix", 440, 573], ["fix", 752, 392], ["fix", 845, 312],
	["fix", 690, 560], ["fix", 612, 352], ["p2p", 848, 540], ["trade", 608, 506], ["pharm", 341, 175], ["pharm", 380, 268],
	["pharm", 495, 262], ["pharm", 557, 285], ["pharm", 608, 262], ["pharm", 378, 350], ["pharm", 510, 350], ["pharm", 645, 350],
	["pharm", 640, 372], ["pharm", 440, 430], ["pharm", 535, 410], ["pharm", 400, 450], ["pharm", 585, 455], ["pharm", 828, 432],
	["pharm", 690, 12], ["clothes", 552, 262], ["clothes", 362, 328], ["clothes", 415, 325], ["clothes", 565, 425], ["clothes", 368, 470],
	["clothes", 728, 505], ["clothes", 822, 288], ["clothes", 795, 410], ["barber", 655, 300],
]
const LIVE := ["taxi", "deliver"]

var game: Variant = null
# {g, p, h, y}
var list: Array = []


func setup() -> void:
	for q in AT:
		var p := Vector2((q[1] - 125.0) * 4.07, q[2] * 4.07)
		var n: Dictionary = game.city.near_edge(p, true, 900.0)
		if n.is_empty():
			continue
		var e: Dictionary = game.city.edges[n["e"]]
		var s: float = clampf(n["s"], minf(16.0, float(e["l"]) * 0.5), maxf(float(e["l"]) - 16.0, float(e["l"]) * 0.5))
		var o: Array = game.city.on_edge(n["e"], s)
		var side := Vector2(-o[1].y, o[1].x)
		var f: float = 1.0 if (p - o[0]).dot(side) >= 0.0 else -1.0
		var w: Vector2 = o[0] + side * f * (float(e["w"]) * 0.5 + 2.3)
		list.append({"g": q[0], "p": w, "h": atan2(-side.x * f, -side.y * f), "y": game.ground_y(w, float(o[2]) + 1.0)})
	var key: Dictionary = {}
	for k in game.MapView.KEYS:
		key[k[0]] = k
	var mesh: Dictionary = {}
	for q in list:
		var k: Array = key[q["g"]]
		if not mesh.has(q["g"]):
			var o := Buf.new()
			o.cyl(0, 0, 0, 0.22, 0.18, 0.12, 10, "33505a")
			o.cyl(0, 0.1, 0, 0.055, 0.045, 2.5, 8, "5b666c")
			o.box(0, 2.35, 0, 1.75, 0.82, 0.07, k[2])
			o.box(0, 2.31, 0, 1.83, 0.90, 0.04, "f3f5f5")
			mesh[q["g"]] = o.mesh(game.city.mat)
		var n := MeshInstance3D.new()
		n.mesh = mesh[q["g"]]
		n.position = Vector3(q["p"].x, q["y"], q["p"].y)
		n.rotation.y = q["h"]
		n.visibility_range_end = 110.0
		add_child(n)
		game.city.pole(q["p"].x, q["p"].y, 0.12)
		for m in [1.0, -1.0]:
			var l := Label3D.new()
			l.text = str(k[3]) + ("" if LIVE.has(q["g"]) else "\nقريباً")
			l.font = game.font
			l.font_size = 52
			l.outline_size = 0
			l.line_spacing = -8.0
			l.pixel_size = minf(0.0052, 1.6 / maxf(game.font.get_string_size(str(k[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 52).x, 1.0))
			l.double_sided = false
			l.position = Vector3(0, 2.76, 0.045 * m)
			l.rotation.y = 0.0 if m > 0.0 else PI
			l.visibility_range_end = 45.0
			n.add_child(l)


# لوحة شغل يمي أگدر أبدي منها
func near() -> Dictionary:
	if game.jobs.active():
		return {}
	var p: Vector2 = game.pos2()
	for q in list:
		if LIVE.has(q["g"]) and p.distance_to(q["p"]) < (9.0 if game.in_car else 4.0):
			return {"act": "job_taxi", "t": "ابدي شغل التكسي"} if q["g"] == "taxi" else {"act": "job_food", "t": "ابدي شغل التوصيل"}
	return {}
