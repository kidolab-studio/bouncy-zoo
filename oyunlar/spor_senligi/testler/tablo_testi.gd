extends SceneTree
# Hayvan Spor Şenliği tablo ve hesap testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/spor_senligi/testler/tablo_testi.gd
# Denetler: ayarlar.gd problems() boş; her hayvanın verisi yüklenir; tribüne yeter hayvan (sporcu hariç, tekrarsız);
# uzun atlama hesabı: koşu hızı basılı tutunca artar, bırakınca JOG_SPEED'e iner ve altına düşmez; atlayış oranı hızla
# tekdüze artar, tam zamanında bırakmak uzatır; her hız ve zamanlamada iniş kum havuzunun içinde; havadaki yay tahtada
# başlar, inişte yere değer, hep yerin üstündedir; şerit tahtadan hemen öncedir; hiç bırakmayan ve hiç basılı tutmayan
# çocuk da tahtaya varır (her deneme biter).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Hesap := preload("res://oyunlar/spor_senligi/hesap.gd")

var _fails := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	for id in Settings.ANIMALS:
		var data := Settings.animal(id)
		_check(data != null and data.id == StringName(id) and data.voice != null, "hayvan verisi bozuk: %s" % id)
	for id in Settings.ANIMALS:
		var fans := Settings.spectators(id)
		var unique := {}
		for f in fans:
			unique[f] = true
		_check(fans.size() == Settings.SPECTATOR_SPOTS.size() and unique.size() == fans.size() and not fans.has(id),
			"tribün bozuk (%s): %s" % [id, fans])
	_long_jump()
	if _fails == 0:
		print("Tablo testi: hepsi tamam")
	else:
		print("Tablo testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _long_jump() -> void:
	# Koşu hızı
	var v := Settings.JOG_SPEED
	for k in 120:
		var next := Hesap.run_speed(v, true, 1.0 / 60.0)
		_check(next >= v and next <= Settings.MAX_SPEED, "basılı tutunca hız artmıyor / taşıyor")
		v = next
	_check(is_equal_approx(v, Settings.MAX_SPEED), "basılı tutunca en yüksek hıza varılmıyor")
	for k in 240:
		var next := Hesap.run_speed(v, false, 1.0 / 60.0)
		_check(next <= v and next >= Settings.JOG_SPEED, "bırakınca hız artıyor / koşu hızının altına düşüyor")
		v = next
	_check(is_equal_approx(v, Settings.JOG_SPEED), "bırakınca koşu hızına inilmiyor")
	_check(Hesap.run_speed(0.0, false, 0.016) == Settings.JOG_SPEED, "duran sporcu koşu hızıyla başlamıyor")
	# Atlayış oranı ve iniş yeri
	var last := -1.0
	for k in 101:
		var speed := lerpf(Settings.JOG_SPEED, Settings.MAX_SPEED, k / 100.0)
		for perfect in [false, true]:
			var r := Hesap.jump_ratio(speed, perfect)
			var land := Settings.BOARD_X + Hesap.jump_length(r)
			_check(r >= 0.0 and r <= 1.0, "oran 0..1 dışında: %.3f" % r)
			_check(land > Settings.SAND_START and land < Settings.SAND_END, "iniş kumun dışında: %.0f" % land)
		var plain := Hesap.jump_ratio(speed, false)
		_check(plain >= last, "oran hızla artmıyor")
		_check(Hesap.jump_ratio(speed, true) > plain, "tam zamanında bırakmak atlayışı uzatmıyor")
		last = plain
	# Havadaki yay
	for r in [0.0, 0.5, 1.0]:
		var start := Hesap.flight_point(r, 0.0)
		var end := Hesap.flight_point(r, 1.0)
		_check(start.is_equal_approx(Vector2(Settings.BOARD_X, Settings.GROUND_Y)), "yay tahtada başlamıyor")
		_check(is_equal_approx(end.y, Settings.GROUND_Y), "yay yerde bitmiyor")
		for k in 21:
			_check(Hesap.flight_point(r, k / 20.0).y <= Settings.GROUND_Y + 0.01, "sporcu yerin altına iniyor")
	# Şerit
	_check(Hesap.in_zone(Settings.BOARD_X - 1.0) and not Hesap.in_zone(Settings.BOARD_X - Settings.ZONE_LENGTH - 1.0)
		and not Hesap.in_zone(Settings.RUN_START_X), "şerit yanlış yerde")
	# Her deneme biter: hiç basılı tutmayan da tahtaya varır (en geç şu kadar sürede)
	for holding in [false, true]:
		var x := Settings.RUN_START_X
		var speed := Settings.JOG_SPEED
		var t := 0.0
		while x < Settings.BOARD_X and t < 10.0:
			speed = Hesap.run_speed(speed, holding, 1.0 / 60.0)
			x += speed / 60.0
			t += 1.0 / 60.0
		_check(x >= Settings.BOARD_X and t < 4.0, "sporcu tahtaya varmıyor ya da çok geç varıyor (%.1f sn)" % t)
