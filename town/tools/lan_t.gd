extends SceneTree
# لاعب وهمي لفحص الهوتسبوت: -- <اسم> <ثواني>
var g: Node


func _init() -> void:
	go()


func go() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	g = load("res://game.gd").new()
	g.dry = true
	root.add_child(g)
	while not g.ready_ok:
		await process_frame
	g.S["made"] = true
	g.S["tale"] = -1
	g.S["name"] = a[0]
	g.net.on = true
	g.ui.play()
	g.ui.close()
	var t0: int = Time.get_ticks_msec()
	var first: int = -1
	var saw: Dictionary = {}
	var n: int = 0
	var most: int = 0
	var end: float = float(a[1])
	print(a[0], " id ", g.net.id, " ready mode ", g.mode)
	while Time.get_ticks_msec() - t0 < end * 1000.0:
		await process_frame
		n += 1
		var s: int = (Time.get_ticks_msec() - t0) / 1000
		for i in g.net.others:
			var o: Dictionary = g.net.others[i]
			if o["n"] != "" and o["man"] != null:
				if first < 0:
					first = Time.get_ticks_msec() - t0
				saw[o["n"]] = Vector3(o["at"]).distance_to(g.me.global_position)
		most = maxi(most, g.net.others.size())
		if s == int(end * 0.6) and not has_meta("said"):
			set_meta("said", true)
			g.net.say("هلو من " + a[0])
	print("LAN ", a[0], " saw ", saw, " first ms ", first, " peers ", g.net.lan.peers.size(), " most ", most, " got ", g.net.lan.at.size(), " chat ", g.net.log_l.map(func(q: Array) -> String: return str(q[1])), " status ", g.net.status(), " mine ", g.net.lan.mine, " ws ", g.net.joined)
	quit()
