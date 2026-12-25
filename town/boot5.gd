extends Node
# أول شي يشتغل: يركب آخر تحديث نزل، وإذا التحديث خربان يرجع للي قبله وحده.
# هذا الملف ما يتغير بالتحديثات، يبقى مثل ما هو بالتطبيق.

const NOW := "user://live/now.zip"
const OLD := "user://live/old.zip"
const TRY := "user://live/try"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://live")
	var back: String = ""
	if FileAccess.file_exists(TRY):
		var k: int = int(FileAccess.get_file_as_string(TRY))
		if k >= 2:
			# مرتين ما وصلت للعبة: التحديث خربان
			DirAccess.remove_absolute(NOW)
			if FileAccess.file_exists(OLD):
				DirAccess.rename_absolute(OLD, NOW)
			DirAccess.remove_absolute(TRY)
			back = "1"
		else:
			_mark(k + 1)
	if FileAccess.file_exists(NOW):
		# التطبيق انتبدل بنسخة أجدد: تحديثاتها القديمة ما تنفع
		var app: String = str(ProjectSettings.get_setting("application/config/version", ""))
		var f := FileAccess.open("user://live/app", FileAccess.READ)
		if f != null and f.get_as_text() == app:
			if not FileAccess.file_exists(TRY):
				_mark(1)
			ProjectSettings.load_resource_pack(NOW, true)
		else:
			for p in [NOW, OLD, TRY]:
				DirAccess.remove_absolute(p)
	else:
		DirAccess.remove_absolute(TRY)
	if back != "":
		Engine.set_meta("live_back", true)
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")


func _mark(k: int) -> void:
	var f := FileAccess.open(TRY, FileAccess.WRITE)
	if f != null:
		f.store_string(str(k))
