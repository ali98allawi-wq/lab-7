extends SceneTree
# يفتح اللعبة ويجرب كل النوافذ والتعديلات ويصوّر. يشتغل على GitHub بس

var g: Node
var n: int = 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("user://")
	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute("user://save.json")
	change_scene_to_file("res://main.tscn")
	_run()


func wait(k: int) -> void:
	for i in k:
		await process_frame


func shot(t: String) -> void:
	await wait(4)
	n += 1
	var img: Image = root.get_texture().get_image()
	if img != null:
		img.save_jpg("shots/%02d_%s.jpg" % [n, t], 0.8)


func at(id: String) -> void:
	for p in g.city.places:
		if p["id"] == id:
			g.car_x = p["x"]
			g.car_z = p["z"]
			g.me_x = p["x"] + 3.0
			g.me_z = p["z"]
	g.v = 0.0
	g.tick = 0.0
	await wait(3)


func _run() -> void:
	await wait(5)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	await shot("character")
	g.close_dialog()
	g.quality = 2
	g.set_quality(2)
	await shot("street")
	g._toggle_car()
	await shot("in_car")
	g.gas_id = 5
	for i in 90:
		g.car_h = 0.0
		await process_frame
	g.gas_id = -1
	await shot("drive")
	g.cash = 90000
	for id in ["auction", "show1", "fuel1", "fix", "paint", "wash", "tune", "food", "mk1", "clothes", "home"]:
		await at(id)
		await shot("at_" + id)
		g._enter_place()
		await shot("dlg_" + id)
		if id == "auction":
			g.trade._au_start()
			for k in 40:
				g.trade.sec = 1.0
				if k % 3 == 0:
					g.trade._bid(3, 2)
				await wait(2)
				if g.trade.au.is_empty() or g.trade.au["done"]:
					break
			await shot("auction_end")
			while not g.trade.au.is_empty() and not g.trade.au["done"]:
				g.trade._second()
		if id == "show1":
			g.trade.show_tab = "buy"
			g.trade.open_show()
			await shot("show_buy")
			if g.garage.size() > 1:
				g.trade._offer(g.my_car())
				g.trade.show_tab = "sell"
				g.trade.open_show()
				await shot("show_offer")
		if id == "tune":
			for t in g.trade.MOD_KEYS:
				g.trade.mod_tab = t
				g.trade.open_tune()
				for q in g.trade.MODS[t]["o"].size():
					g.trade.pick["v"] = q
					g.trade.open_tune()
					await wait(1)
				if t == "h" or t == "n":
					g.trade.pick["v"] = 3
					g.trade.open_tune()
					await shot("tune_" + t)
		g.dialog = null if g.dialog == null else g.dialog
		g.close_dialog()
	var c: Dictionary = g.my_car()
	await at("tune")
	for q in [["monster", {"r": 2, "h": 3, "o": 0, "t": 0, "s": 2, "n": 1}], ["open", {"r": 1, "h": 1, "o": 1, "t": 0, "s": 1, "n": 2}]]:
		for kd in ["suv", "sport", "sedan"]:
			c["k"] = kd
			c["m"] = q[1]
			c["c"] = "1f7fd1"
			g._make_car()
			g.cam_h = 2.3
			g.yaw = 2.3
			g.yaw_hold = 99.0
			await shot(q[0] + "_" + kd)
	g.yaw_hold = 0.0
	g.yaw = 0.0
	g.hour = 22.0
	g._sky_update(1.0)
	await shot("night")
	g.hour = 12.0
	for w in 5:
		g.weather = w
		g._sky_update(1.0)
		await wait(20)
		await shot("weather_%d" % w)
	for t in ["net", "draw", "ctl", "snd", "sky", "upd"]:
		g.set_tab = t
		g.open_settings()
		await shot("set_" + t)
	g.open_map()
	await shot("map")
	g.menus.open_profile()
	await shot("profile")
	g.close_dialog()
	g._save()
	print("SMOKE DONE ", n)
	quit()
