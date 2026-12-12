extends SceneTree
# Ebeveyn kapısı testi (başsız): sayıların yazıyla okunuşu (TR / EN), soru üretimi, yanlış cevapta yeni soru,
# doğru cevapla geçme, kapat düğmesi, geri tuşu (SahneGecis.geri_yakalayici), klavye ve açıkken dokunmaların
# alttaki ekrana gitmemesi.
#   godot --headless --path . --fixed-fps 60 -s res://ortak/testler/ebeveyn_kapisi_testi.gd
#   (İngilizce için sonuna: --language en)

const YOL := "res://ortak/ebeveyn_kapisi/ebeveyn_kapisi.gd"

var hata := 0
var _gecildi := 0
var _kapandi := 0


func _initialize() -> void:
	_calis.call_deferred()


func _kontrol(kosul: bool, metin: String) -> void:
	print(("tamam: " if kosul else "HATA: ") + metin)
	if not kosul:
		hata += 1


func _kareler(n: int) -> void:
	for i in n:
		await process_frame


func _dokun(nokta: Vector2) -> void:
	for basili in [true, false]:
		var olay := InputEventScreenTouch.new()
		olay.position = nokta
		olay.pressed = basili
		root.push_input(olay, true)
		await process_frame


func _tusa_dokun(kapi: Control, deger: String) -> void:
	for tus: Control in kapi._tuslar:
		if kapi._tuslar[tus] == deger:
			await _dokun(tus.get_global_rect().get_center())
			return


func _yaz(kapi: Control, sayi: String) -> void:
	for rakam in sayi:
		await _tusa_dokun(kapi, rakam)


func _ac(betik: Script) -> Control:
	var kapi: Control = betik.ac(root)
	kapi.gecildi.connect(func() -> void: _gecildi += 1)
	kapi.kapandi.connect(func() -> void: _kapandi += 1)
	await _kareler(30)
	return kapi


func _calis() -> void:
	var betik: Script = load(YOL)
	var turkce := TranslationServer.get_locale().begins_with("tr")
	print("dil: ", TranslationServer.get_locale())

	# Yazıyla okunuş
	_kontrol(betik.yaziyla(72, true) == "yetmiş iki", "TR 72: yetmiş iki")
	_kontrol(betik.yaziyla(15, true) == "on beş", "TR 15: on beş")
	_kontrol(betik.yaziyla(40, true) == "kırk", "TR 40: kırk")
	_kontrol(betik.yaziyla(72, false) == "seventy-two", "EN 72: seventy-two")
	_kontrol(betik.yaziyla(15, false) == "fifteen", "EN 15: fifteen")
	_kontrol(betik.yaziyla(40, false) == "forty", "EN 40: forty")
	_kontrol(betik.yaziyla(7, false) == "seven", "EN 7: seven")

	# Alttaki ekran: açıkken dokunma almamalı
	var alt := Node.new()
	var sayac := GDScript.new()
	sayac.source_code = "extends Node\nvar sayi := 0\nfunc _input(e):\n\tif e is InputEventScreenTouch: sayi += 1\n"
	sayac.reload()
	alt.set_script(sayac)
	root.add_child(alt)

	var gecis: Node = root.get_node("SahneGecis")
	var onceki_geri := func() -> void: pass
	gecis.geri_yakalayici = onceki_geri
	var kapi := await _ac(betik)
	_kontrol(gecis.geri_yakalayici == Callable(kapi, "kapat"), "geri tuşu kapıya bağlandı")

	# Soru üretimi
	var cevaplar := {}
	for i in 300:
		kapi.yeni_soru()
		var soru: String = kapi._soru.text
		cevaplar[kapi.cevap] = true
		if kapi.cevap < 10 or kapi.cevap > 99 or soru.is_empty() or "%" in soru or soru[0] != soru[0].to_upper():
			_kontrol(false, "geçersiz soru: %s = %d" % [soru, kapi.cevap])
			break
	_kontrol(cevaplar.size() > 30, "sorular çeşitli (%d farklı cevap)" % cevaplar.size())
	var soru_metni: String = kapi._soru.text
	if turkce:
		_kontrol(" kaç?" in soru_metni and (" eksi " in soru_metni or " artı " in soru_metni), "TR soru: " + soru_metni)
	else:
		_kontrol(soru_metni.begins_with("What is "), "EN soru: " + soru_metni)

	# Yanlış cevap
	var ilk_cevap: int = kapi.cevap
	await _yaz(kapi, str(ilk_cevap + 1))
	_kontrol(kapi.yazilan == str(ilk_cevap + 1), "dokunarak yazıldı: " + kapi.yazilan)
	await _tusa_dokun(kapi, "sil")
	_kontrol(kapi.yazilan == str(ilk_cevap + 1).left(-1), "sil son rakamı sildi")
	await _yaz(kapi, str(ilk_cevap + 1).right(1))
	await _tusa_dokun(kapi, "tamam")
	await _kareler(10)
	_kontrol(_gecildi == 0 and is_instance_valid(kapi), "yanlış cevap kapıyı geçmedi")
	_kontrol(kapi.yazilan == "" and not kapi._uyari.text.is_empty(), "yanlışta kutu boşaldı, uyarı çıktı")
	_kontrol(alt.sayi == 0, "kapı açıkken dokunmalar alttaki ekrana gitmedi")

	# Klavye
	var tus := InputEventKey.new()
	tus.keycode = KEY_4
	tus.pressed = true
	root.push_input(tus, true)
	await _kareler(2)
	_kontrol(kapi.yazilan == "4", "klavyeyle rakam yazıldı")
	await _tusa_dokun(kapi, "sil")

	# Doğru cevap
	await _yaz(kapi, str(kapi.cevap))
	await _tusa_dokun(kapi, "tamam")
	await _kareler(30)
	_kontrol(_gecildi == 1 and _kapandi == 1, "doğru cevap: gecildi ve kapandi yayıldı")
	_kontrol(not is_instance_valid(kapi), "kapı kapandı")
	_kontrol(gecis.geri_yakalayici == onceki_geri, "önceki geri yakalayıcı geri geldi")

	# Kapat düğmesi
	kapi = await _ac(betik)
	await _dokun(kapi._kapat.get_global_rect().get_center())
	await _kareler(30)
	_kontrol(_gecildi == 1 and _kapandi == 2 and not is_instance_valid(kapi), "kapat düğmesi geçmeden kapattı")

	# Geri tuşu (Android geri / Escape → SahneGecis.geri_yakalayici)
	kapi = await _ac(betik)
	gecis.geri_yakalayici.call()
	await _kareler(30)
	_kontrol(_gecildi == 1 and _kapandi == 3 and not is_instance_valid(kapi), "geri tuşu geçmeden kapattı")

	alt.sayi = 0
	await _dokun(Vector2(100, 100))
	_kontrol(alt.sayi == 2, "kapı kapanınca dokunmalar yine alttaki ekrana gidiyor")

	alt.queue_free()
	await process_frame
	print("EBEVEYN KAPISI TESTİ: %s" % ("BAŞARILI" if hata == 0 else "%d HATA" % hata))
	quit(1 if hata else 0)
