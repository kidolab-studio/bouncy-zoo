extends Control
# Bouncy Zoo Plus ekranı (ebeveyne yönelik). Menüde kilitli premium karta dokunulunca ebeveyn
# kapısından (EbeveynKapisi) sonra açılır. Solda paketin kısa tanıtımı ve Plus oyunlarının resimli kutucukları
# (kart görselinin ortasındaki ana karakter ve oyunun adı), sağda altıgen
# uygulama simgesi, altında "Satın al" (Play'in verdiği yerel fiyatla) ve "Satın alımları geri yükle". Sonuç (Premium.sonuc) düğmelerin altında sade bir
# cümleyle yazılır. Açılır pencere, geri sayım ya da indirim baskısı yoktur.
# Sol üstteki geri düğmesi, Escape ve Android geri tuşu kapatır. Açıkken dokunmalar menüye gitmez.
#   var ekran := PlusEkrani.ac(self)      kendi CanvasLayer'ıyla eklenir; kapanınca "kapandi" yayılır

signal kapandi

const OyunListesi := preload("res://ana_menu/oyun_listesi.gd")
const GERI: Texture2D = preload("res://ortak/gorseller/geri.svg")
# Uygulama simgesinin katmanları (ortak/simge/simge_uret.py); icon.svg'deki gibi büyütülmeden, hayvanlar tam görünsün
const SIMGE_ARKA: Texture2D = preload("res://ortak/simge/arka_plan.svg")
const SIMGE_ON: Texture2D = preload("res://ortak/simge/on_plan.svg")
const KATMAN := 35
const YAZI := Color("3b2f6b")
const SOLUK := Color("6f6790")
const MOR := Color("7a5cd6")
const ACIK_MOR := Color("e4ddff")
const YESIL := Color("2f9e6a")
const KIRMIZI := Color("d9576b")
const ZAMAN_ASIMI := 30.0          # Play'den sonuç gelmezse düğmeler yeniden açılır
const DUGME_GENISLIGI := 420.0
const SIMGE_YUKSEKLIGI := 196.0     # altıgen simge (sivri ucu üstte); genişliği yüksekliğin √3/2'si
const SIMGE_KESIT := 0.8            # altıgenin yüksekliği simge resminin bu kadarını gösterir
const KUTU_GENISLIGI := 132.0       # Plus oyunlarının resimli kutucukları (5 sütun)
const KUTU_YUKSEKLIGI := 136.0
const KUTU_ARASI := 10.0
const KART_KESIT := 290.0           # geniş kart görselinin ortasından alınan genişlik (ana karakter)

const MESAJLAR := {
	"satin_alindi": "Teşekkürler! Bouncy Zoo Plus açıldı.",
	"geri_yuklendi": "Satın alma geri yüklendi.",
	"bekliyor": "Ödeme bekleniyor. Tamamlanınca oyunlar kendiliğinden açılır.",
	"iptal": "Satın alma tamamlanmadı.",
	"hata": "Bir sorun oldu. Lütfen daha sonra tekrar deneyin.",
	"baglanti_yok": "Google Play'e ulaşılamadı. İnternet bağlantısını kontrol edip tekrar deneyin.",
	"bulunamadi": "Bu Google hesabında Bouncy Zoo Plus bulunamadı.",
}

var _ekran := Vector2(1280, 720)
var _geri: Control
var _simge: Control
var _al: Panel
var _al_yazi: Label
var _fiyat_yazi: Label
var _geri_yukle: Panel
var _durum: Label
var _bekliyor := false
var _bekleme := 0.0
var _onceki_geri := Callable()
var _kapaniyor := false
var acik_basta := false            # ekran açılırken paket açık mıydı (kapanınca menü yenilensin diye)


static func ac(sahip: Node) -> Control:
	var katman := CanvasLayer.new()
	katman.layer = KATMAN
	var ekran: Control = load("res://ana_menu/plus_ekrani.gd").new()
	katman.add_child(ekran)
	sahip.add_child(katman)
	return ekran


func _ready() -> void:
	_ekran = get_viewport_rect().size
	size = _ekran
	mouse_filter = Control.MOUSE_FILTER_STOP
	acik_basta = Premium.acik_mi()
	var zemin := ColorRect.new()
	zemin.color = Color("fbf8ff")
	zemin.size = _ekran
	zemin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(zemin)
	var alan := EkranYardimcisi.tasarim_alani()
	var sol := maxf(alan.position.x + 60.0, EkranYardimcisi.kenar_payi(SIDE_LEFT, 40.0))
	var sag := minf(alan.end.x - 60.0, _ekran.x - EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0))
	var ust := alan.position.y
	_basligi_olustur(sol, ust)
	# Sol sütun düğmelerin soluna kadar (DUGME_GENISLIGI + 40 boşluk)
	_tanitimi_olustur(sol, ust, sag - DUGME_GENISLIGI - 40.0 - sol)
	_simgeyi_olustur(sag, ust)
	_dugmeleri_olustur(sag, ust)
	Premium.sonuc.connect(_sonuc_geldi)
	Premium.degisti.connect(_degisti)
	_durumu_guncelle()
	_onceki_geri = SahneGecis.geri_yakalayici
	SahneGecis.geri_yakalayici = kapat
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func _basligi_olustur(sol: float, ust: float) -> void:
	_geri = Control.new()
	_geri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_geri.size = Vector2(88, 88)
	_geri.position = Vector2(EkranYardimcisi.kenar_payi(SIDE_LEFT, 36.0), ust + 30.0)
	_geri.draw.connect(_geri_ciz)
	add_child(_geri)
	var baslik := _etiket("Bouncy Zoo Plus", 56, YAZI, Vector2(sol + 90.0, ust + 30.0), Vector2(640, 88))
	baslik.theme_type_variation = &"Baslik"
	baslik.add_theme_font_size_override("font_size", 56)
	baslik.add_theme_constant_override("shadow_offset_y", 3)
	_etiket(tr("Ebeveynler için"), 26, SOLUK, Vector2(sol + 94.0, ust + 112.0), Vector2(600, 36))


func _tanitimi_olustur(sol: float, ust: float, genislik: float) -> void:
	var premium := OyunListesi.OYUNLAR.filter(func(o: Dictionary) -> bool: return o.get("premium", false))
	var maddeler := [
		tr("%d yeni, uzun ve zengin oyun") % premium.size(),
		tr("Reklam yok; tek seferlik ödeme, abonelik yok"),
		tr("Ücretsiz oyunların hepsi ücretsiz kalır"),
		tr("Ödeme Google Play üzerinden yapılır"),
		tr("Ödeme bilgilerinizi biz görmeyiz"),
	]
	var y := ust + 160.0
	for madde: String in maddeler:
		var nokta := _etiket("•", 26, MOR, Vector2(sol, y), Vector2(24, 36))
		nokta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var yazi := _etiket(madde, 25, YAZI, Vector2(sol + 30.0, y), Vector2(genislik - 30.0, 36))
		yazi.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		y += 38.0
	y += 6.0
	_etiket(tr("Plus oyunları"), 25, SOLUK, Vector2(sol, y), Vector2(genislik, 36))
	y += 40.0
	# Her oyun için resimli kutucuk: kart görselinin ortası (oyunun ana karakteri) ve altında adı, 5 sütun x 2 satır
	var kutu := Vector2(minf(KUTU_GENISLIGI, (genislik - 4.0 * KUTU_ARASI) / 5.0), KUTU_YUKSEKLIGI)
	for i in premium.size():
		var konum := Vector2(sol + (i % 5) * (kutu.x + KUTU_ARASI), y + (i / 5) * (kutu.y + KUTU_ARASI))
		_oyun_kutusu(premium[i], konum, kutu)


func _oyun_kutusu(oyun: Dictionary, konum: Vector2, olcu: Vector2) -> void:
	var kutu := Panel.new()
	var stil := StyleBoxFlat.new()
	stil.bg_color = OyunListesi.renk(oyun)
	stil.set_corner_radius_all(20)
	stil.anti_aliasing = true
	kutu.add_theme_stylebox_override("panel", stil)
	kutu.position = konum
	kutu.size = olcu
	kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kutu)
	var resim := TextureRect.new()
	resim.texture = _kart_ortasi(oyun)
	resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	resim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	resim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resim.position = Vector2(4, 4)
	resim.size = Vector2(olcu.x - 8.0, olcu.y - 54.0)
	resim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kutu.add_child(resim)
	var ad := _etiket(tr(oyun["ad"]), 17, YAZI, Vector2(4, olcu.y - 52.0), Vector2(olcu.x - 8.0, 48), kutu)
	ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ad.add_theme_constant_override("line_spacing", -4)
	ad.size = Vector2(olcu.x - 8.0, 48)          # satır kaydırma açılmadan önce uzun ada göre genişlemişti


# Geniş kart görselinin (1200x180) ortası: oyunun ana karakteri orada durur (svg_uret.py GENIS_KARTLAR)
func _kart_ortasi(oyun: Dictionary) -> Texture2D:
	var kart: Texture2D = load("res://ana_menu/kartlar/" + oyun["kart"])
	var olcek := kart.get_width() / 1200.0
	var parca := AtlasTexture.new()
	parca.atlas = kart
	parca.region = Rect2(Vector2(600.0 - KART_KESIT / 2.0, 0.0) * olcek, Vector2(KART_KESIT, 180.0) * olcek)
	return parca


func _simgeyi_olustur(sag: float, ust: float) -> void:
	_simge = Control.new()
	_simge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_simge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_simge.size = Vector2(SIMGE_YUKSEKLIGI * sqrt(3.0) / 2.0, SIMGE_YUKSEKLIGI)
	_simge.position = Vector2(sag - DUGME_GENISLIGI / 2.0 - _simge.size.x / 2.0, ust + 22.0)
	_simge.draw.connect(_simge_ciz)
	add_child(_simge)


func _dugmeleri_olustur(sag: float, ust: float) -> void:
	var genislik := DUGME_GENISLIGI
	var x := sag - genislik
	_al = _dugme(Vector2(x, ust + 238.0), Vector2(genislik, 136), MOR, MOR)
	_al_yazi = _etiket(tr("Satın al"), 44, Color.WHITE, Vector2(0, 18), Vector2(genislik, 60), _al)
	_al_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fiyat_yazi = _etiket("", 30, Color(1, 1, 1, 0.92), Vector2(0, 74), Vector2(genislik, 44), _al)
	_fiyat_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_geri_yukle = _dugme(Vector2(x, ust + 394.0), Vector2(genislik, 96), Color.WHITE, MOR)
	var yazi := _etiket(tr("Satın alımları geri yükle"), 28, YAZI, Vector2.ZERO, _geri_yukle.size, _geri_yukle)
	yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_durum = _etiket("", 24, SOLUK, Vector2(x, ust + 506.0), Vector2(genislik, 160))
	_durum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_durum.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_durum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _dugme(konum: Vector2, olcu: Vector2, dolgu: Color, cerceve: Color) -> Panel:
	var dugme := Panel.new()
	var stil := StyleBoxFlat.new()
	stil.bg_color = dolgu
	stil.border_color = cerceve
	stil.set_border_width_all(4)
	stil.set_corner_radius_all(30)
	stil.shadow_color = Color(MOR, 0.25)
	stil.shadow_size = 6
	stil.shadow_offset = Vector2(0, 4)
	stil.anti_aliasing = true
	dugme.add_theme_stylebox_override("panel", stil)
	dugme.position = konum
	dugme.size = olcu
	dugme.pivot_offset = olcu / 2.0
	dugme.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dugme)
	return dugme


func _etiket(metin: String, boyut: int, renk: Color, konum: Vector2, olcu: Vector2, ebeveyn: Control = null) -> Label:
	var etiket := Label.new()
	etiket.text = metin
	etiket.add_theme_font_size_override("font_size", boyut)
	etiket.add_theme_color_override("font_color", renk)
	etiket.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiket.position = konum
	etiket.size = olcu
	etiket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(ebeveyn if ebeveyn else self).add_child(etiket)
	return etiket


func _geri_ciz() -> void:
	var orta := _geri.size / 2.0
	Cizim.daire(_geri, orta, 40.0, Color.WHITE)
	_geri.draw_arc(orta, 40.0, 0.0, TAU, 48, YAZI, 5.0, true)
	_geri.draw_texture_rect(GERI, Rect2(orta - Vector2(22, 22), Vector2(44, 44)), false)


# Simge: gölge, beyaz çerçeve ve içinde simgenin arka ve ön planı (kare resmin kenarları kırpılır)
func _simge_ciz() -> void:
	var orta := _simge.size / 2.0
	var yari := SIMGE_YUKSEKLIGI / 2.0
	_simge.draw_colored_polygon(_altigen(orta + Vector2(0, 6), yari, 22.0), Color(MOR, 0.25))
	_simge.draw_colored_polygon(_altigen(orta, yari, 22.0), Color.WHITE)
	var ic := _altigen(orta, yari - 7.0, 17.0)
	var uv := PackedVector2Array()
	for nokta in ic:
		uv.append(Vector2(0.5, 0.5) + (nokta - orta) / (SIMGE_YUKSEKLIGI / SIMGE_KESIT))
	_simge.draw_colored_polygon(ic, Color.WHITE, uv, SIMGE_ARKA)
	_simge.draw_colored_polygon(ic, Color.WHITE, uv, SIMGE_ON)


# Köşeleri yuvarlatılmış altıgen (sivri ucu üstte). yari: merkezden sivri uca uzaklık, kose: köşe yarıçapı.
func _altigen(orta: Vector2, yari: float, kose: float) -> PackedVector2Array:
	var noktalar := PackedVector2Array()
	var ic_yari := yari - kose / sin(PI / 3.0)
	for i in 6:
		var aci := -PI / 2.0 + i * PI / 3.0
		var koseden := orta + Vector2.from_angle(aci) * ic_yari
		for j in 7:
			noktalar.append(koseden + Vector2.from_angle(aci + (j / 6.0 - 0.5) * PI / 3.0) * kose)
	return noktalar


# --- Durum ---

func _durumu_guncelle() -> void:
	var acik := Premium.acik_mi()
	_al.visible = not acik
	_geri_yukle.visible = not acik
	var fiyat := Premium.fiyat()
	_fiyat_yazi.text = fiyat
	_fiyat_yazi.visible = not fiyat.is_empty()
	_al_yazi.position.y = 18.0 if _fiyat_yazi.visible else 38.0
	var soluk := 0.5 if _bekliyor else 1.0
	_al.modulate.a = soluk
	_geri_yukle.modulate.a = soluk
	if acik and not _bekliyor:
		_durum_yaz(tr("Bouncy Zoo Plus açık. Teşekkürler!"), YESIL)
		_durum.position.y = _al.position.y + 40.0


func _durum_yaz(metin: String, renk: Color) -> void:
	_durum.text = metin
	_durum.add_theme_color_override("font_color", renk)


func _sonuc_geldi(tur: String) -> void:
	_bekliyor = false
	var renk := SOLUK
	if tur in ["satin_alindi", "geri_yuklendi"]:
		renk = YESIL
		SesYoneticisi.efekt("basari")
	elif tur in ["hata", "baglanti_yok"]:
		renk = KIRMIZI
	_durumu_guncelle()
	_durum_yaz(tr(MESAJLAR.get(tur, MESAJLAR["hata"])), renk)


func _degisti(_acik: bool) -> void:
	_durumu_guncelle()


func _islem_baslat(geri_yukleme: bool) -> void:
	if _bekliyor:
		return
	SesYoneticisi.efekt("dugme_tik")
	_bekliyor = true
	_bekleme = 0.0
	_durumu_guncelle()
	if geri_yukleme:
		_durum_yaz(tr("Kontrol ediliyor…"), SOLUK)
		Premium.geri_yukle()
	else:
		_durum_yaz(tr("Google Play açılıyor…"), SOLUK)
		Premium.satin_al()


func _process(delta: float) -> void:
	if _bekliyor:
		_bekleme += delta
		if _bekleme > ZAMAN_ASIMI:
			_bekliyor = false
			_durumu_guncelle()
			_durum_yaz("", SOLUK)


# --- Kapatma ---

func kapat() -> void:
	if _kapaniyor:
		return
	_kapaniyor = true
	SahneGecis.geri_yakalayici = _onceki_geri
	Premium.sonuc.disconnect(_sonuc_geldi)
	Premium.degisti.disconnect(_degisti)
	SesYoneticisi.efekt("geri")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	tween.tween_callback(kapandi.emit)
	tween.tween_callback(get_parent().queue_free)


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	var tus := event as InputEventKey
	if tus and tus.keycode == KEY_ESCAPE:
		return                                   # SahneGecis'e gitsin (geri_yakalayici kapatır)
	get_viewport().set_input_as_handled()
	if _kapaniyor:
		return
	var dokunma := event as InputEventScreenTouch
	if not dokunma or not dokunma.pressed:
		return
	var nokta := dokunma.position
	if _geri.get_global_rect().grow(18.0).has_point(nokta):
		kapat()
	elif _al.visible and _al.get_global_rect().has_point(nokta):
		_bas(_al)
		_islem_baslat(false)
	elif _geri_yukle.visible and _geri_yukle.get_global_rect().has_point(nokta):
		_bas(_geri_yukle)
		_islem_baslat(true)


func _bas(dugme: Control) -> void:
	dugme.scale = Vector2(0.95, 0.95)
	create_tween().tween_property(dugme, "scale", Vector2.ONE, 0.14)
