extends SceneTree
# Ana sayfa testi. Proje kökünden:
#   godot --headless --fixed-fps 60 --path . -s res://ana_menu/testler/ana_sayfa_testi.gd
# Pencereli çalıştırılıp sonuna "-- <klasör>" eklenirse ekran görüntüleri de kaydeder.
# Denetler: başlangıç sahnesi ana sayfa; ebeveyn düğmesi işlem sorusunu açar, kapı açıkken Oyna çalışmaz, kapı
# geçilince ebeveyn paneli açılır, Escape onu kapatır; ses düğmesi çalışır; Oyna oyun menüsünü açar; menüdeki ev
# düğmesi tek dokunuşta çıkmaz, çift dokunuşta ana sayfaya döner; menüde Escape ana sayfaya döner. Trambolin:
# zıplayan hayvana dokununca yükseğe zıplar ve sesini çıkarır, bekleyen hoplar, bir süre sonra yer değiştirirler.
# Hata varsa çıkış kodu 1. Ses ayarını eski haline getirir.

const ANA_SAYFA := "res://ana_menu/ana_sayfa/ana_sayfa.tscn"
const MENU := "res://ana_menu/ana_menu.tscn"

var failures := 0
var out := ""
var gecis: Node
var sesler: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else ""
	gecis = root.get_node("SahneGecis")
	_expect(ProjectSettings.get_setting("application/run/main_scene") == ANA_SAYFA, "başlangıç sahnesi ana sayfa")
	change_scene_to_file(ANA_SAYFA)
	await _sahne_bekle(ANA_SAYFA)
	await _frames(60)
	var sayfa: Control = current_scene
	await _shot("s0_ana_sayfa")
	await _trambolin(sayfa)

	# Ebeveyn düğmesi: işlem sorusu açılır; açıkken Oyna'ya dokunmak menüyü açmaz
	_tap(sayfa._ebeveyn_dugmesi.get_global_rect().get_center())
	await _frames(30)
	var kapi: Control = sayfa._ust_ekran
	_expect(_kapi_mi(kapi), "ebeveyn düğmesi kapıyı açtı")
	await _shot("s1_kapi")
	_tap(sayfa._oyna.get_global_rect().get_center())
	await _frames(30)
	_expect(current_scene == sayfa and not sayfa._secildi, "kapı açıkken Oyna çalışmadı")
	if _kapi_mi(kapi):
		kapi.kapat()
		await _frames(30)
	_expect(sayfa._ust_ekran == null, "kapı geçilmeden kapandı")

	# Kapıyı geç: ebeveyn paneli açılır, Escape kapatır, uygulamadan çıkılmaz (panelin ayrıntısı lisans_testi'nde)
	_tap(sayfa._ebeveyn_dugmesi.get_global_rect().get_center())
	await _frames(30)
	kapi = sayfa._ust_ekran
	if _kapi_mi(kapi):
		for rakam in str(kapi.cevap):
			kapi.tusa_bas(rakam)
		kapi.tusa_bas("tamam")
		await _frames(40)
	_expect(sayfa._panel != null and sayfa._ust_ekran == sayfa._panel, "kapı geçilince ebeveyn paneli açıldı")
	await _shot("s2_panel")
	_escape()
	await _frames(40)
	_expect(sayfa._panel == null and sayfa._ust_ekran == null and current_scene == sayfa, "Escape paneli kapattı")

	# Ses düğmesi
	var ses := root.get_node("SesYoneticisi")
	var mod: int = ses.mod
	_tap(sayfa._ses_dugmesi.get_global_rect().get_center())
	await _frames(10)
	_expect(ses.mod != mod, "ses düğmesi modu değiştirdi")
	ses.mod = mod
	ses._uygula()
	ses._kaydet()

	# Oyna → oyun menüsü
	_tap(sayfa._oyna.get_global_rect().get_center())
	_expect(await _sahne_bekle(MENU), "Oyna oyun menüsünü açtı")
	await _frames(60)
	var menu: Control = current_scene
	await _shot("s3_menu")
	var ev: Control = menu._ev_dugmesi
	_tap(ev.get_global_rect().get_center())
	await _frames(40)
	_expect(current_scene == menu and not menu._secildi, "ev düğmesi tek dokunuşta çıkmadı")
	await _shot("s4_ev_hazir")
	_tap(ev.get_global_rect().get_center())
	_expect(await _sahne_bekle(ANA_SAYFA), "ev düğmesi çift dokunuşta ana sayfaya döndü")

	# Menüde Escape ana sayfaya döner
	await _frames(30)
	current_scene.oyna()
	await _sahne_bekle(MENU)
	await _frames(20)
	_escape()
	_expect(await _sahne_bekle(ANA_SAYFA), "menüde Escape ana sayfaya döndü")
	_expect(gecis.ana_sayfada_mi(), "SahneGecis ana sayfada olduğunu biliyor")
	_bitir()


# Soldaki trambolin: aslan zıplar, tavşan bekler
func _trambolin(sayfa: Control) -> void:
	_expect(sayfa._trambolinler.size() == 2, "iki trambolin var")
	var t: Node2D = sayfa._trambolinler[0]
	t.ses.connect(func(hayvan: String, _super: bool) -> void: sesler.append(hayvan))
	await _frames(60)
	_expect(t._basladi and t.zipla_hayvani() == "aslan" and t.bekleyen_hayvan() == "tavsan", "aslan zıplıyor, tavşan bekliyor")
	_tap(t.to_global(t._zipla.position + Vector2(0, -70)))
	await _frames(2)
	_expect(t.super_mi() and sesler.has("aslan"), "aslana dokununca yüksek zıplama ve ses")
	var en_yuksek := 0.0
	for i in 150:
		await process_frame
		en_yuksek = maxf(en_yuksek, t._y)
		if i == 30:
			await _shot("s0b_takla")
	_expect(en_yuksek > 200.0, "aslan yükseğe zıpladı (%d px)" % en_yuksek)
	_expect(not t.super_mi(), "takla bitti, normal zıplamaya döndü")
	sesler.clear()
	_tap(t.to_global(t._bekle.position + Vector2(0, -70)))
	await _frames(2)
	_expect(sesler == ["tavsan"], "bekleyen tavşana dokununca sesi çıktı")
	sesler.clear()
	_tap(Vector2(sayfa._ekran.x / 2.0, 250))
	await _frames(2)
	_expect(sesler.is_empty(), "boş yere dokunmak hayvan oynatmadı")
	var degisti := false
	for i in 900:
		await process_frame
		if t._degisiyor and i % 10 == 0:
			await _shot("s0c_yer_degistirme")
		if t.zipla_hayvani() == "tavsan" and not t._degisiyor:
			degisti = true
			break
	_expect(degisti and t.bekleyen_hayvan() == "aslan", "aslan ile tavşan yer değiştirdi")
	await _frames(60)
	_expect(t._y > -60.0 and t._y < 200.0, "tavşan trambolinde zıplıyor")


func _bitir() -> void:
	print("SONUÇ: ", "hepsi geçti" if failures == 0 else "%d hata" % failures)
	quit(1 if failures > 0 else 0)


func _sahne_bekle(yol: String) -> bool:
	for i in 600:
		await process_frame
		if current_scene and current_scene.scene_file_path == yol and not gecis.gecis_suruyor:
			return true
	return false


# Sınıf adı (EbeveynKapisi) kullanılmaz: -s ile derlenen test autoload'lardan önce derlenir, sınıf bozuk kalır
func _kapi_mi(dugum: Variant) -> bool:
	return dugum is Node and dugum.get_script().resource_path.ends_with("ebeveyn_kapisi.gd")


func _escape() -> void:
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)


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
	if ok:
		print("tamam: ", message)
	else:
		failures += 1
		push_error("HATA: " + message)
