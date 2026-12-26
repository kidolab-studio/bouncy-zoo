extends Control
# Bouncy Zoo ana menüsü (oyun listesi, yatay; uygulama ana sayfadan, ana_sayfa/ana_sayfa.tscn, açılır): sol üstte
# ana sayfaya dönen ev düğmesi (çift dokunuş), üstte tek satırda başlık ve kategori sekmeleri, altında 5 sütunlu,
# dikey kaydırılan büyük oyun kartları ("genis" kayıtlı kart kendi satırına geçip satırın tamamını kaplar). Oyun listesi oyun_listesi.gd'de; kart oyun_karti.gd, sekme sekme.gd.
#
# Dokunma: parmak KAYMA_ESIGI'nden fazla kayarsa dokunma iptal olur ve liste kayar (momentumlu, uçlarda esner).
# Karta basınca kart küçülür, parmak kalkınca büyüyüp oyun açılır. Oyundan dönünce aynı sekme ve kaydırma
# konumu geri gelir (static değişkenler uygulama açık kaldıkça sahne değişse de korunur).

const OyunListesi := preload("res://ana_menu/oyun_listesi.gd")
const OyunKarti := preload("res://ana_menu/oyun_karti.gd")
const Sekme := preload("res://ana_menu/sekme.gd")
const SesDugmesi := preload("res://ana_menu/ses_dugmesi.gd")
const PlusEkrani := preload("res://ana_menu/plus_ekrani.gd")
const BasiliDugme := preload("res://ortak/basili_geri_dugmesi.gd")
const EV_SIMGESI: Texture2D = preload("res://ana_menu/gorseller/ev.svg")
const PLUS_SIMGESI: Texture2D = preload("res://ana_menu/gorseller/plus.svg")
const YUMUSAK_DAIRE: Texture2D = preload("res://ana_menu/gorseller/yumusak_daire.svg")

# Oyun testleri menüden oyun açarken bunları kullanır: OYUNLAR[i]["sahne"] ve _kartlar[i] (aynı sıra)
const OYUNLAR := OyunListesi.OYUNLAR

const KENAR := 48.0             # ekranın yan boşluğu
const ARALIK := 22.0            # kartlar arası boşluk
const SUTUN := 5                # kart sütun sayısı
const EN_GENIS_KART := 260.0    # tablette kartlar bundan büyümez, ızgara ortalanır
const DUGME_BOYU := 84.0        # ev ve ses düğmeleri
const UST_BOSLUK := 10.0        # üst satırın (başlık, sekmeler, düğmeler) ekran üstünden uzaklığı
const KART_ORANI := 1.06        # kart yüksekliği / genişliği
const KAYMA_ESIGI := 18.0       # parmak bundan fazla kayarsa dokunma sayılmaz
const SURTUNME := 2.6           # momentum yavaşlaması (büyük = çabuk durur)
const ESNEME := 0.4             # uçlardan dışarı sürüklerken liste parmağı bu oranda izler
const EN_FAZLA_ESNEME := 150.0
const PLUS_BASLIK := 74.0       # kilitli premium kartların üstündeki ayırıcı başlığın kapladığı yükseklik
const LEKE_RENKLERI := [Color("ffb3cf"), Color("c9b6ff"), Color("a8efd0"), Color("ffd2a8"), Color("aedbff")]

static var _son_sekme := "hepsi"
static var _son_kaydirma := 0.0

var _kartlar: Array[Control] = []     # OYUNLAR sırasıyla (gizli sekmedekiler dahil)
var _sekmeler: Array[Control] = []
var _gorunen: Array[Control] = []     # seçili sekmede görünen kartlar, sırayla
var _sekme := "hepsi"
var _ekran := Vector2(1280, 720)
var _baslik: HBoxContainer
var _ses_dugmesi: Control
var _ev_dugmesi: Control              # ana sayfaya döner (çift dokunuş, oyunların geri düğmesi gibi)
var _plus_dugmesi: Control = null     # Plus alınmadıysa ses düğmesinin solunda; ebeveyn kapısı → Plus ekranı
var _ust_ekran: Control = null         # kilitli karttan açılan ebeveyn kapısı ya da Plus ekranı
var _alan: Control                     # kartların kaydığı, kırpılan bölge
var _icerik: Control
var _plus_basligi: Control             # "Bouncy Zoo Plus ile açılır": kilitli kartların üstünde, ebeveyne bilgi
var _ust_golge: TextureRect
var _lekeler: Array[Sprite2D] = []
var _zaman := 0.0
var _yeniden_kurulacak := false

# Kaydırma
var _konum := 0.0
var _hiz := 0.0
var _en_fazla := 0.0
var _surukleniyor := false

# Dokunma
var _parmak := -1
var _bas_yeri := Vector2.ZERO
var _son_y := 0.0
var _son_zaman := 0
var _kayiyor := false
var _basili_kart: Control = null
var _basili_sekme: Control = null
var _ses_basili := false
var _plus_basili := false
var _secildi := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ekran = get_viewport_rect().size
	get_viewport().size_changed.connect(_boyut_degisti)
	EkranYardimcisi.degisince(_boyut_degisti)
	for hata in OyunListesi.dogrula():
		push_error("Ana menü listesi: " + hata)
	SesYoneticisi.muzik("menu", self)
	_arka_plan_olustur()
	_baslik_olustur()
	_ses_dugmesi_olustur()
	_plus_dugmesi_olustur()
	_ev_dugmesi_olustur()
	_sekmeleri_olustur()
	_alani_olustur()
	Premium.degisti.connect(_premium_degisti)
	for i in OYUNLAR.size():
		var kart: Control = OyunKarti.new()
		_icerik.add_child(kart)
		kart.kur(OYUNLAR[i], _genis_boyu() if OYUNLAR[i].get("genis", false) else _kart_boyu(), i * 1.3)
		_kartlar.append(kart)
	_sekme = _son_sekme if _kategori_var(_son_sekme) else "hepsi"
	for sekme in _sekmeler:
		sekme.sec(sekme.kategori["id"] == _sekme, false)
	_yerlestir()
	_konum = clampf(_son_kaydirma, 0.0, _en_fazla)
	_icerik.position.y = -_konum
	_acilis_animasyonu()


func _kategori_var(id: String) -> bool:
	return OyunListesi.KATEGORILER.any(func(k: Dictionary) -> bool: return k["id"] == id)


# --- Kurulum ---

func _arka_plan_olustur() -> void:
	var gecis := Gradient.new()
	gecis.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gecis.colors = PackedColorArray([Color("fff0f6"), Color("f1f0ff"), Color("e9f8f1")])
	var doku := GradientTexture2D.new()
	doku.gradient = gecis
	doku.fill_from = Vector2(0.2, 0.0)
	doku.fill_to = Vector2(0.5, 1.0)
	doku.width = 64
	doku.height = 256
	var zemin := TextureRect.new()
	zemin.texture = doku
	zemin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	zemin.stretch_mode = TextureRect.STRETCH_SCALE
	zemin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(zemin)
	zemin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Çok yavaş süzülen, soluk renkli lekeler
	for i in LEKE_RENKLERI.size():
		var leke := Sprite2D.new()
		leke.texture = YUMUSAK_DAIRE
		leke.scale = Vector2.ONE * randf_range(340.0, 520.0) / YUMUSAK_DAIRE.get_width()
		leke.modulate = Color(LEKE_RENKLERI[i], 0.3)
		leke.set_meta("ev", Vector2(randf_range(0.0, _ekran.x), _ekran.y * (i + 0.5) / LEKE_RENKLERI.size()))
		leke.set_meta("faz", randf() * TAU)
		add_child(leke)
		_lekeler.append(leke)


func _baslik_olustur() -> void:
	_baslik = HBoxContainer.new()
	_baslik.alignment = BoxContainer.ALIGNMENT_BEGIN
	_baslik.add_theme_constant_override("separation", 14)
	_baslik.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_baslik.position = Vector2(_yan_kenar() + DUGME_BOYU + 24.0, UST_BOSLUK)
	_baslik.size = Vector2(380, _sekme_boyu().y)
	add_child(_baslik)
	for parca in [["Bouncy", Color("ff7a9a")], ["Zoo", Color("7b6cf6")]]:
		var etiket := Label.new()
		etiket.theme_type_variation = &"Baslik"
		etiket.text = parca[0]
		etiket.add_theme_font_size_override("font_size", 46)
		etiket.add_theme_constant_override("shadow_offset_y", 4)
		etiket.add_theme_color_override("font_color", parca[1])
		etiket.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		etiket.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_baslik.add_child(etiket)


# Sağ üstte, başlıkla aynı hizada küçük ses düğmesi
func _ses_dugmesi_olustur() -> void:
	var boyut := DUGME_BOYU
	_ses_dugmesi = SesDugmesi.new()
	add_child(_ses_dugmesi)
	_ses_dugmesi.kur(boyut)
	_ses_dugmesi.position = Vector2(_ekran.x - _yan_kenar() - boyut, _baslik.position.y + (_baslik.size.y - boyut) / 2.0)


# Ses düğmesinin solunda Bouncy Zoo Plus düğmesi (yıldız, altında "Plus"): yalnızca Plus alınmadıysa. Dokununca
# kilitli kartlardaki gibi önce ebeveyn kapısı, sonra Plus ekranı; çocuk satın alma ekranına doğrudan ulaşamaz.
func _plus_dugmesi_olustur() -> void:
	if Premium.acik_mi():
		return
	_plus_dugmesi = Control.new()
	_plus_dugmesi.name = "PlusDugmesi"
	_plus_dugmesi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plus_dugmesi.size = Vector2(DUGME_BOYU, DUGME_BOYU)
	_plus_dugmesi.pivot_offset = _plus_dugmesi.size / 2.0
	_plus_dugmesi.position = _ses_dugmesi.position - Vector2(DUGME_BOYU + 20.0, 0.0)
	_plus_dugmesi.draw.connect(_plus_zemini_ciz)
	add_child(_plus_dugmesi)
	var simge := TextureRect.new()
	simge.texture = PLUS_SIMGESI
	simge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	simge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	simge.size = _plus_dugmesi.size * 0.66
	simge.position = _plus_dugmesi.size * 0.17
	simge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plus_dugmesi.add_child(simge)
	var yazi := Label.new()
	yazi.text = "Plus"
	yazi.add_theme_font_size_override("font_size", 20)
	yazi.add_theme_color_override("font_color", Color("7a5cd6"))
	yazi.add_theme_color_override("font_outline_color", Color.WHITE)
	yazi.add_theme_constant_override("outline_size", 8)
	yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plus_dugmesi.add_child(yazi)
	yazi.reset_size()
	yazi.position = Vector2((DUGME_BOYU - yazi.size.x) / 2.0, DUGME_BOYU - 4.0)


func _plus_zemini_ciz() -> void:
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color.WHITE
	stil.set_corner_radius_all(roundi(DUGME_BOYU / 2.0))
	stil.set_border_width_all(4)
	stil.border_color = Color("ffc94d")
	stil.shadow_color = Color(0.35, 0.25, 0.55, 0.15)
	stil.shadow_size = 6
	stil.shadow_offset = Vector2(0, 3)
	stil.anti_aliasing_size = 1.2
	_plus_dugmesi.draw_style_box(stil, Rect2(Vector2.ZERO, _plus_dugmesi.size))


# Plus düğmesinin dokunma alanı: altındaki yazı dahil, görünenden geniş
func _plus_icinde_mi(nokta: Vector2) -> bool:
	if _plus_dugmesi == null or not _plus_dugmesi.visible:
		return false
	var alan := _plus_dugmesi.get_global_rect()
	alan.size.y += 20.0
	return alan.grow(16.0).has_point(nokta)


# Sol üstte ev düğmesi: ortak geri düğmesinin görünümü ve çift dokunuşu, içinde ev simgesi; ana sayfaya döner
func _ev_dugmesi_olustur() -> void:
	_ev_dugmesi = BasiliDugme.new()
	_ev_dugmesi.name = "EvDugmesi"
	_ev_dugmesi.icon = EV_SIMGESI
	_ev_dugmesi.size = Vector2(DUGME_BOYU, DUGME_BOYU)
	_ev_dugmesi.position = Vector2(_yan_kenar(), _ses_dugmesi.position.y)
	_ev_dugmesi.completed.connect(_ana_sayfaya_don)
	add_child(_ev_dugmesi)


func _ana_sayfaya_don() -> void:
	_secildi = true
	_hiz = 0.0
	_son_sekme = _sekme
	_son_kaydirma = clampf(_konum, 0.0, _en_fazla)
	SahneGecis.ana_sayfaya_don()


func _sekme_boyu() -> Vector2:
	return Vector2(104.0, 112.0)


func _sekmeleri_olustur() -> void:
	var boyut := _sekme_boyu()
	var sayi := OyunListesi.KATEGORILER.size()
	var aralik := 12.0
	# Sekmeler ses düğmesinin (varsa Plus düğmesinin) soluna dayanır
	var sag := _plus_dugmesi.position.x if _plus_dugmesi else _ses_dugmesi.position.x
	var sol := sag - 24.0 - boyut.x * sayi - aralik * (sayi - 1)
	for i in sayi:
		var sekme: Control = Sekme.new()
		add_child(sekme)
		sekme.kur(OyunListesi.KATEGORILER[i], boyut)
		sekme.position = Vector2(sol + i * (boyut.x + aralik), _sekme_ust())
		_sekmeler.append(sekme)
	# Dar kalan ekranda (ör. çentikli 16:9 telefon) başlık sekmelerin altına girmesin: sığacak kadar küçülür
	var bosluk := sol - 16.0 - _baslik.position.x
	var genislik := _baslik.get_combined_minimum_size().x
	if bosluk > 0.0 and genislik > bosluk:
		_baslik.pivot_offset = Vector2(0, _baslik.size.y / 2.0)
		_baslik.scale = Vector2.ONE * (bosluk / genislik)


func _sekme_ust() -> float:
	return UST_BOSLUK


func _alan_ust() -> float:
	return _sekme_ust() + _sekme_boyu().y + 14.0


func _alani_olustur() -> void:
	_alan = Control.new()
	_alan.clip_contents = true
	_alan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alan.position = Vector2(0, _alan_ust())
	_alan.size = Vector2(_ekran.x, _ekran.y - _alan_ust())
	add_child(_alan)
	_icerik = Control.new()
	_icerik.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icerik.size = _alan.size
	_alan.add_child(_icerik)
	_plus_basligi_olustur()
	# Liste kayınca sekmelerin altında hafif bir gölge belirir
	var gecis := Gradient.new()
	gecis.colors = PackedColorArray([Color(0.35, 0.25, 0.55, 0.22), Color(0.35, 0.25, 0.55, 0.0)])
	var doku := GradientTexture2D.new()
	doku.gradient = gecis
	doku.fill_from = Vector2(0, 0)
	doku.fill_to = Vector2(0, 1)
	doku.width = 4
	doku.height = 32
	_ust_golge = TextureRect.new()
	_ust_golge.texture = doku
	_ust_golge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ust_golge.stretch_mode = TextureRect.STRETCH_SCALE
	_ust_golge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ust_golge.size = Vector2(_ekran.x, 26)
	_ust_golge.modulate.a = 0.0
	_alan.add_child(_ust_golge)


# Kilitli premium kartların üstünde sakin bir ayırıcı: iki yanda ince çizgi, ortada kilit ve kısa yazı.
# Ebeveyne bilgi verir, satın almaya çağırmaz (Google Play Aileler politikası).
func _plus_basligi_olustur() -> void:
	_plus_basligi = Control.new()
	_plus_basligi.name = "PlusBasligi"
	_plus_basligi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plus_basligi.size = Vector2(_genis_boyu().x, PLUS_BASLIK - 16.0)
	_plus_basligi.visible = false
	_icerik.add_child(_plus_basligi)
	var hap := PanelContainer.new()
	hap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(1, 1, 1, 0.85)
	stil.set_corner_radius_all(26)
	stil.content_margin_left = 18
	stil.content_margin_right = 22
	stil.content_margin_top = 4
	stil.content_margin_bottom = 4
	hap.add_theme_stylebox_override("panel", stil)
	_plus_basligi.add_child(hap)
	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", 12)
	satir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hap.add_child(satir)
	satir.add_child(OyunKarti.kilit_simgesi(1.2))
	var yazi := Label.new()
	yazi.theme_type_variation = &"Rozet"
	yazi.text = "Bouncy Zoo Plus ile açılır"
	yazi.add_theme_font_size_override("font_size", 26)
	yazi.add_theme_color_override("font_color", OyunKarti.YAZI_RENGI)
	yazi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	satir.add_child(yazi)
	hap.size = hap.get_combined_minimum_size()
	hap.position = ((_plus_basligi.size - hap.size) / 2.0).round()
	_plus_basligi.draw.connect(func() -> void:
		var y := _plus_basligi.size.y / 2.0
		var renk := Color(OyunKarti.YAZI_RENGI, 0.18)
		_plus_basligi.draw_line(Vector2(8, y), Vector2(hap.position.x - 14.0, y), renk, 3.0, true)
		_plus_basligi.draw_line(Vector2(hap.position.x + hap.size.x + 14.0, y), Vector2(_plus_basligi.size.x - 8, y), renk, 3.0, true))


func _kart_boyu() -> Vector2:
	var genislik := minf((_ekran.x - 2.0 * _kenar() - ARALIK * (SUTUN - 1)) / SUTUN, EN_GENIS_KART)
	return Vector2(roundf(genislik), roundf(genislik * KART_ORANI))


# Satırın tamamını kaplayan kart: beş kart ve aralarındaki boşluklar kadar geniş, normal kart kadar yüksek
func _genis_boyu() -> Vector2:
	var boyut := _kart_boyu()
	return Vector2(boyut.x * SUTUN + ARALIK * (SUTUN - 1), boyut.y)


# Ekranın yan boşluğu: çentikli telefonda güvenli alan kadar büyür (iki yanda aynı: ızgara ortada kalır)
func _kenar() -> float:
	return maxf(EkranYardimcisi.kenar_payi(SIDE_LEFT, KENAR), EkranYardimcisi.kenar_payi(SIDE_RIGHT, KENAR))


# Kart ızgarasının ekran kenarına uzaklığı; geniş ekranda ızgara ortalanır, üst satır da bu kenarlara hizalanır
func _yan_kenar() -> float:
	var boyut := _kart_boyu()
	return roundf((_ekran.x - boyut.x * SUTUN - ARALIK * (SUTUN - 1)) / 2.0)


# Seçili sekmenin kartlarını SUTUN sütuna dizer (geniş kart yeni satıra geçip satırı doldurur), kaydırma sınırını
# hesaplar. Kilitli premium kartlar yeni satırdan, Plus başlığının altından başlar.
func _yerlestir() -> void:
	var boyut := _kart_boyu()
	var sol := _yan_kenar()
	var ust_bosluk := 14.0
	var j := 0                           # sıradaki yuva (satır * SUTUN + sütun)
	_gorunen.clear()
	_plus_basligi.visible = false
	# Premium oyunlar her sekmede en altta (ücretsizlerden sonra)
	var sirali: Array = _kartlar.filter(func(k: Control) -> bool: return not k.oyun.get("premium", false))
	sirali.append_array(_kartlar.filter(func(k: Control) -> bool: return k.oyun.get("premium", false)))
	for kart in sirali:
		kart.visible = OyunListesi.kategoride_mi(kart.oyun, _sekme)
		if not kart.visible:
			continue
		var genis: bool = kart.oyun.get("genis", false)
		var ilk_kilitli: bool = kart.kilitli and not _plus_basligi.visible
		if (genis or ilk_kilitli) and j % SUTUN != 0:
			j += SUTUN - j % SUTUN
		if ilk_kilitli:
			_plus_basligi.visible = true
			_plus_basligi.position = Vector2(sol, ust_bosluk + floori(float(j) / SUTUN) * (boyut.y + ARALIK))
			ust_bosluk += PLUS_BASLIK
		kart.position = Vector2(sol + (j % SUTUN) * (boyut.x + ARALIK), ust_bosluk + floori(float(j) / SUTUN) * (boyut.y + ARALIK))
		j += SUTUN if genis else 1
		_gorunen.append(kart)
	var satir := ceili(float(j) / SUTUN)
	var yukseklik := ust_bosluk + satir * (boyut.y + ARALIK) - ARALIK + 60.0
	_en_fazla = maxf(0.0, yukseklik - _alan.size.y)


# Başlık ve sekmeler süzülür, ekranda görünen kartlar sırayla hafifçe zıplayarak gelir
func _acilis_animasyonu() -> void:
	_baslik.modulate.a = 0.0
	var tween := _baslik.create_tween().set_parallel()
	tween.tween_property(_baslik, "modulate:a", 1.0, 0.4).set_delay(0.05)
	tween.tween_property(_baslik, "position:y", _baslik.position.y, 0.5).from(_baslik.position.y - 20.0) \
		.set_delay(0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _sekmeler.size():
		_sekmeler[i].giris(0.1 + i * 0.05)
	_ses_dugmesi.modulate.a = 0.0
	_ses_dugmesi.create_tween().tween_property(_ses_dugmesi, "modulate:a", 1.0, 0.4).set_delay(0.3)
	if _plus_dugmesi:
		_plus_dugmesi.modulate.a = 0.0
		_plus_dugmesi.create_tween().tween_property(_plus_dugmesi, "modulate:a", 1.0, 0.4).set_delay(0.35)
	_ev_dugmesi.modulate.a = 0.0
	_ev_dugmesi.create_tween().tween_property(_ev_dugmesi, "modulate:a", 1.0, 0.4).set_delay(0.3)
	_kartlari_getir(0.25)


func _kartlari_getir(ilk_gecikme: float) -> void:
	_plus_basligi.modulate.a = 0.0
	_plus_basligi.create_tween().tween_property(_plus_basligi, "modulate:a", 1.0, 0.3).set_delay(ilk_gecikme + 0.1)
	var sira := 0
	for kart in _gorunen:
		if _ekranda_mi(kart):
			kart.giris(ilk_gecikme + sira * 0.06)
			sira += 1
		else:
			kart.hemen_goster()


func _ekranda_mi(kart: Control) -> bool:
	var y: float = kart.position.y - _konum
	return y + kart.size.y > 0.0 and y < _alan.size.y


# --- Sekme seçimi ---

func _sekme_sec(id: String) -> void:
	SesYoneticisi.efekt("dugme_tik")
	if id == _sekme:
		# Aynı sekmeye dokununca liste yumuşakça başa döner
		_hiz = 0.0
		create_tween().tween_property(self, "_konum", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		return
	_sekme = id
	_son_sekme = id
	for sekme in _sekmeler:
		sekme.sec(sekme.kategori["id"] == id)
	_konum = 0.0
	_hiz = 0.0
	_son_kaydirma = 0.0
	_yerlestir()
	_kartlari_getir(0.02)


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if _secildi or SahneGecis.gecis_suruyor or _ust_ekran != null:
		return
	var tekerlek := event as InputEventMouseButton
	if tekerlek and tekerlek.pressed and tekerlek.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_hiz += -1200.0 if tekerlek.button_index == MOUSE_BUTTON_WHEEL_UP else 1200.0
		return
	var dokunma := event as InputEventScreenTouch
	if dokunma:
		if _parmak == -1 and _ev_dugmesi.handle_touch(dokunma):
			return
		if dokunma.pressed and _parmak == -1:
			_dokunma_basladi(dokunma)
		elif not dokunma.pressed and dokunma.index == _parmak:
			_dokunma_bitti(dokunma)
		return
	var surukleme := event as InputEventScreenDrag
	if surukleme and surukleme.index == _parmak:
		_suruklendi(surukleme)


func _dokunma_basladi(dokunma: InputEventScreenTouch) -> void:
	_parmak = dokunma.index
	_bas_yeri = dokunma.position
	_son_y = dokunma.position.y
	_son_zaman = Time.get_ticks_usec()
	_kayiyor = false
	var akiyordu := absf(_hiz) > 150.0
	_hiz = 0.0
	if _ses_dugmesi.icinde_mi(dokunma.position):
		_ses_basili = true
		_ses_dugmesi.bas()
		return
	if _plus_icinde_mi(dokunma.position):
		_plus_basili = true
		_plus_dugmesi.create_tween().tween_property(_plus_dugmesi, "scale", Vector2(0.9, 0.9), 0.08)
		return
	if dokunma.position.y < _alan_ust():
		for sekme in _sekmeler:
			if sekme.get_global_rect().has_point(dokunma.position):
				_basili_sekme = sekme
				sekme.bas()
		return
	_surukleniyor = true
	# Akan listeyi durdurmak için yapılan dokunuş oyun açmaz
	if akiyordu:
		return
	for kart in _gorunen:
		if kart.get_global_rect().has_point(dokunma.position):
			_basili_kart = kart
			kart.bas()
			return


func _suruklendi(surukleme: InputEventScreenDrag) -> void:
	if not _kayiyor:
		if surukleme.position.distance_to(_bas_yeri) <= KAYMA_ESIGI:
			return
		_kayiyor = true
		_son_y = surukleme.position.y
		if _basili_kart:
			_basili_kart.iptal()
			_basili_kart = null
		if _basili_sekme:
			_basili_sekme.iptal()
			_basili_sekme = null
		if _ses_basili:
			_ses_basili = false
			_ses_dugmesi.iptal()
		if _plus_basili:
			_plus_basili = false
			_plus_birak()
	if not _surukleniyor:
		return
	var fark := _son_y - surukleme.position.y
	if _konum < 0.0 or _konum > _en_fazla:
		fark *= ESNEME
	_konum = clampf(_konum + fark, -EN_FAZLA_ESNEME, _en_fazla + EN_FAZLA_ESNEME)
	var simdi := Time.get_ticks_usec()
	var sure := maxf((simdi - _son_zaman) / 1000000.0, 0.004)
	_hiz = lerpf(_hiz, fark / sure, 0.6)
	_son_y = surukleme.position.y
	_son_zaman = simdi


func _dokunma_bitti(dokunma: InputEventScreenTouch) -> void:
	_parmak = -1
	_surukleniyor = false
	# Parmak durup bekledikten sonra kalktıysa liste akmaz
	if Time.get_ticks_usec() - _son_zaman > 90000:
		_hiz = 0.0
	_hiz = clampf(_hiz, -5000.0, 5000.0)
	if _ses_basili:
		_ses_basili = false
		if _ses_dugmesi.icinde_mi(dokunma.position):
			_ses_dugmesi.degistir()
		else:
			_ses_dugmesi.iptal()
	if _plus_basili:
		_plus_basili = false
		_plus_birak()
		if _plus_icinde_mi(dokunma.position):
			_plus_kapisini_ac()
	if _basili_sekme:
		var sekme := _basili_sekme
		_basili_sekme = null
		sekme.iptal()
		if sekme.get_global_rect().has_point(dokunma.position):
			_sekme_sec(sekme.kategori["id"])
	if _basili_kart:
		var kart := _basili_kart
		_basili_kart = null
		if kart.get_global_rect().has_point(dokunma.position):
			_oyunu_ac(kart)
		else:
			kart.iptal()


func _oyunu_ac(kart: Control) -> void:
	if kart.kilitli:
		_kilitli_karta_dokunuldu(kart)
		return
	_secildi = true
	_hiz = 0.0
	_son_sekme = _sekme
	_son_kaydirma = clampf(_konum, 0.0, _en_fazla)
	SesYoneticisi.efekt("dugme_tik")
	if OyunListesi.yeni_mi(kart.oyun):
		OyunListesi.acildi_isaretle(kart.oyun)
	kart.birak(SahneGecis.sahne_degistir.bind(kart.oyun["sahne"]))


func _plus_birak() -> void:
	_plus_dugmesi.create_tween().tween_property(_plus_dugmesi, "scale", Vector2.ONE, 0.15)


# Kilitli premium kart: oyun açılmaz; önce ebeveyn kapısı, geçilirse Bouncy Zoo Plus ekranı
func _kilitli_karta_dokunuldu(kart: Control) -> void:
	kart.iptal()
	_plus_kapisini_ac()


# Kilitli kart ve Plus düğmesi: önce ebeveyn kapısı, geçilirse Bouncy Zoo Plus ekranı
func _plus_kapisini_ac() -> void:
	_hiz = 0.0
	SesYoneticisi.efekt("dugme_tik")
	var kapi := EbeveynKapisi.ac(self)
	_ust_ekran = kapi
	kapi.gecildi.connect(_plus_ekranini_ac)
	kapi.kapandi.connect(func() -> void:
		if _ust_ekran == kapi:
			_ust_ekran = null)


func _plus_ekranini_ac() -> void:
	var ekran := PlusEkrani.ac(self)
	_ust_ekran = ekran
	ekran.kapandi.connect(func() -> void: _ust_ekran = null)


# Satın alma, geri yükleme ya da iade: kartların kilidi ve Plus başlığı yenilenir
func _premium_degisti(acik: bool) -> void:
	if _plus_dugmesi:
		_plus_dugmesi.visible = not acik
	for kart in _kartlar:
		kart.kilit_guncelle()
	_yerlestir()


# Düzen açılıştaki ekran boyutuna göre kurulur. Pencere sonradan büyür ya da küçülürse
# (ör. ilk açılışta oyun penceresi yerine oturunca) menü aynı sekme ve kaydırmayla yeniden kurulur.
func _boyut_degisti() -> void:
	if _yeniden_kurulacak:
		return
	_yeniden_kurulacak = true
	# Pencere yerine otursun diye kısa bekle (art arda gelen boyut değişiklikleri tek sefer sayılır)
	await get_tree().create_timer(0.2).timeout
	_yeniden_kurulacak = false
	if not is_inside_tree() or get_tree().current_scene != self or _secildi or _ust_ekran:
		return
	if get_viewport_rect().size.is_equal_approx(_ekran):
		return
	_son_sekme = _sekme
	_son_kaydirma = _konum
	get_tree().reload_current_scene()


# --- Her kare ---

func _process(delta: float) -> void:
	_zaman += delta
	_kaydirmayi_guncelle(delta)
	_icerik.position.y = -_konum
	_ust_golge.modulate.a = clampf(_konum / 40.0, 0.0, 1.0)
	for leke in _lekeler:
		var ev: Vector2 = leke.get_meta("ev")
		var faz: float = leke.get_meta("faz")
		leke.position = ev + Vector2(sin(_zaman * 0.07 + faz) * 60.0, cos(_zaman * 0.05 + faz) * 45.0)


# Momentum: sürtünmeyle yavaşlar. Uçlardan taşınca yay gibi geri döner (taşan hız çabuk söner).
func _kaydirmayi_guncelle(delta: float) -> void:
	if _surukleniyor:
		return
	var hedef := clampf(_konum, 0.0, _en_fazla)
	if _konum != hedef:
		_hiz *= exp(-delta * 18.0)
		_konum += _hiz * delta
		hedef = clampf(_konum, 0.0, _en_fazla)
		_konum = hedef + (_konum - hedef) * exp(-delta * 11.0)
		if absf(_konum - hedef) < 0.5 and absf(_hiz) < 20.0:
			_konum = hedef
			_hiz = 0.0
	elif _hiz != 0.0:
		_konum = clampf(_konum + _hiz * delta, -EN_FAZLA_ESNEME, _en_fazla + EN_FAZLA_ESNEME)
		_hiz *= exp(-delta * SURTUNME)
		if absf(_hiz) < 8.0:
			_hiz = 0.0
