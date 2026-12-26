extends Control
# Ana sayfa: uygulama açılınca ilk görünen ekran (yatay). Ortada büyük Oyna düğmesi oyun menüsünü (ana_menu.tscn)
# açar; sağ üstte ses düğmesi (menüdekinin aynısı); sol üstte soluk ebeveyn düğmesi: dokununca ebeveyn kapısı
# (yazılı işlem sorusu), geçilirse ebeveyn paneli (ebeveyn_paneli.gd: Plus, ilerleme sıfırlama, lisanslar,
# gizlilik). Başlık harfleri sırayla zıplar. Arka plan (gökyüzü, güneş, bulutlar, tepeler) ekranı kaplar.
# Oyna düğmesinin iki yanında birer trambolin (trambolin.gd): hayvanlar sırayla zıplar; dokununca takla atıp
# yükselir ve sesini çıkarır (sesler/, varlik_uret.py). Dokunmayı bu script yönetir. Geri tuşu / Escape burada
# uygulamadan çıkar (SahneGecis); oyun menüsünden geri gelince bu ekran açılır.

const SesDugmesi := preload("res://ana_menu/ses_dugmesi.gd")
const EbeveynPaneli := preload("res://ana_menu/ebeveyn_paneli.gd")
const Trambolin := preload("res://ana_menu/ana_sayfa/trambolin.gd")
const SesHavuzu := preload("res://ortak/ses_havuzu.gd")
const EBEVEYN_SIMGESI: Texture2D = preload("res://ana_menu/gorseller/ebeveyn.svg")
const YUMUSAK_DAIRE: Texture2D = preload("res://ana_menu/gorseller/yumusak_daire.svg")
const YAZI_RENGI := Color("3b2f6b")
const OYNA_RENGI := Color("ff7a9a")
const KENAR := 48.0             # düğmelerin ekran kenarına uzaklığı (çentikte güvenli alan kadar büyür)
const UST_BOSLUK := 24.0
const DUGME_BOYU := 84.0        # ses ve ebeveyn düğmeleri
const DOKUNMA_PAYI := 18.0      # küçük düğmelerin görünenden geniş dokunma alanı (84 + 2x18 = 120 px)
const OYNA_CAPI := 200.0
const BULUT_SAYISI := 5
const TRAMBOLIN_X := 250.0      # trambolinlerin tasarım alanının kenarına uzaklığı
const TRAMBOLIN_Y := 560.0      # minderin tasarım alanındaki yüksekliği
const HAYVAN_SESLERI := ["aslan", "panda", "tavsan", "fil"]

var _ekran := Vector2(1280, 720)
var _zaman := 0.0
var _arka_plan: Control
var _bulutlar: Array[Node2D] = []
var _trambolinler: Array[Node2D] = []
var _sesler: Node
var _harfler: Array[Label] = []
var _nefes := 1.0                     # Oyna düğmesinin çizimdeki büyüklüğü (yavaşça nefes alır)
var _oyna: Control
var _ses_dugmesi: Control
var _ebeveyn_dugmesi: Control
var _basili: Control = null           # parmağın bastığı düğme
var _parmak := -1
var _ust_ekran: Control = null        # ebeveyn kapısı ya da paneli açıkken dokunma alınmaz
var _panel: Control = null
var _secildi := false
var _yeniden_kurulacak := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ekran = get_viewport_rect().size
	get_viewport().size_changed.connect(_boyut_degisti)
	EkranYardimcisi.degisince(_boyut_degisti)
	SesYoneticisi.muzik("menu", self)
	_arka_plani_olustur()
	_trambolinleri_olustur()
	_basligi_olustur()
	_oyna_dugmesini_olustur()
	_ust_dugmeleri_olustur()
	_acilis_animasyonu()


# --- Kurulum ---

func _arka_plani_olustur() -> void:
	_arka_plan = Control.new()
	_arka_plan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arka_plan.size = _ekran
	_arka_plan.draw.connect(_arka_plani_ciz)
	add_child(_arka_plan)
	# Yavaşça süzülen bulutlar (yumuşak dairelerden)
	for i in BULUT_SAYISI:
		var bulut := Node2D.new()
		for parca in [Vector3(-60, 10, 70), Vector3(0, -12, 90), Vector3(62, 8, 66)]:
			var daire := Sprite2D.new()
			daire.texture = YUMUSAK_DAIRE
			daire.position = Vector2(parca.x, parca.y)
			daire.scale = Vector2.ONE * parca.z * 2.4 / YUMUSAK_DAIRE.get_width()
			bulut.add_child(daire)
		bulut.modulate = Color(1, 1, 1, 0.9)
		bulut.scale = Vector2.ONE * randf_range(0.7, 1.1)
		bulut.position = Vector2(_ekran.x * (i + randf()) / BULUT_SAYISI, randf_range(60.0, _ekran.y * 0.42))
		bulut.set_meta("hiz", randf_range(8.0, 18.0))
		add_child(bulut)
		_bulutlar.append(bulut)


# Gökyüzü yukarıdan aşağı açılır; arkada açık, önde koyu iki tepe sırası ekranın sonuna kadar uzanır
func _arka_plani_ciz() -> void:
	var w := _ekran.x
	var h := _ekran.y
	_arka_plan.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color("8fd3ff"), Color("8fd3ff"), Color("e6f7ff"), Color("e6f7ff")]))
	var alan := EkranYardimcisi.tasarim_alani()
	var gunes := Vector2(alan.end.x - 150.0, alan.position.y + 230.0)
	Cizim.daire(_arka_plan, gunes, 90, Color(1, 0.95, 0.6, 0.35))
	Cizim.daire(_arka_plan, gunes, 62, Color("ffd95a"))
	_tepeler(h * 0.72, 36.0, 0.004, 1.3, Color("a8e6a1"))
	_tepeler(h * 0.82, 26.0, 0.006, 0.2, Color("7fd17a"))


func _tepeler(taban: float, yukseklik: float, siklik: float, faz: float, renk: Color) -> void:
	var noktalar := PackedVector2Array()
	var adim := 24.0
	var x := 0.0
	while x <= _ekran.x + adim:
		noktalar.append(Vector2(x, taban - sin(x * siklik * TAU / 4.0 + faz) * yukseklik))
		x += adim
	noktalar.append(Vector2(_ekran.x + adim, _ekran.y))
	noktalar.append(Vector2(0, _ekran.y))
	_arka_plan.draw_colored_polygon(noktalar, renk)


# Solda aslan (yanında tavşan bekler), sağda panda (yanında fil); bekleyenler Oyna düğmesine yakın tarafta
func _trambolinleri_olustur() -> void:
	_sesler = SesHavuzu.new()
	_sesler.player_count = 4
	for ad in HAYVAN_SESLERI:
		_sesler.streams[ad] = load("res://ana_menu/ana_sayfa/sesler/%s.wav" % ad)
		_sesler.volumes[ad] = -6.0
	add_child(_sesler)
	var alan := EkranYardimcisi.tasarim_alani()
	for i in 2:
		var trambolin: Node2D = Trambolin.new()
		trambolin.name = "Trambolin%d" % (i + 1)
		trambolin.yon = 1.0 if i == 0 else -1.0
		var x := alan.position.x + TRAMBOLIN_X if i == 0 else alan.end.x - TRAMBOLIN_X
		trambolin.position = Vector2(x, alan.position.y + TRAMBOLIN_Y).round()
		add_child(trambolin)
		trambolin.kur(["aslan", "tavsan"] if i == 0 else ["panda", "fil"], 0.5 + i * 0.45)
		trambolin.ses.connect(_hayvan_sesi)
		_trambolinler.append(trambolin)


func _hayvan_sesi(hayvan: String, super_ziplama: bool) -> void:
	if SesYoneticisi.mod == SesYoneticisi.Mod.SESSIZ:
		return
	_sesler.play(hayvan, randf_range(0.95, 1.05))
	if super_ziplama:
		SesYoneticisi.efekt("boing", -4.0)


# "Bouncy Zoo": menüdeki renklerle, harf harf (harfler sırayla zıplar; kap kullanılmaz, harfler elle dizilir)
func _basligi_olustur() -> void:
	var x := 0.0
	for parca in [["Bouncy", Color("ff7a9a")], ["Zoo", Color("7b6cf6")]]:
		for harf in String(parca[0]):
			var etiket := Label.new()
			etiket.theme_type_variation = &"Baslik"
			etiket.text = harf
			etiket.add_theme_font_size_override("font_size", 104)
			etiket.add_theme_constant_override("shadow_offset_y", 6)
			etiket.add_theme_color_override("font_color", parca[1])
			etiket.add_theme_constant_override("outline_size", 18)
			etiket.add_theme_color_override("font_outline_color", Color.WHITE)
			etiket.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(etiket)
			etiket.size = etiket.get_combined_minimum_size()
			etiket.position.x = x
			x += etiket.size.x - 4.0
			_harfler.append(etiket)
		x += 30.0                      # iki sözcük arası
	var sol := roundf((_ekran.x - (x - 30.0)) / 2.0)
	var ust := EkranYardimcisi.tasarim_alani().position.y + 40.0
	for harf in _harfler:
		harf.position += Vector2(sol, ust)
		harf.set_meta("ust", ust)


# Ortada büyük yuvarlak Oyna düğmesi: beyaz çerçeve, içinde beyaz üçgen; yavaşça nefes alır
func _oyna_dugmesini_olustur() -> void:
	_oyna = Control.new()
	_oyna.name = "Oyna"
	_oyna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_oyna.size = Vector2(OYNA_CAPI, OYNA_CAPI)
	_oyna.pivot_offset = _oyna.size / 2.0
	var alan := EkranYardimcisi.tasarim_alani()
	_oyna.position = (Vector2(alan.get_center().x, alan.position.y + alan.size.y * 0.6) - _oyna.size / 2.0).round()
	_oyna.draw.connect(_oyna_ciz)
	add_child(_oyna)


func _oyna_ciz() -> void:
	var o := Vector2(OYNA_CAPI, OYNA_CAPI) / 2.0
	var r := OYNA_CAPI / 2.0 * _nefes
	Cizim.daire(_oyna, o + Vector2(0, 10), r, Color(0.45, 0.2, 0.35, 0.18))
	Cizim.daire(_oyna, o, r, Color.WHITE)
	Cizim.daire(_oyna, o, r - 12.0, OYNA_RENGI)
	Cizim.daire(_oyna, o + Vector2(0, -r * 0.35), r * 0.55, Color(1, 1, 1, 0.12))
	var u := r * 0.42
	var ucgen := PackedVector2Array([o + Vector2(-u * 0.6, -u), o + Vector2(u * 1.05, 0), o + Vector2(-u * 0.6, u)])
	_oyna.draw_colored_polygon(ucgen, Color.WHITE)
	_oyna.draw_polyline(PackedVector2Array([ucgen[0], ucgen[1], ucgen[2], ucgen[0]]), Color.WHITE, 14.0, true)


func _ust_dugmeleri_olustur() -> void:
	var sol := EkranYardimcisi.kenar_payi(SIDE_LEFT, KENAR)
	var sag := EkranYardimcisi.kenar_payi(SIDE_RIGHT, KENAR)
	var pay := maxf(sol, sag)
	_ses_dugmesi = SesDugmesi.new()
	add_child(_ses_dugmesi)
	_ses_dugmesi.kur(DUGME_BOYU)
	_ses_dugmesi.position = Vector2(_ekran.x - pay - DUGME_BOYU, UST_BOSLUK)
	# Ebeveyn düğmesi: ses düğmesiyle aynı yuvarlak zemin, içinde ebeveyn ve çocuk, altında "Ebeveynler" yazısı;
	# biraz soluk (çocuğun gözüne batmasın, ebeveyn yine de fark etsin)
	_ebeveyn_dugmesi = Control.new()
	_ebeveyn_dugmesi.name = "EbeveynDugmesi"
	_ebeveyn_dugmesi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ebeveyn_dugmesi.size = Vector2(DUGME_BOYU, DUGME_BOYU)
	_ebeveyn_dugmesi.pivot_offset = _ebeveyn_dugmesi.size / 2.0
	_ebeveyn_dugmesi.position = Vector2(pay, UST_BOSLUK)
	_ebeveyn_dugmesi.modulate.a = 0.9
	_ebeveyn_dugmesi.draw.connect(_yuvarlak_zemin.bind(_ebeveyn_dugmesi))
	add_child(_ebeveyn_dugmesi)
	var simge := TextureRect.new()
	simge.texture = EBEVEYN_SIMGESI
	simge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	simge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	simge.size = _ebeveyn_dugmesi.size * 0.64
	simge.position = _ebeveyn_dugmesi.size * 0.18
	simge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ebeveyn_dugmesi.add_child(simge)
	var yazi := Label.new()
	yazi.text = "Ebeveynler"
	yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	yazi.add_theme_font_size_override("font_size", 20)
	yazi.add_theme_color_override("font_color", YAZI_RENGI)
	yazi.add_theme_color_override("font_outline_color", Color.WHITE)
	yazi.add_theme_constant_override("outline_size", 8)
	yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ebeveyn_dugmesi.add_child(yazi)
	# Boyut ağaca eklendikten sonra (çevrilmiş yazıya ve küçük yazı boyuna göre) alınır, yazı düğmenin ortasına gelir
	yazi.reset_size()
	var tasma := maxf(0.0, (yazi.size.x - DUGME_BOYU) / 2.0)
	yazi.position = Vector2(-tasma, DUGME_BOYU + 2.0)
	_ebeveyn_dugmesi.position.x += tasma          # düğmeden geniş yazı da kenar payının içinde kalsın


func _yuvarlak_zemin(dugme: Control) -> void:
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(1, 1, 1, 0.8)
	stil.set_corner_radius_all(roundi(dugme.size.x / 2.0))
	stil.set_border_width_all(3)
	stil.border_color = Color("e4ddff")
	stil.shadow_color = Color(0.35, 0.25, 0.55, 0.1)
	stil.shadow_size = 6
	stil.shadow_offset = Vector2(0, 3)
	stil.anti_aliasing_size = 1.2
	dugme.draw_style_box(stil, Rect2(Vector2.ZERO, dugme.size))


# Başlık yukarıdan süzülür, Oyna düğmesi zıplayarak gelir, küçük düğmeler belirir
func _acilis_animasyonu() -> void:
	for i in _harfler.size():
		var harf := _harfler[i]
		harf.modulate.a = 0.0
		var t := harf.create_tween().set_parallel()
		t.tween_property(harf, "modulate:a", 1.0, 0.3).set_delay(0.05 + i * 0.04)
	_oyna.scale = Vector2.ZERO
	_oyna.create_tween().tween_property(_oyna, "scale", Vector2.ONE, 0.55).set_delay(0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for dugme in [_ses_dugmesi, _ebeveyn_dugmesi]:
		var hedef: float = dugme.modulate.a
		dugme.modulate.a = 0.0
		dugme.create_tween().tween_property(dugme, "modulate:a", hedef, 0.4).set_delay(0.3)


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if _secildi or SahneGecis.gecis_suruyor or _ust_ekran != null:
		return
	var dokunma := event as InputEventScreenTouch
	if dokunma == null:
		return
	if dokunma.pressed and _parmak == -1:
		_basili = _dugme_bul(dokunma.position)
		if _basili == null:
			for trambolin in _trambolinler:
				if trambolin.dokun(dokunma.position):
					break
		if _basili:
			_parmak = dokunma.index
			_bas(_basili)
	elif not dokunma.pressed and dokunma.index == _parmak:
		_parmak = -1
		var dugme := _basili
		_basili = null
		_birak(dugme)
		if _dugme_bul(dokunma.position) == dugme:
			_dokunuldu(dugme)


func _dugme_bul(nokta: Vector2) -> Control:
	if Vector2(_oyna.position + _oyna.size / 2.0).distance_to(nokta) <= OYNA_CAPI / 2.0 + 20.0:
		return _oyna
	for dugme in [_ses_dugmesi, _ebeveyn_dugmesi]:
		var alan: Rect2 = dugme.get_global_rect()
		if dugme == _ebeveyn_dugmesi:
			alan.size.y += 30.0         # altındaki yazıya dokunmak da düğmeye sayılır
		if alan.grow(DOKUNMA_PAYI).has_point(nokta):
			return dugme
	return null


func _bas(dugme: Control) -> void:
	if dugme == _ses_dugmesi:
		_ses_dugmesi.bas()
		return
	dugme.create_tween().tween_property(dugme, "scale", Vector2(0.9, 0.9), 0.08).set_trans(Tween.TRANS_SINE)


func _birak(dugme: Control) -> void:
	if dugme == _ses_dugmesi:
		_ses_dugmesi.iptal()
		return
	dugme.create_tween().tween_property(dugme, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_SINE)


func _dokunuldu(dugme: Control) -> void:
	if dugme == _ses_dugmesi:
		_ses_dugmesi.degistir()
	elif dugme == _oyna:
		oyna()
	elif dugme == _ebeveyn_dugmesi:
		_ebeveyn_kapisini_ac()


# Oyun menüsünü açar: düğme büyüyüp geri oturur, sonra geçiş başlar
func oyna() -> void:
	_secildi = true
	SesYoneticisi.efekt("dugme_tik")
	var tween := _oyna.create_tween()
	tween.tween_property(_oyna, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_oyna, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(SahneGecis.ana_menuye_don)


# Ebeveyn düğmesi: önce yazılı işlem sorusu (EbeveynKapisi), geçilirse ebeveyn paneli
func _ebeveyn_kapisini_ac() -> void:
	SesYoneticisi.efekt("dugme_tik")
	var kapi := EbeveynKapisi.ac(self)
	_ust_ekran = kapi
	kapi.gecildi.connect(_paneli_ac)
	kapi.kapandi.connect(func() -> void:
		if _ust_ekran == kapi:
			_ust_ekran = null)


func _paneli_ac() -> void:
	_panel = EbeveynPaneli.new()
	_ust_ekran = _panel
	add_child(_panel)
	_panel.kapandi.connect(func() -> void:
		_panel = null
		_ust_ekran = null)


# Pencere boyutu değişince (ör. ilk açılışta pencere yerine oturunca) sahne yeniden kurulur. Aynı değişiklik
# iki sinyalle gelir (size_changed ve EkranYardimcisi); art arda gelenler tek sefer sayılır.
func _boyut_degisti() -> void:
	if _yeniden_kurulacak:
		return
	_yeniden_kurulacak = true
	await get_tree().create_timer(0.2).timeout
	_yeniden_kurulacak = false
	if not is_inside_tree() or get_tree().current_scene != self or _secildi or _ust_ekran:
		return
	if get_viewport_rect().size.is_equal_approx(_ekran):
		return
	get_tree().reload_current_scene()


# --- Her kare ---

func _process(delta: float) -> void:
	_zaman += delta
	for bulut in _bulutlar:
		bulut.position.x += float(bulut.get_meta("hiz")) * delta
		if bulut.position.x > _ekran.x + 200.0:
			bulut.position.x = -200.0
	# Başlık harfleri sırayla hafifçe zıplar
	for i in _harfler.size():
		var dalga := sin(_zaman * 3.0 - i * 0.55)
		_harfler[i].position.y = float(_harfler[i].get_meta("ust")) - maxf(0.0, dalga) * 12.0
	_nefes = 1.0 + sin(_zaman * 2.4) * 0.03
	_oyna.queue_redraw()
