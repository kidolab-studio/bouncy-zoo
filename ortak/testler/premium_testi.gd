extends SceneTree
# Premium testi (başsız): autoload Premium'un sahte satın alması (eklentisiz, debug), geri yükleme, deneme modu,
# Play'den gelen satın alma listelerinin işlenmesi (alındı, bekliyor, başka ürün, iade), fiyat ve kayıt dosyası.
#   godot --headless --path . --fixed-fps 60 -s res://ortak/testler/premium_testi.gd
# user://premium.cfg (ve .bak) yedeklenir, sonunda geri yazılır.

const DOSYALAR := ["user://premium.cfg", "user://premium.cfg.bak"]

var hata := 0
var _yedek := {}
var _sonuclar: Array[String] = []
var _degisimler: Array[bool] = []


func _initialize() -> void:
	_calis.call_deferred()


func _kontrol(kosul: bool, metin: String) -> void:
	print(("tamam: " if kosul else "HATA: ") + metin)
	if not kosul:
		hata += 1


func _bekle_sonuc() -> String:
	var once := _sonuclar.size()
	for i in 120:
		if _sonuclar.size() > once:
			break
		await process_frame
	return _sonuclar.back() if _sonuclar.size() > once else ""


func _kayittaki_durum() -> bool:
	var kayit := ConfigFile.new()
	return kayit.load("user://premium.cfg") == OK and bool(kayit.get_value("premium", "acik", false))


func _alim(urun: String, durum: int, onayli: bool = true) -> Dictionary:
	return {"product_ids": [urun], "purchase_state": durum, "is_acknowledged": onayli, "purchase_token": "t"}


func _calis() -> void:
	for yol in DOSYALAR:
		if FileAccess.file_exists(yol):
			_yedek[yol] = FileAccess.get_file_as_bytes(yol)
	var premium: Node = root.get_node("Premium")
	premium.sonuc.connect(func(tur: String) -> void: _sonuclar.append(tur))
	premium.degisti.connect(func(acik: bool) -> void: _degisimler.append(acik))

	premium.sahte_sifirla()
	_degisimler.clear()
	_kontrol(not premium.acik_mi(), "başlangıçta kapalı")
	_kontrol(premium.fiyat() == "", "fiyat bilinmiyor")

	premium.deneme_acik = true
	_kontrol(premium.acik_mi(), "deneme_acik debug derlemede paketi açar")
	premium.deneme_acik = false
	_kontrol(not premium.acik_mi(), "deneme_acik kapanınca paket kapalı")

	premium.geri_yukle()
	_kontrol(await _bekle_sonuc() == "bulunamadi", "satın alma yokken geri yükleme: bulunamadi")

	premium.satin_al()
	_kontrol(await _bekle_sonuc() == "satin_alindi", "sahte satın alma: satin_alindi")
	_kontrol(premium.acik_mi(), "satın alınca açık")
	_kontrol(_degisimler == [true], "degisti(true) bir kez yayıldı")
	_kontrol(_kayittaki_durum(), "premium.cfg'ye açık yazıldı")

	premium.geri_yukle()
	_kontrol(await _bekle_sonuc() == "geri_yuklendi", "satın alınmışken geri yükleme: geri_yuklendi")

	# Play listeleri
	_kontrol(premium._satin_almalari_isle([_alim("baska_urun", 1)], false) == 0, "başka ürün sayılmaz")
	_kontrol(premium.acik_mi(), "kısmi listede başka ürün paketi kapatmaz")
	_kontrol(premium._satin_almalari_isle([], true) == 0 and not premium.acik_mi(), "tam liste boş: iade, kapandı")
	_kontrol(not _kayittaki_durum(), "iade kayda yazıldı")
	_kontrol(premium._satin_almalari_isle([_alim("premium_unlock", 2)], false) == 2, "bekleyen satın alma")
	_kontrol(not premium.acik_mi(), "bekleyen satın alma paketi açmaz")
	_kontrol(premium._satin_almalari_isle([_alim("premium_unlock", 1, false)], true) == 1, "alındı (onaysız)")
	_kontrol(premium.acik_mi() and _kayittaki_durum(), "alınınca açık ve kayıtta")
	_kontrol(premium._kayittan_oku(), "kayıttan okunuyor")

	_sonuclar.clear()
	premium._satin_alma_guncellendi({"response_code": 1, "debug_message": ""})
	_kontrol(_sonuclar == ["iptal"], "kullanıcı vazgeçti: iptal")
	premium._satin_alma_guncellendi({"response_code": 6, "debug_message": ""})
	_kontrol(_sonuclar.back() == "hata", "Play hatası: hata")
	premium._satin_alma_guncellendi({"response_code": 0, "purchases": [_alim("premium_unlock", 2)]})
	_kontrol(_sonuclar.back() == "bekliyor", "güncelleme bekliyor")

	premium._urun_geldi({"response_code": 0, "product_details": [{"product_id": "premium_unlock",
			"one_time_purchase_offer_details_list": [{"formatted_price": "₺99,99"}]}]})
	_kontrol(premium.fiyat() == "₺99,99", "fiyat ürün ayrıntısından alındı")

	premium.sahte_sifirla()
	_kontrol(not premium.acik_mi(), "sahte_sifirla kapatır")

	# Kayıtları geri yaz
	for yol in DOSYALAR:
		if _yedek.has(yol):
			var dosya := FileAccess.open(yol, FileAccess.WRITE)
			dosya.store_buffer(_yedek[yol])
			dosya.close()
		elif FileAccess.file_exists(yol):
			DirAccess.remove_absolute(yol)
	print("PREMIUM TESTİ: %s" % ("BAŞARILI" if hata == 0 else "%d HATA" % hata))
	quit(1 if hata else 0)
