extends Node
# الحساب: Google أو Discord أو ضيف. التقدم ينحفظ بالحساب ويرجع على أي جهاز.
# الدخول بالمتصفح (PKCE): كلمة السر ما تمر باللعبة، والرمز الي يرجع ما يفيد بدون السر الي بجهازنا

const Store = preload("res://store.gd")
const URL := "https://pnpzgeqjlpilaetrneug.supabase.co"
const KEY := "sb_publishable_HOmRmsnRof7ZvkimHNPvew_Mf0VowHq"
const FILE := "user://account.json"
const EVERY := 60.0

var game: Variant = null
# guest ضيف، wait ننتظر المتصفح، in داخل، out انفتح على جهاز ثاني
var st: String = "guest"
var tok: Dictionary = {}
var dev: String = ""
# اختار يلعب ضيف قبل، فما نسأله كل مرة
var asked: bool = false
var busy: bool = false
var gate: String = ""
var code_v: String = ""
var wait_t: float = 0.0
var poll_t: float = 0.0
var beat: float = 8.0
var last: String = ""
var prov: String = ""
# للفحص: يرد بدل الخادم
var fake: Callable = Callable()


func setup() -> void:
	var d: Dictionary = Store.read(FILE)
	dev = str(d.get("dev", ""))
	if dev.length() != 32:
		dev = _hex(16)
	asked = bool(d.get("asked", false))
	if str(d.get("refresh", "")) != "":
		tok = {"refresh": d["refresh"], "access": "", "till": 0.0, "uid": str(d.get("uid", "")), "name": str(d.get("name", "")), "prov": str(d.get("prov", ""))}
		st = "in"
	_keep()


func _keep() -> void:
	var d: Dictionary = {"dev": dev, "asked": asked}
	if not tok.is_empty():
		for k in ["refresh", "uid", "name", "prov"]:
			d[k] = tok.get(k, "")
	Store.write(FILE, d)


func _hex(n: int) -> String:
	return Crypto.new().generate_random_bytes(n).hex_encode()


func on() -> bool:
	return st == "in"


# ============ الاتصال ============

func _req(path: String, body: Dictionary, auth: bool = false) -> Array:
	if fake.is_valid():
		return fake.call(path, body, auth)
	var h := HTTPRequest.new()
	h.timeout = 15.0
	add_child(h)
	var hd := PackedStringArray(["Content-Type: application/json", "apikey: " + KEY])
	if auth:
		hd.append("Authorization: Bearer " + str(tok.get("access", "")))
	if h.request(URL + path, hd, HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		h.queue_free()
		return [0, null]
	var r: Array = await h.request_completed
	h.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS:
		return [0, null]
	return [r[1], JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())]


func _take_tokens(d: Variant) -> bool:
	if not (d is Dictionary) or not d.has("access_token") or not d.has("refresh_token"):
		return false
	tok["access"] = str(d["access_token"])
	tok["refresh"] = str(d["refresh_token"])
	tok["till"] = Time.get_unix_time_from_system() + float(d.get("expires_in", 3600)) - 90.0
	var u: Variant = d.get("user", {})
	if u is Dictionary:
		tok["uid"] = str(u.get("id", tok.get("uid", "")))
		var m: Variant = u.get("user_metadata", {})
		if m is Dictionary:
			tok["name"] = str(m.get("full_name", m.get("name", tok.get("name", "")))).substr(0, 40)
	_keep()
	return true


# مفتاح شغال؟ يجدده إذا خلص وقته. يرجع ok أو net أو bad
func _fresh() -> String:
	if tok.is_empty():
		return "bad"
	if str(tok.get("access", "")) != "" and Time.get_unix_time_from_system() < float(tok["till"]):
		return "ok"
	var r: Array = await _req("/auth/v1/token?grant_type=refresh_token", {"refresh_token": tok["refresh"]})
	if r[0] == 200 and _take_tokens(r[1]):
		return "ok"
	return "bad" if r[0] >= 400 and r[0] < 500 and r[0] != 429 else "net"


func _rpc(fn: String, body: Dictionary) -> Array:
	var f: String = await _fresh()
	if f != "ok":
		return [401 if f == "bad" else 0, null]
	return await _req("/rest/v1/rpc/" + fn, body, true)


# ============ الدخول ============

static func b64url(b: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(b).replace("+", "-").replace("/", "_").replace("=", "")


func login_url(p: String) -> String:
	gate = _hex(32)
	code_v = _hex(32)
	var back: String = URL + "/functions/v1/login?rid=" + gate.sha256_text()
	return "%s/auth/v1/authorize?provider=%s&redirect_to=%s&code_challenge=%s&code_challenge_method=s256" % [URL, p, back.uri_encode(), b64url(code_v.sha256_buffer())]


func login(p: String) -> void:
	prov = p
	var u: String = login_url(p)
	st = "wait"
	wait_t = 300.0
	poll_t = 4.0
	show()
	OS.shell_open(u)


func stop_wait() -> void:
	st = "guest"
	gate = ""


func _process(dt: float) -> void:
	if game == null or not game.ready_ok:
		return
	if st == "wait":
		wait_t -= dt
		poll_t -= dt
		if wait_t <= 0.0:
			stop_wait()
			show("الوقت خلص. جرّب مرة ثانية")
		elif poll_t <= 0.0 and not busy:
			poll_t = 2.5
			_poll()
	elif st == "in" and game.mode == "play":
		beat -= dt
		if beat <= 0.0 and not busy:
			beat = EVERY
			push()


func _poll() -> void:
	busy = true
	var r: Array = await _req("/functions/v1/login", {"key": gate})
	busy = false
	if st != "wait" or r[0] != 200 or not (r[1] is Dictionary) or str(r[1].get("code", "")) == "":
		return
	busy = true
	tok = {"prov": prov}
	var t: Array = await _req("/auth/v1/token?grant_type=pkce", {"auth_code": r[1]["code"], "code_verifier": code_v})
	busy = false
	gate = ""
	if t[0] != 200 or not _take_tokens(t[1]):
		tok = {}
		st = "guest"
		show("ما كمل الدخول. جرّب مرة ثانية")
		return
	asked = true
	_keep()
	_enter()


# دخل: نشوف إذا الحساب بيه تقدم، وإذا مفتوح بجهاز ثاني نسأل قبل
func _enter() -> void:
	busy = true
	var r: Array = await _rpc("save_get", {})
	busy = false
	if r[0] != 200 or not (r[1] is Dictionary):
		tok = {}
		st = "guest"
		_keep()
		show("ما گدرنا نوصل لحسابك. تأكد من النت وجرّب مرة ثانية")
		return
	st = "in"
	_keep()
	var d: Variant = r[1].get("data")
	if not (d is Dictionary) or d.is_empty():
		await push(true)
		show("تم. تقدمك من هسه ينحفظ بحسابك")
		return
	if str(r[1].get("device", "")) != dev and float(r[1].get("ago", 9999)) < 150.0:
		st = "out"
		game._confirm("حسابك مفتوح على جهاز ثاني", "إذا كملت هنا، يطلع من ذاك الجهاز", "كمّل هنا", func() -> void:
			st = "in"
			_restore(d), func() -> void:
			out(false))
		return
	_restore(d)


# ============ الحفظ والرجوع ============

func bundle() -> Dictionary:
	var s: Dictionary = Store.read(Store.SET)
	return {"v": 1, "who": s.get("who", {}), "made": bool(s.get("made", false)), "state": game._last_state()}


# يرفع التقدم إذا تغيّر، وإلا بس يگول بعدني هنا
func push(take: bool = false) -> void:
	if st != "in":
		return
	if game.mode == "play":
		game._save()
	var b: Dictionary = bundle()
	var h: String = JSON.stringify(b).md5_text()
	busy = true
	var r: Array = await _rpc("save_put", {"dev": dev, "d": null if h == last else b, "take": take})
	busy = false
	if r[0] == 200:
		if str(r[1]) == "other":
			_kicked()
		else:
			last = h
	elif r[0] == 401:
		# الدخول انلغى أو الحساب انمسح: يكمل ضيف وتقدمه بجهازه
		tok = {}
		st = "guest"
		_keep()
		game.toast("انتهى تسجيل الدخول. سجّل مرة ثانية حتى ينحفظ تقدمك")


func _kicked() -> void:
	st = "out"
	if game.mode == "play":
		game.to_menu()
	show()


# نكتب تقدم الحساب بالجهاز ونفتح اللعبة من جديد. تقدم الضيف ينحفظ احتياط
func _restore(d: Dictionary) -> void:
	busy = true
	await _rpc("save_put", {"dev": dev, "d": null, "take": true})
	busy = false
	var s: Dictionary = Store.read(Store.SET)
	Store.write("user://guest_backup.json", bundle())
	var who: Variant = d.get("who", {})
	s["who"] = who if who is Dictionary else {}
	s["made"] = bool(d.get("made", false))
	s["last"] = Store.CITY
	var w: Dictionary = Store.city()
	var state: Variant = d.get("state", {})
	w["state"] = state if state is Dictionary else {}
	Store.save_world(w)
	Store.write(Store.SET, s)
	again()


func again() -> void:
	game.mode = "leaving"
	game.get_tree().reload_current_scene()


# تسجيل خروج: آخر تقدم يرتفع، والجهاز يرجع ضيف جديد
func out(clean: bool = true) -> void:
	if clean and st == "in":
		await push()
		_req("/auth/v1/logout?scope=local", {}, true)
	tok = {}
	st = "guest"
	asked = true
	_keep()
	if clean:
		_blank()
	else:
		show()


func _blank() -> void:
	var s: Dictionary = Store.read(Store.SET)
	s["who"] = {}
	s["made"] = false
	Store.write(Store.SET, s)
	Store.drop(Store.world_path(Store.CITY))
	again()


func wipe() -> void:
	busy = true
	var r: Array = await _rpc("account_delete", {})
	busy = false
	if r[0] != 200:
		show("ما انمسح الحساب. تأكد من النت وجرّب مرة ثانية")
		return
	tok = {}
	st = "guest"
	_keep()
	_blank()


# ============ النافذة ============

func title() -> String:
	return str(tok.get("name", "")) if on() and str(tok.get("name", "")) != "" else "حسابي"


# عند «ابدء» أول مرة: يختار شلون يدخل. يرجع true إذا فتحنا النافذة
func ask_first() -> bool:
	if asked or on():
		return false
	show("", true)
	return true


func show(note: String = "", first: bool = false) -> void:
	var box: VBoxContainer = game._open("حسابي", false, func() -> void:
		if st == "wait":
			stop_wait()
		game.close_now())
	var mid := CenterContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(mid)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(620, 0)
	v.add_theme_constant_override("separation", 12)
	mid.add_child(v)
	if note != "":
		game._label(v, note, 22, game.GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	match st:
		"wait":
			game._label(v, "كمّل الدخول بالمتصفح", 32, game.TXT)
			game._label(v, "ومن يكتبلك «تم الدخول» ارجع للعبة، حسابك يفتح وحده", 22, game.SUB)
			game._button(v, "افتح المتصفح مرة ثانية", game.TEAL, func() -> void:
				login(prov))
			game._button(v, "إلغاء", game.CARD, func() -> void:
				stop_wait()
				show())
		"in":
			game._label(v, title(), 34, game.TXT)
			game._label(v, "داخل بـ %s. تقدمك ينحفظ ويرجع على أي جهاز" % ("Google" if tok.get("prov", "") == "google" else "Discord"), 22, game.SUB)
			game._button(v, "إلغاء", game.CARD, game.close_now)
			game._button(v, "تسجيل خروج", game.RED, func() -> void:
				game._confirm("تسجيل خروج؟", "تقدمك محفوظ بحسابك، ويرجع من تدخل بيه مرة ثانية", "اي، سجّل خروج", out, show))
			_small(v, "امسح حسابي", func() -> void:
				game._confirm("تمسح حسابك نهائياً؟", "سياراتك وفلوسك ومستواك كلها تنمسح وما ترجع أبداً", "اي، امسحه", wipe, show))
		"out":
			game._label(v, "حسابك انفتح على جهاز ثاني", 32, game.TXT)
			game._label(v, "ما يصير ينلعب من جهازين سوا، حتى ما يخرب تقدمك", 22, game.SUB)
			game._button(v, "كمّل هنا", game.TEAL, func() -> void:
				_enter())
			game._button(v, "العب كضيف", game.CARD, func() -> void:
				st = "guest"
				tok = {}
				_keep()
				_blank())
		_:
			game._label(v, "سجّل حتى يبقى تقدمك محفوظ", 32, game.TXT)
			game._label(v, "سياراتك وفلوسك ترجعلك على أي جهاز، حتى لو مسحت اللعبة", 22, game.SUB)
			game._button(v, "ادخل بـ Google", Color("f3f5f5"), func() -> void:
				login("google")).name = "google"
			game._button(v, "ادخل بـ Discord", Color("5865f2"), func() -> void:
				login("discord")).name = "discord"
			game._button(v, "العب كضيف", game.CARD, func() -> void:
				asked = true
				_keep()
				game.close_now()
				if first:
					game.front.enter()).name = "guest"
	_small(v, "الخصوصية", func() -> void:
		OS.shell_open(URL + "/functions/v1/login/privacy"))


func _small(v: Node, t: String, cb: Callable) -> void:
	var b: Button = game._button(v, t, Color("133844"), cb)
	b.custom_minimum_size.y = 44
	b.add_theme_font_size_override("font_size", 19)
