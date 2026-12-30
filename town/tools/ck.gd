extends SceneTree
func _init() -> void:
	for f in ["goods","saga","ui","game","test"]:
		var s: GDScript = load("res://%s.gd" % f)
		print("CK ", f, " ", s != null and s.can_instantiate())
	quit()
