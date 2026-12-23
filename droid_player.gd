extends Node
# مشغل واحد لكل الصيغ: مشغل گودو للـ mp3/ogg/wav، ومشغل الأندرويد للباقي (m4a وغيرها)

signal finished

var gd: AudioStreamPlayer
var j: Variant = null
var volume_db: float = -60.0
var playing: bool = false
var held: bool = false
var t: float = 0.0


static func ok() -> bool:
	return OS.get_name() == "Android" and Engine.has_singleton("JavaClassWrapper")


# مكتوم مثل صوت من ورا جامة السيارة
var dull: bool = false
var eq: Variant = null
var eq_bad: bool = false


func _init() -> void:
	gd = AudioStreamPlayer.new()
	gd.bus = "cars"
	gd.finished.connect(func() -> void:
		playing = false
		finished.emit())
	add_child(gd)


# مشغل جاهز من الأندرويد، أو null إذا ما يعرف الملف
static func make(path: String) -> Variant:
	if not ok():
		return null
	var w: Object = Engine.get_singleton("JavaClassWrapper")
	var c: Variant = w.wrap("android.media.MediaPlayer")
	if c == null:
		return null
	var m: Variant = c.MediaPlayer()
	if m == null:
		return null
	w.get_exception()
	m.setDataSource(ProjectSettings.globalize_path(path))
	if w.get_exception() == null:
		m.prepare()
		if w.get_exception() == null:
			return m
	m.release()
	return null


# عنوان الأغنية والمغني من جوّه الملف
static func tag(path: String) -> String:
	if not ok():
		return ""
	var w: Object = Engine.get_singleton("JavaClassWrapper")
	var c: Variant = w.wrap("android.media.MediaMetadataRetriever")
	if c == null:
		return ""
	var m: Variant = c.MediaMetadataRetriever()
	if m == null:
		return ""
	w.get_exception()
	m.setDataSource(ProjectSettings.globalize_path(path))
	if w.get_exception() != null:
		return ""
	var a: Variant = m.extractMetadata(7)
	var b: Variant = m.extractMetadata(2)
	m.release()
	var s: String = "" if a == null else str(a).strip_edges()
	return s if b == null or s == "" else s + "، " + str(b).strip_edges()


func open(path: String, st: AudioStream) -> bool:
	stop()
	if st != null:
		gd.stream = st
		return true
	gd.stream = null
	j = make(path)
	return j != null


func length() -> float:
	if j != null:
		return float(j.getDuration()) / 1000.0
	return gd.stream.get_length() if gd.stream != null else 0.0


func play(at: float = 0.0) -> void:
	playing = true
	t = 0.0
	if j == null:
		gd.volume_db = volume_db
		gd.play(at)
		return
	_vol()
	if at > 0.0:
		j.seekTo(int(at * 1000.0))
	j.start()


func stop() -> void:
	playing = false
	held = false
	gd.stop()
	_eq_off()
	if j != null:
		j.release()
		j = null


func seek(at: float) -> void:
	if j == null:
		gd.seek(at)
	else:
		j.seekTo(int(at * 1000.0))


func get_playback_position() -> float:
	return gd.get_playback_position() if j == null else float(j.getCurrentPosition()) / 1000.0


func _eq_off() -> void:
	if eq != null:
		eq.release()
		eq = null


# يمر على فلتر اللعبة. وملفات مشغل الأندرويد نكتمها بمعادل الجهاز، وإذا ما موجود يبقى التنصيص بس
func set_dull(d: bool, bus: String) -> void:
	if gd.bus != bus:
		gd.bus = bus
	if j == null or eq_bad or (d == dull and (eq != null or not d)):
		dull = d
		return
	dull = d
	var w: Object = Engine.get_singleton("JavaClassWrapper")
	w.get_exception()
	if eq == null:
		var c: Variant = w.wrap("android.media.audiofx.Equalizer")
		if c != null:
			eq = c.Equalizer(0, j.getAudioSessionId())
		if w.get_exception() != null or eq == null:
			eq = null
			eq_bad = true
			return
	if d:
		var n: int = eq.getNumberOfBands()
		for i in n:
			# الترددات العالية تنزل للآخر، والبيز يبقى
			if int(eq.getCenterFreq(i)) > 500000:
				eq.setBandLevel(i, -1500)
	eq.setEnabled(d)
	if w.get_exception() != null:
		_eq_off()
		eq_bad = true


# صوت الأندرويد ما يمر على خلاط اللعبة، فنحسب مستوى الموسيقى والصوت العام بيدنا
func _vol() -> void:
	var b: int = AudioServer.get_bus_index(gd.bus)
	var a: float = db_to_linear(volume_db)
	while b > 0:
		a *= 0.0 if AudioServer.is_bus_mute(b) else db_to_linear(AudioServer.get_bus_volume_db(b))
		b = AudioServer.get_bus_index(AudioServer.get_bus_send(b))
	a *= 0.0 if AudioServer.is_bus_mute(0) else db_to_linear(AudioServer.get_bus_volume_db(0))
	a = clampf(a, 0.0, 1.0)
	j.setVolume(a, a)


func _process(dt: float) -> void:
	if j == null:
		gd.volume_db = volume_db
		return
	if not playing or held:
		return
	t += dt
	if t > 0.1:
		t = 0.0
		_vol()
		if not j.isPlaying():
			playing = false
			finished.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and j != null and playing and not held:
		held = true
		j.pause()
	elif what == NOTIFICATION_APPLICATION_RESUMED and held:
		held = false
		if j != null:
			j.start()
	elif what == NOTIFICATION_PREDELETE and j != null:
		if eq != null:
			eq.release()
			eq = null
		j.release()
		j = null
