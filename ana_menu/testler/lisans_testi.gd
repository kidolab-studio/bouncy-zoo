extends SceneTree
# Ebeveyn paneli ve Lisanslar sayfaları testi. Proje kökünden:
#   godot --headless --fixed-fps 60 --path . -s res://ana_menu/testler/lisans_testi.gd
# Pencereli çalıştırılıp sonuna "-- <klasör>" eklenirse ekran görüntüleri de kaydeder.
# Panel ana sayfadaki ebeveyn düğmesinin arkasındadır (ebeveyn kapısı: yazılı işlem sorusu).
# Denetler: yanlış cevapta panel açılmaz, doğru cevapta açılır; panel açıkken ana sayfa dokunma almaz; Lisanslar
# kartı: Godot lisansı, bileşen listesi, OFL ve ses kaynakları, kaydırma, "tam lisans metinleri"; Escape alt sayfayı
# kapatıp panele döner; Gizlilik, İlerleme ve Plus kartları kendi sayfalarını açar, geri düğmesi panele döner;
# panelde Escape ana sayfaya döner, uygulamadan çıkmaz.
# Hata varsa çıkış kodu 1. user:// kayıtlarına dokunmaz.

const ANA_SAYFA := "res://ana_menu/ana_sayfa/ana_sayfa.tscn"
const Metinler := preload("res://ana_menu/lisans_metinleri.gd")

var failures := 0
var menu: Control              # ana sayfa
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else ""
	change_scene_to_file(ANA_SAYFA)
	for i in 600:
		await process_frame
		if current_scene and current_scene.scene_file_path == ANA_SAYFA and not root.get_node("SahneGecis").gecis_suruyor:
			break
	menu = current_scene
	await _frames(60)
	var merkez: Vector2 = menu._ebeveyn_dugmesi.get_global_rect().get_center()
	await _shot("l0_ana_sayfa")

	# Yanlış cevap: açılmaz, yeni soru gelir
	_tap(merkez)
	await _frames(30)
	var kapi: Control = menu._ust_ekran
	_expect(kapi != null and menu._panel == null, "ebeveyn düğmesi önce kapıyı açtı")
	if kapi == null:
		_bitir()
		return
	var ilk: int = kapi.cevap
	for rakam in str(ilk + 1):
		kapi.tusa_bas(rakam)
	kapi.tusa_bas("tamam")
	await _frames(40)
	_expect(menu._panel == null, "yanlış cevap paneli açmadı")

	# Doğru cevap: panel açılır
	await _kapiyi_gec(kapi)
	var panel: Control = menu._panel
	_expect(panel != null, "doğru cevapla ebeveyn paneli açıldı")
	if panel == null:
		_bitir()
		return
	await _shot("l1_panel")

	# Panel açıkken ana sayfa dokunma almaz (Oyna'nın olduğu yere dokunmak menüyü açmaz)
	_tap(menu._oyna.get_global_rect().get_center())
	await _frames(30)
	_expect(current_scene == menu and not menu._secildi, "panel açıkken Oyna dokunma almadı")

	# Lisanslar kartı
	var ekran: Control = await _kart_ac(panel, "lisanslar")
	_expect(ekran != null and ekran.sayfa == "lisanslar", "Lisanslar kartı Lisanslar sayfasını açtı")
	if ekran == null:
		_bitir()
		return
	await _shot("l3_lisanslar")

	var yazi := _butun_yazi(ekran)
	_expect("Godot Engine contributors" in yazi, "Godot lisans metni var")
	_expect("Permission is hereby granted" in yazi, "MIT izin metni var")
	_expect("FreeType" in yazi, "üçüncü taraf bileşen listesi var (FreeType)")
	_expect("SIL OPEN FONT LICENSE" in yazi and "Nunito Project Authors" in yazi, "yazı tipi lisansı (OFL) var")
	_expect("Kenney" in yazi and "opengameart.org" in yazi, "ses kaynakları var")

	# Ekran açıkken ana sayfa dokunma almaz (Oyna'nın olduğu yere dokunmak menüyü açmaz)
	_tap(menu._oyna.get_global_rect().get_center())
	await _frames(30)
	_expect(current_scene == menu and not menu._secildi, "Lisanslar açıkken Oyna dokunma almadı")

	# Kaydırma
	_touch(Vector2(360, 1000), true)
	await process_frame
	for i in range(1, 11):
		var ev := InputEventScreenDrag.new()
		ev.position = Vector2(360, 1000 - i * 60)
		root.push_input(ev, true)
		await process_frame
	_touch(Vector2(360, 400), false)
	await _frames(30)
	_expect(ekran._konum > 400.0, "liste parmakla kaydı (%.0f)" % ekran._konum)
	_expect(ekran._en_fazla() > 2000.0, "içerik ekrandan uzun (%.0f)" % ekran._en_fazla())
	await _shot("l4_kaydi")

	# En alta in, "tam lisans metinleri" düğmesine dokun
	ekran._hiz = 0.0
	ekran._konum = ekran._en_fazla()
	await _frames(5)
	await _shot("l5_alt")
	var once: int = ekran._icerik.get_child_count()
	var uzunluk: float = ekran._en_fazla()
	_tap(ekran._tam_metin_dugmesi.get_global_rect().get_center())
	await _frames(20)
	_expect(ekran._icerik.get_child_count() > once + 6, "tam lisans metinleri eklendi (%d → %d)" % [once, ekran._icerik.get_child_count()])
	_expect(ekran._en_fazla() > uzunluk + 2000.0, "içerik uzadı (%.0f → %.0f)" % [uzunluk, ekran._en_fazla()])
	_expect("Apache License" in _butun_yazi(ekran), "Apache lisans metni var")
	await _shot("l6_tam_metin")

	# Escape alt sayfayı kapatır, panele döner
	_escape()
	await _frames(40)
	_expect(panel.alt_ekran == null and menu._panel == panel and current_scene == menu, "Escape Lisanslar'ı kapattı, panel duruyor")

	# Gizlilik kartı: özet ve politika adresi; geri düğmesi panele döner
	ekran = await _kart_ac(panel, "gizlilik")
	_expect(ekran != null and ekran.sayfa == "gizlilik", "Gizlilik kartı Gizlilik sayfasını açtı")
	if ekran:
		var gizlilik := _butun_yazi(ekran)
		_expect(Metinler.GIZLILIK_ADRESI in gizlilik and "Google Play" in gizlilik, "gizlilik özeti ve adresi var")
		await _shot("l7_gizlilik")
		_tap(ekran._geri.get_global_rect().get_center())
		await _frames(40)
		_expect(panel.alt_ekran == null and menu._panel == panel, "geri düğmesi Gizlilik'ten panele döndü")

	# İlerleme kartı
	ekran = await _kart_ac(panel, "ilerleme")
	_expect(ekran != null and ekran.sayfa == "ilerleme", "İlerleme kartı sıfırlama sayfasını açtı")
	await _shot("l8_ilerleme")
	_escape()
	await _frames(40)
	_expect(panel.alt_ekran == null, "Escape İlerleme sayfasını kapattı")

	# Plus kartı: kapı yeniden sorulmadan Plus ekranı
	ekran = await _kart_ac(panel, "plus")
	_expect(ekran != null and ekran.get_script().resource_path == "res://ana_menu/plus_ekrani.gd", "Plus kartı Plus ekranını açtı")
	_escape()
	await _frames(40)
	_expect(panel.alt_ekran == null and menu._panel == panel, "Escape Plus ekranını kapattı, panel duruyor")

	# Panelde Escape ana sayfaya döner, uygulamadan çıkmaz
	_escape()
	await _frames(40)
	_expect(menu._panel == null and menu._ust_ekran == null and current_scene == menu, "Escape paneli kapattı, ana sayfa duruyor")
	_expect(not root.get_node("SahneGecis").geri_yakalayici.is_valid(), "geri yakalayıcı boşaltıldı")

	# Kapandıktan sonra ana sayfa yine çalışır (ses düğmesi)
	var ses := root.get_node("SesYoneticisi")
	var mod: int = ses.mod
	_tap(menu._ses_dugmesi.get_global_rect().get_center())
	await _frames(10)
	_expect(ses.mod != mod, "kapandıktan sonra ana sayfa dokunma alıyor")
	ses.mod = mod
	ses._uygula()
	ses._kaydet()
	_bitir()


# Paneldeki karta dokunur, açılan alt sayfayı döndürür
func _kart_ac(panel: Control, kimlik: String) -> Control:
	_tap(panel._kartlar[kimlik].get_global_rect().get_center())
	await _frames(30)
	return panel.alt_ekran


func _escape() -> void:
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)


func _kapiyi_gec(kapi: Control) -> void:
	for rakam in str(kapi.cevap):
		kapi.tusa_bas(rakam)
	kapi.tusa_bas("tamam")
	await _frames(40)


func _bitir() -> void:
	print("SONUÇ: ", "hepsi geçti" if failures == 0 else "%d hata" % failures)
	quit(1 if failures > 0 else 0)


func _butun_yazi(ekran: Control) -> String:
	var parcalar := PackedStringArray()
	for cocuk in ekran._icerik.get_children():
		if cocuk is Label:
			parcalar.append(cocuk.text)
	return "\n".join(parcalar)


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	_touch(pos, false)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(ad: String) -> void:
	if out == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(ad + ".png"))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("HATA: " + message)
