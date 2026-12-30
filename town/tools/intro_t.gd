extends SceneTree
# يصور الشعار باللعبة الحقيقية: كل نص ثانية، وبعده التحميل والواجهة
func _init() -> void:
	var g: Node = load("res://game.gd").new()
	root.add_child(g)
	DirAccess.make_dir_absolute("res://shots")
	for i in 420:
		await process_frame
		if i % 40 == 20:
			root.get_texture().get_image().save_jpg("res://shots/in_%03d.jpg" % i)
			print("AT ", i, " ", g.intro_n != null, " ", g.intro_n.get_child(0).get_child(0).get_child(0).stream_position if g.intro_n != null else -1.0)
	quit()
