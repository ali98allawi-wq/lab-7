extends RefCounted
# الأصدقاء والكتم والحظر، وبطاقة اللاعب القريب

const GOLD := Color("ffc233")
const GREEN := Color("2fbf71")
const RED := Color("e5484d")
const SUB := Color("9aa7b4")
var ui: Control = null
var game: Node = null
var tab: String = "friends"


func has(k: String, pid: String) -> bool:
	return pid != "" and game.S[k].any(func(q: Array) -> bool: return q[0] == pid)


func put(k: String, pid: String, nm: String) -> void:
	drop(k, pid)
	if pid != "":
		game.S[k].append([pid, nm])
		if game.S[k].size() > 200:
			game.S[k].pop_front()


func drop(k: String, pid: String) -> void:
	game.S[k] = game.S[k].filter(func(q: Array) -> bool: return q[0] != pid)


func signed() -> bool:
	if game.acc.on():
		return true
	ui.toast("سجّل بـ Google أو Discord أول، حتى ينحفظون بحسابك", true)
	return false


# اللاعب الموجود هسه بهذا الرمز
func live(pid: String) -> String:
	for i in game.net.others:
		if game.net.others[i]["pid"] == pid:
			return i
	return ""


func add(i: String) -> void:
	var o: Dictionary = game.net.others.get(i, {})
	if o.is_empty() or not signed():
		return
	if has("friends", o["pid"]):
		ui.toast("هو صديقك من قبل")
	elif not o["u"]:
		ui.toast("هذا اللاعب ضيف. لازم يسجّل دخول حتى تصيرون أصدقاء", true)
	else:
		game.net.to(i, "f", {"st": "ask"})
		o["asked"] = true
		ui.toast("انرسل طلب الصداقة لـ %s" % o["n"])


# وصل طلب أو جواب
func hear(i: String, st: String) -> void:
	var o: Dictionary = game.net.others[i]
	if o["pid"] == "" or not game.acc.on():
		return
	if st == "yes" and o.get("asked", false):
		o["asked"] = false
		put("friends", o["pid"], o["n"])
		ui.toast("%s صار صديقك" % o["n"])
		game.snd.hit("level", 0.8)
		game.save()
	elif st == "ask" and not has("friends", o["pid"]) and game.net.clock - float(o.get("fa", -99.0)) > 15.0:
		o["fa"] = game.net.clock
		game.net.inv = {"i": i, "a": "friend", "till": game.net.clock + 12.0}
		ui.toast("%s يريد يصير صديقك. اضغط «قبول»" % o["n"])


func yes(i: String) -> void:
	var o: Dictionary = game.net.others.get(i, {})
	if o.is_empty():
		return
	game.net.to(i, "f", {"st": "yes"})
	put("friends", o["pid"], o["n"])
	ui.toast("%s صار صديقك" % o["n"])
	game.save()


func block(i: String) -> void:
	var o: Dictionary = game.net.others.get(i, {})
	if o.is_empty() or not signed():
		return
	put("blocks", o["pid"], o["n"])
	drop("friends", o["pid"])
	game.net.to(i, "b", {"on": 1})
	o["no"] = true
	ui.toast("انحظر %s. بعد ما تشوفون بعض" % o["n"])
	game.save()


# بطاقة لاعب
func card(i: String) -> void:
	var o: Dictionary = game.net.others.get(i, {})
	if o.is_empty():
		return
	var v: VBoxContainer = ui.open("pal", o["n"] if o["n"] != "" else "لاعب", "user", 560.0)
	ui.lab(v, "المستوى %d" % int(o["l_"]), 21, SUB)
	var s: VBoxContainer = ui.scroll(v, 12)
	if has("friends", o["pid"]):
		ui.btn(s, "شيله من الأصدقاء", func() -> void:
			drop("friends", o["pid"])
			card(i), ui.BOX2, ui.TXT, "minus")
	else:
		ui.btn(s, "أضفه صديق", func() -> void:
			add(i)
			ui.close(), GREEN, Color.WHITE, "plus").name = "add"
	var m: bool = has("mutes", o["pid"])
	ui.btn(s, "شيل الكتم" if m else "اكتم رسايله", func() -> void:
		if m:
			drop("mutes", o["pid"])
		else:
			put("mutes", o["pid"], o["n"])
		card(i), ui.BOX2, ui.TXT, "sound" if m else "mute").name = "mute"
	ui.btn(s, "احظره", func() -> void:
		ui.ask("تحظر %s؟" % o["n"], "ما تشوفون بعض ولا توصلك رسايله. تگدر تشيل الحظر بأي وقت", "اي، احظره", func() -> void:
			ui.close()
			block(i), func() -> void: card(i)), Color(RED, 0.28), Color("ff9a9d"), "close").name = "block"


# القريبين مني لحد 5 أمتار: ضغطة على الاسم تدز الدعوة
func around() -> void:
	var v: VBoxContainer = ui.open("around", "إضافة صديق", "user", 560.0)
	ui.lab(v, "اللاعبين القريبين منك", 19, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	var s: VBoxContainer = ui.scroll(v, 10)
	var l: Array = game.net.around(5.0)
	if l.is_empty():
		var e: Label = ui.lab(s, "ماكو أحد قريب. قرّب من لاعب لحد 5 أمتار", 20, SUB, HORIZONTAL_ALIGNMENT_CENTER)
		e.custom_minimum_size.y = 140
		e.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for q in l:
		var i: String = q[1]
		var o: Dictionary = game.net.others[i]
		var f: bool = has("friends", o["pid"])
		ui.item(s, "user", str(o["n"]) if o["n"] != "" else "لاعب", "المستوى %d   %d متر" % [int(o["l_"]), maxi(1, roundi(float(q[0])))], "صديقك" if f else "إضافة", func() -> void:
			if f:
				card(i)
				return
			add(i)
			ui.close(), GREEN if f else GOLD).name = "add_" + i


# صفحة الأصدقاء
func open(t: String = "") -> void:
	if t != "":
		tab = t
	var back: Callable = ui.gate.lobby if game.mode == "menu" else ui.menu
	var v: VBoxContainer = ui.open("pals", "الأصدقاء", "user", 620.0, GOLD, back)
	var r: HBoxContainer = ui.row(v, 8)
	for q in [["friends", "أصدقائي"], ["now", "بالمدينة هسه"], ["blocks", "محظورين"]]:
		ui.btn(r, q[1], func() -> void: open(q[0]), GOLD if tab == q[0] else ui.BOX2, ui.INK if tab == q[0] else ui.TXT, "", 50.0, 18).name = q[0]
	var s: VBoxContainer = ui.scroll(v, 10)
	var l: Array = []
	if tab == "now":
		for i in game.net.others:
			var o: Dictionary = game.net.others[i]
			if o["n"] != "" and not o["no"]:
				l.append([o["pid"], o["n"], i])
	else:
		for q in game.S[tab]:
			l.append([q[0], q[1], live(q[0])])
	if l.is_empty():
		var e: Label = ui.lab(s, {"friends": "ما عندك أصدقاء بعد. وگف يم لاعب، ومن دائرة النقاط اضغط «إضافة صديق»", "now": "ماكو لاعبين بالمدينة هسه" if game.mode != "menu" else "ادخل المدينة حتى تشوف منو بيها", "blocks": "ما حظرت أحد"}[tab], 20, SUB, HORIZONTAL_ALIGNMENT_CENTER)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.custom_minimum_size.y = 140
	for q in l:
		var bx := PanelContainer.new()
		bx.add_theme_stylebox_override("panel", ui.sb(ui.BOX, 14, Color.TRANSPARENT, 12))
		s.add_child(bx)
		var w: HBoxContainer = ui.row(bx, 12)
		w.add_child(ui.pic("user", 38, GREEN if q[2] != "" else SUB))
		var c: VBoxContainer = ui.col(w, -2)
		ui.lab(c, q[1], 23)
		if tab != "blocks":
			ui.lab(c, "بالمدينة هسه" if q[2] != "" else "مو موجود هسه", 16, Color("7ee2a0") if q[2] != "" else SUB)
		if tab == "blocks":
			_b(w, "شيل الحظر", func() -> void:
				drop("blocks", q[0])
				if q[2] != "":
					game.net.others[q[2]]["no"] = false
					game.net.to(q[2], "b", {"on": 0})
				game.save()
				open())
		elif q[2] != "":
			_b(w, "روح له", func() -> void:
				game.nav.go(game.net.others[q[2]]["at"], q[1], "user")
				ui.close())
			_b(w, "...", func() -> void: card(q[2]), 64.0)
		else:
			_b(w, "شيله", func() -> void:
				drop("friends", q[0])
				open())


func _b(p: Node, t: String, cb: Callable, w: float = 130.0) -> void:
	var b: Button = ui.btn(p, t, cb, ui.BOX2, ui.TXT, "", 48.0, 18)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = w
