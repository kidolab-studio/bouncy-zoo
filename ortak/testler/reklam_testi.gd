extends SceneTree
# Reklam testi (başsız): autoload Reklam (ortak/reklam.gd) sahte modda ve SahneGecis'teki ara reklam.
# Denetler: etkin değilken reklam yok; Plus açıkken reklam yok (yüklenmez de); açılıştan sonraki ilk dakikalarda
# yok; oyundan menüye dönüşte perde kapalıyken çıkar, açıkken geri tuşu ve geçiş bekler, kapanınca menü açılır;
# hemen ardından ikinci dönüşte yok (aralık); ana sayfadan menüye ve menüden ana sayfaya geçişte yok; reklam
# yüklenemezse geçiş takılmaz; dokununca kapanır.
#   godot --headless --path . --fixed-fps 60 -s res://ortak/testler/reklam_testi.gd
# user:// .cfg kayıtları yedeklenir, sonunda geri yazılır.

const OyunListesi := preload("res://ana_menu/oyun_listesi.gd")
const ANA_MENU := "res://ana_menu/ana_menu.tscn"
const ANA_SAYFA := "res://ana_menu/ana_sayfa/ana_sayfa.tscn"

var hata := 0
var _yedek := {}
var reklam: Node
var gecis: Node
var premium: Node
var oyun := ""


func _initialize() -> void:
	_calis.call_deferred()


func _kontrol(kosul: bool, metin: String) -> void:
	print(("tamam: " if kosul else "HATA: ") + metin)
	if not kosul:
		hata += 1


func _calis() -> void:
	_kayitlari_yedekle()
	reklam = root.get_node("Reklam")
	gecis = root.get_node("SahneGecis")
	premium = root.get_node("Premium")
	oyun = OyunListesi.OYUNLAR.filter(func(o: Dictionary) -> bool: return not o.get("premium", false))[0]["sahne"]
	await _kareler(30)

	# Etkin değilken (bilgisayar, testler) hiçbir şey olmaz
	_kontrol(not reklam.etkin, "testte reklam varsayılan olarak etkin değil")
	var gosterildi: bool = await reklam.ara_reklam_goster()
	_kontrol(not reklam.gosterilebilir_mi() and not gosterildi, "etkin değilken reklam yok")

	# Plus açıkken (debug'da deneme_acik) etkin olsa da yüklenmez
	reklam.etkin = true
	premium.deneme_acik = true
	reklam.hazirla()
	await _kareler(40)
	_kontrol(not reklam._yuklu and not reklam.gosterilebilir_mi(), "Plus açıkken reklam yüklenmez")

	# Plus kapalı: yüklenir ama açılıştan sonraki ilk dakikalarda gösterilmez
	premium.deneme_acik = false
	premium.sahte_sifirla()
	premium.degisti.emit(false)
	await _kareler(40)
	_kontrol(reklam._yuklu, "Plus kapalıyken reklam önceden yüklendi")
	reklam._acilis_ms = Time.get_ticks_msec()
	_kontrol(not reklam.gosterilebilir_mi(), "açılıştan hemen sonra reklam yok")
	reklam._acilis_ms -= int((reklam.ILK_BEKLEME + 1.0) * 1000.0)
	_kontrol(reklam.gosterilebilir_mi(), "ilk bekleme bitince reklam gösterilebilir")

	# Plus alınınca yüklü reklam bırakılır
	premium.deneme_acik = true
	premium.degisti.emit(true)
	_kontrol(not reklam._yuklu and not reklam.gosterilebilir_mi(), "Plus açılınca reklam kalktı")
	premium.deneme_acik = false
	premium.degisti.emit(false)
	await _kareler(40)

	# Oyundan menüye dönüş: perde kapalıyken reklam, kapanınca menü
	gecis.sahne_degistir(oyun)
	_kontrol(await _sahne_bekle(oyun), "oyun açıldı")
	var once: int = reklam._gosterim_no
	gecis.ana_menuye_don()
	for i in 60:
		await process_frame
		if reklam._gosteriliyor:
			break
	_kontrol(reklam._gosteriliyor and reklam._gosterim_no == once + 1, "oyundan menüye dönüşte reklam çıktı")
	_kontrol(gecis._perde.modulate.a > 0.99 and current_scene.scene_file_path == oyun, "reklam perde kapalıyken, menü henüz yüklenmedi")
	_escape()
	await _kareler(20)
	_kontrol(reklam._gosteriliyor and current_scene.scene_file_path == oyun, "reklam açıkken Escape bir şey yapmadı")
	_kontrol(await _sahne_bekle(ANA_MENU), "reklam kendiliğinden kapanınca menü açıldı")
	_kontrol(not reklam._gosteriliyor and reklam._sahte_perde == null, "sahte reklam perdesi kalktı")

	# Hemen ikinci dönüş: aralık dolmadı, reklam yok
	await _kareler(40)
	once = reklam._gosterim_no
	gecis.sahne_degistir(oyun)
	await _sahne_bekle(oyun)
	gecis.ana_menuye_don()
	_kontrol(await _sahne_bekle(ANA_MENU, 120) and reklam._gosterim_no == once, "aralık dolmadan reklam yok, menü hemen açıldı")

	# Aralık doldu ama ana sayfa ↔ menü geçişlerinde reklam yok
	reklam._son_reklam_ms -= int((reklam.ARALIK + 1.0) * 1000.0)
	_kontrol(reklam.gosterilebilir_mi(), "aralık dolunca reklam yine gösterilebilir")
	gecis.ana_sayfaya_don()
	_kontrol(await _sahne_bekle(ANA_SAYFA, 120) and reklam._gosterim_no == once, "menüden ana sayfaya geçişte reklam yok")
	gecis.ana_menuye_don()
	_kontrol(await _sahne_bekle(ANA_MENU, 120) and reklam._gosterim_no == once, "ana sayfadan menüye geçişte reklam yok")

	# Dokununca kapanır
	gecis.sahne_degistir(oyun)
	await _sahne_bekle(oyun)
	gecis.ana_menuye_don()
	for i in 60:
		await process_frame
		if reklam._gosteriliyor:
			break
	_kontrol(reklam._gosteriliyor, "aralıktan sonra oyundan dönüşte yine reklam")
	await _kareler(10)
	_dokun(Vector2(640, 360))
	await _kareler(5)
	_kontrol(not reklam._gosteriliyor, "sahte reklam dokununca kapandı")
	_kontrol(await _sahne_bekle(ANA_MENU, 120), "dokunarak kapanınca menü açıldı")

	# Reklam yüklenemezse (internet yok) geçiş beklemez
	reklam._son_reklam_ms -= int((reklam.ARALIK + 1.0) * 1000.0)
	reklam.sahte_yukleme_basarili = false
	reklam._yuklu = false
	reklam.hazirla()
	await _kareler(40)
	_kontrol(not reklam._yuklu and not reklam.gosterilebilir_mi(), "yüklenemeyen reklam gösterilmez")
	once = reklam._gosterim_no
	gecis.sahne_degistir(oyun)
	await _sahne_bekle(oyun)
	gecis.ana_menuye_don()
	_kontrol(await _sahne_bekle(ANA_MENU, 120) and reklam._gosterim_no == once, "reklam yokken oyundan dönüş takılmadı")

	reklam.etkin = false
	reklam.sahte_yukleme_basarili = true
	premium.deneme_acik = true
	_kayitlari_geri_yaz()
	print("REKLAM TESTİ: " + ("BAŞARILI" if hata == 0 else "%d HATA" % hata))
	quit(1 if hata else 0)


# --- Yardımcılar ---

func _kareler(sayi: int) -> void:
	for i in sayi:
		await process_frame


func _sahne_bekle(yol: String, en_fazla := 600) -> bool:
	for i in en_fazla:
		await process_frame
		if current_scene and current_scene.scene_file_path == yol and not gecis.gecis_suruyor:
			return true
	return false


func _dokun(konum: Vector2) -> void:
	for basili in [true, false]:
		var olay := InputEventScreenTouch.new()
		olay.position = konum
		olay.pressed = basili
		root.push_input(olay, true)


func _escape() -> void:
	var tus := InputEventKey.new()
	tus.keycode = KEY_ESCAPE
	tus.pressed = true
	root.push_input(tus)


func _kayitlari_yedekle() -> void:
	var klasor := OS.get_user_data_dir()
	for dosya in DirAccess.get_files_at(klasor):
		if dosya.ends_with(".cfg"):
			_yedek[dosya] = FileAccess.get_file_as_bytes(klasor.path_join(dosya))


func _kayitlari_geri_yaz() -> void:
	var klasor := OS.get_user_data_dir()
	for dosya in DirAccess.get_files_at(klasor):
		if dosya.ends_with(".cfg") and not _yedek.has(dosya):
			DirAccess.remove_absolute(klasor.path_join(dosya))
	for dosya in _yedek:
		var f := FileAccess.open(klasor.path_join(dosya), FileAccess.WRITE)
		f.store_buffer(_yedek[dosya])
		f.close()
