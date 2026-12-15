extends Control
# Ebeveyn paneli: ana sayfadaki ebeveyn düğmesinden, ebeveyn kapısı (yazılı işlem sorusu) geçilince açılır.
# Yetişkine yönelik, yazılı ekran. 2x2 büyük kart:
#   Bouncy Zoo Plus      Plus ekranı (plus_ekrani.gd): satın al, satın alımları geri yükle
#   İlerlemeyi sıfırla   lisanslar.gd ILERLEME sayfası
#   Lisanslar            lisanslar.gd LISANSLAR sayfası
#   Gizlilik             lisanslar.gd GIZLILIK sayfası
# Alt sayfa açıkken dokunmalar panele gitmez; alt sayfa kapanınca panele dönülür. Sol üstteki geri düğmesi, Escape
# ve Android geri tuşu paneli kapatır (ana sayfaya dönülür). Kapı zaten geçildiği için Plus ekranı yeniden sormaz.
#   var panel := EbeveynPaneli.new(); add_child(panel); panel.kapandi.connect(...)

signal kapandi

const Lisanslar := preload("res://ana_menu/lisanslar.gd")
const PlusEkrani := preload("res://ana_menu/plus_ekrani.gd")
const OyunKarti := preload("res://ana_menu/oyun_karti.gd")
const OyunListesi := preload("res://ana_menu/oyun_listesi.gd")
const GERI: Texture2D = preload("res://ortak/gorseller/geri.svg")
const YILDIZ: Texture2D = preload("res://ana_menu/gorseller/yildiz.svg")
const BILGI: Texture2D = preload("res://ana_menu/gorseller/bilgi.svg")
const YAZI := Color("3b2f6b")
const SOLUK := Color("6f6790")
const KENAR := 60.0
const KART_ARASI := 30.0
const KART_YUKSEKLIGI := 190.0

const PLUS := "plus"
const KARTLAR := [
	# [kimlik, başlık, açıklama, simge zemini]
	[PLUS, "Bouncy Zoo Plus", "", Color("ffe0ea")],
	[Lisanslar.ILERLEME, "İlerlemeyi sıfırla", "Bir oyunun bölümlerini ve kupasını siler", Color("fff1c9")],
	[Lisanslar.LISANSLAR, "Lisanslar", "Oyun motoru, yazı tipi ve seslerin lisansları", Color("ece6ff")],
	[Lisanslar.GIZLILIK, "Gizlilik", "Hangi bilgilerin nerede tutulduğu", Color("dcf5e8")],
]

var _ekran := Vector2(1280, 720)
var _geri: Control
var _kartlar := {}                    # kimlik → kart (Panel)
var _plus_aciklama: Label
var alt_ekran: Control = null         # açık alt sayfa (Lisanslar ya da Plus ekranı; testler okur)
var _onceki_geri := Callable()
var _kapaniyor := false


func _ready() -> void:
	_ekran = get_viewport_rect().size
	size = _ekran
	mouse_filter = Control.MOUSE_FILTER_STOP
	var zemin := ColorRect.new()
	zemin.color = Color("fbf8ff")
	zemin.size = _ekran
	zemin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(zemin)
	var alan := EkranYardimcisi.tasarim_alani()
	var pay := maxf(maxf(EkranYardimcisi.kenar_payi(SIDE_LEFT, KENAR), EkranYardimcisi.kenar_payi(SIDE_RIGHT, KENAR)),
		alan.position.x + KENAR)
	_basligi_olustur(alan.position.y)
	_kartlari_olustur(pay, alan.position.y + 170.0)
	Premium.degisti.connect(_plus_guncelle)
	_plus_guncelle(Premium.acik_mi())
	_onceki_geri = SahneGecis.geri_yakalayici
	SahneGecis.geri_yakalayici = kapat
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func _basligi_olustur(ust: float) -> void:
	_geri = Control.new()
	_geri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_geri.size = Vector2(88, 88)
	_geri.position = Vector2(EkranYardimcisi.kenar_payi(SIDE_LEFT, 36.0), ust + 30.0)
	_geri.pivot_offset = _geri.size / 2.0
	_geri.draw.connect(_geri_ciz)
	add_child(_geri)
	# Başlık geri düğmesinin hemen yanında (geniş ekranda kartlara değil düğmeye hizalı)
	var x := _geri.position.x + 116.0
	var baslik := _etiket("Ebeveynler", 56, YAZI, Vector2(x, ust + 30.0), Vector2(640, 88))
	baslik.theme_type_variation = &"Baslik"
	baslik.add_theme_font_size_override("font_size", 56)
	baslik.add_theme_constant_override("shadow_offset_y", 3)
	_etiket("Satın alma ve ayarlar yalnızca yetişkinler için", 26, SOLUK, Vector2(x + 4.0, ust + 112.0), Vector2(900, 36))


func _geri_ciz() -> void:
	var orta := _geri.size / 2.0
	Cizim.daire(_geri, orta, 40.0, Color.WHITE)
	_geri.draw_arc(orta, 40.0, 0.0, TAU, 48, YAZI, 5.0, true)
	_geri.draw_texture_rect(GERI, Rect2(orta - Vector2(22, 22), Vector2(44, 44)), false)


# 2x2 kart: solda renkli daire içinde simge, sağda başlık ve kısa açıklama
func _kartlari_olustur(sol: float, ust: float) -> void:
	var genislik := (_ekran.x - 2.0 * sol - KART_ARASI) / 2.0
	for i in KARTLAR.size():
		var bilgi: Array = KARTLAR[i]
		var kart := Panel.new()
		kart.name = "Kart_" + bilgi[0]
		kart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kart.position = Vector2(sol + (i % 2) * (genislik + KART_ARASI), ust + (i / 2) * (KART_YUKSEKLIGI + KART_ARASI))
		kart.size = Vector2(genislik, KART_YUKSEKLIGI)
		kart.pivot_offset = kart.size / 2.0
		kart.add_theme_stylebox_override("panel", _kart_stili())
		add_child(kart)
		var daire := Control.new()
		daire.mouse_filter = Control.MOUSE_FILTER_IGNORE
		daire.size = Vector2(120, 120)
		daire.position = Vector2(30, (KART_YUKSEKLIGI - 120.0) / 2.0)
		daire.draw.connect(func() -> void: Cizim.daire(daire, daire.size / 2.0, 60.0, bilgi[3]))
		kart.add_child(daire)
		daire.add_child(_simge(bilgi[0]))
		var yazi_sol := 176.0
		_etiket(bilgi[1], 34, YAZI, Vector2(yazi_sol, 40), Vector2(genislik - yazi_sol - 24.0, 48), kart) \
			.theme_type_variation = &"KartYazisi"
		var aciklama := _etiket(bilgi[2], 23, SOLUK, Vector2(yazi_sol, 92), Vector2(genislik - yazi_sol - 24.0, 70), kart, true)
		aciklama.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		if bilgi[0] == PLUS:
			_plus_aciklama = aciklama
		_kartlar[bilgi[0]] = kart


func _kart_stili() -> StyleBoxFlat:
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color.WHITE
	stil.set_corner_radius_all(28)
	stil.set_border_width_all(3)
	stil.border_color = Color("e4ddff")
	stil.shadow_color = Color(0.35, 0.25, 0.55, 0.12)
	stil.shadow_size = 10
	stil.shadow_offset = Vector2(0, 5)
	stil.anti_aliasing_size = 1.2
	return stil


# Kartın simgesi: Plus yıldız, ilerleme kupa, lisanslar bilgi, gizlilik kilit
func _simge(kimlik: String) -> Control:
	if kimlik == Lisanslar.GIZLILIK:
		var kilit := OyunKarti.kilit_simgesi(2.0)
		kilit.position = (Vector2(120, 120) - kilit.custom_minimum_size) / 2.0
		kilit.size = kilit.custom_minimum_size
		return kilit
	var doku: Texture2D = {PLUS: YILDIZ, Lisanslar.ILERLEME: OyunBitti.KUPA, Lisanslar.LISANSLAR: BILGI}[kimlik]
	var simge := TextureRect.new()
	simge.texture = doku
	simge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	simge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	simge.position = Vector2(26, 26)
	simge.size = Vector2(68, 68)
	simge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return simge


# kaydir: satır kaydırma yazıdan önce açılır (sonradan açılırsa etiket tek satıra göre genişlemiş kalır)
func _etiket(metin: String, boyut: int, renk: Color, konum: Vector2, olcu: Vector2, ebeveyn: Control = null,
		kaydir := false) -> Label:
	var etiket := Label.new()
	if kaydir:
		etiket.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiket.text = metin
	etiket.add_theme_font_size_override("font_size", boyut)
	etiket.add_theme_color_override("font_color", renk)
	etiket.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiket.position = konum
	etiket.size = olcu
	(ebeveyn if ebeveyn else self).add_child(etiket)
	return etiket


func _plus_guncelle(acik: bool) -> void:
	var premium := OyunListesi.OYUNLAR.filter(func(o: Dictionary) -> bool: return o.get("premium", false))
	_plus_aciklama.text = tr("Açık. Teşekkürler!") if acik else tr("%d oyun daha: satın al ya da geri yükle") % premium.size()


# --- Alt sayfalar ---

func ac(kimlik: String) -> void:
	SesYoneticisi.efekt("dugme_tik")
	if kimlik == PLUS:
		alt_ekran = PlusEkrani.ac(self)
	else:
		alt_ekran = Lisanslar.new()
		alt_ekran.sayfa = kimlik
		add_child(alt_ekran)
	alt_ekran.kapandi.connect(func() -> void: alt_ekran = null)


# --- Kapatma ---

func kapat() -> void:
	if _kapaniyor:
		return
	_kapaniyor = true
	SahneGecis.geri_yakalayici = _onceki_geri
	Premium.degisti.disconnect(_plus_guncelle)
	SesYoneticisi.efekt("geri")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	tween.tween_callback(kapandi.emit)
	tween.tween_callback(queue_free)


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if _kapaniyor or alt_ekran != null:
		return
	var dokunma := event as InputEventScreenTouch
	if not dokunma or not dokunma.pressed:
		return
	var nokta := dokunma.position
	if _geri.get_global_rect().grow(18.0).has_point(nokta):
		kapat()
		return
	for kimlik: String in _kartlar:
		var kart: Control = _kartlar[kimlik]
		if kart.get_global_rect().has_point(nokta):
			kart.scale = Vector2(0.96, 0.96)
			create_tween().tween_property(kart, "scale", Vector2.ONE, 0.14)
			ac(kimlik)
			return
