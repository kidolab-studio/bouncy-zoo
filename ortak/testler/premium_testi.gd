extends SceneTree
# Premium testi (başsız): autoload Premium'un sahte satın alması (eklentisiz, debug), geri yükleme, deneme modu,
# Play'den gelen satın alma listelerinin işlenmesi (alındı, bekliyor, başka ürün, iade), fiyat ve kayıt dosyası.
# Menü akışı: premium kartlar kilitli ve her sekmede en altta; kilitli kart oyunu açmaz, ebeveyn kapısını açar;
# üst çubuktaki Plus düğmesi de kapıyı açar ve satın alınca gizlenir;
# kapı geçilince Plus ekranı; sahte satın alma kartları açar; açılan kart oyunu başlatır.
#   godot --headless --path . --fixed-fps 60 -s res://ortak/testler/premium_testi.gd
# user://premium.cfg ve user://ana_menu.cfg (ve .bak'ları) yedeklenir, sonunda geri yazılır.

const DOSYALAR := ["user://premium.cfg", "user://premium.cfg.bak", "user://ana_menu.cfg", "user://ana_menu.cfg.bak"]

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


# Kartı ekrana kaydırıp ortasına dokunur
func _karta_dokun(menu: Node, kart: Control) -> void:
	menu._hiz = 0.0
	menu._konum = clampf(kart.position.y - 20.0, 0.0, menu._en_fazla)
	menu._icerik.position.y = -menu._konum
	await _kareler(5)
	await _dokun(kart.get_global_rect().get_center())


# Premium kartlar görünen sırada ücretsizlerden sonra mı
func _premium_en_altta(menu: Node) -> bool:
	var premium_goruldu := false
	for kart: Control in menu._gorunen:
		if kart.oyun.get("premium", false):
			premium_goruldu = true
		elif premium_goruldu:
			return false
	return premium_goruldu


# Plus başlığı görünür, ilk premium kartın hemen üstünde ve son ücretsiz kartın altında mı
func _plus_basligi_ustte(menu: Node) -> bool:
	var baslik: Control = menu._plus_basligi
	if not baslik.visible:
		return false
	var ust := 0.0
	for kart: Control in menu._gorunen:
		if not kart.oyun.get("premium", false):
			ust = maxf(ust, kart.position.y + kart.size.y)
		else:
			return baslik.position.y >= ust and baslik.position.y + baslik.size.y <= kart.position.y
	return false


func _menu_akisi(premium: Node) -> void:
	premium.deneme_acik = false
	premium.sahte_sifirla()
	change_scene_to_file("res://ana_menu/ana_menu.tscn")
	await _kareler(150)
	var menu: Node = current_scene
	var kart: Control = null
	for k: Control in menu._kartlar:
		if k.oyun.get("premium", false):
			kart = k
			break
	_kontrol(kart != null and kart.kilitli and kart._kilit.visible, "premium kart kilitli, kilit rozeti görünür")
	_kontrol(kart._yeni == null or not kart._yeni.visible, "kilitli kartta Yeni rozeti yok")
	_kontrol(_premium_en_altta(menu), "Hepsi sekmesinde premium kartlar en altta")
	_kontrol(_plus_basligi_ustte(menu), "Hepsi sekmesinde Plus başlığı kilitli kartların üstünde")
	_kontrol(kart._gorsel.material != null, "kilitli kartın görseli soluk")
	menu._sekme_sec(kart.oyun["kategori"])
	await _kareler(30)
	_kontrol(_premium_en_altta(menu), "%s sekmesinde premium kartlar en altta" % kart.oyun["kategori"])
	_kontrol(_plus_basligi_ustte(menu), "%s sekmesinde Plus başlığı kilitli kartların üstünde" % kart.oyun["kategori"])
	menu._sekme_sec("hepsi")
	await _kareler(30)

	# Kapıyı geçmeden kapat: menü yeniden dokunma alır
	await _karta_dokun(menu, kart)
	await _kareler(30)
	_kontrol(current_scene == menu and not menu._secildi, "kilitli kart oyunu açmadı")
	var kapi: Control = menu._ust_ekran
	_kontrol(kapi != null and kapi.get_script().resource_path.ends_with("ebeveyn_kapisi.gd"), "ebeveyn kapısı açıldı")
	await _dokun(kapi._kapat.get_global_rect().get_center())
	await _kareler(30)
	_kontrol(menu._ust_ekran == null and not premium.acik_mi(), "kapı geçilmeden kapandı, paket kapalı")

	# Üst çubuktaki Plus düğmesi: görünür, dokununca da ebeveyn kapısı açılır (Plus ekranı doğrudan açılmaz)
	var plus_dugmesi: Control = menu._plus_dugmesi
	_kontrol(plus_dugmesi != null and plus_dugmesi.visible, "Plus düğmesi üst çubukta görünür")
	await _dokun(plus_dugmesi.get_global_rect().get_center())
	await _kareler(30)
	kapi = menu._ust_ekran
	_kontrol(kapi != null and kapi.get_script().resource_path.ends_with("ebeveyn_kapisi.gd"), "Plus düğmesi ebeveyn kapısını açtı")
	await _dokun(kapi._kapat.get_global_rect().get_center())
	await _kareler(30)

	# Kapıyı geç, Plus ekranında satın al
	await _karta_dokun(menu, kart)
	await _kareler(30)
	kapi = menu._ust_ekran
	for rakam in str(kapi.cevap):
		kapi.tusa_bas(rakam)
	kapi.tusa_bas("tamam")
	await _kareler(40)
	var plus: Control = menu._ust_ekran
	_kontrol(plus != null and plus.get_script().resource_path == "res://ana_menu/plus_ekrani.gd", "kapı geçilince Plus ekranı açıldı")
	_kontrol(plus._al.visible and plus._geri_yukle.visible, "Satın al ve Geri yükle düğmeleri görünür")
	_sonuclar.clear()
	await _dokun(plus._al.get_global_rect().get_center())
	_kontrol(await _bekle_sonuc() == "satin_alindi", "Plus ekranından sahte satın alma")
	await _kareler(5)
	_kontrol(premium.acik_mi() and not kart.kilitli and not kart._kilit.visible, "satın alınca kart açıldı")
	_kontrol(not menu._plus_basligi.visible and kart._gorsel.material == null, "satın alınca Plus başlığı ve soluk görsel kalktı")
	_kontrol(not plus._al.visible and not plus._durum.text.is_empty(), "Plus ekranı teşekkür ediyor, düğme gizli")
	_kontrol(not plus_dugmesi.visible, "satın alınca üst çubuktaki Plus düğmesi gizlendi")
	await _dokun(plus._geri.get_global_rect().get_center())
	await _kareler(30)
	_kontrol(menu._ust_ekran == null, "Plus ekranı kapandı")

	await _karta_dokun(menu, kart)
	await _kareler(2)
	_kontrol(menu._secildi, "açılan premium kart oyunu başlatıyor")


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

	premium.deneme_acik = false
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

	await _menu_akisi(premium)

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
