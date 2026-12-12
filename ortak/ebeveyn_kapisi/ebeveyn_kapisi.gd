class_name EbeveynKapisi
extends Control
# Ebeveyn kapısı: satın alma gibi yetişkine ait ekranların önünde durur (Google Play Aileler politikası; ROADMAP.md
# bölüm 2). Ekranın ortasındaki kartta yazıyla verilen iki basamaklı bir işlem sorulur ("Yetmiş iki eksi on beş
# kaç?"); cevap sayı tuşlarıyla yazılıp onay tuşuna basılır. Okuma bilmeyen çocuk soruyu çözemez, tahmin etmesi de
# pratik değildir. Yanlış cevapta kutu sallanır ve yeni bir soru gelir (ceza yok). Soru her açılışta değişir.
#   var kapi := EbeveynKapisi.ac(self)        sahibin altına kendi CanvasLayer'ıyla eklenir
#   kapi.gecildi.connect(...)                 doğru cevap: kapı kapanır, sonra yayılır
#   kapi.kapandi.connect(...)                 kapandı (geçilse de geçilmese de, en son yayılır)
# Sol üstteki kapat düğmesi, Escape ve Android geri tuşu kapıyı geçmeden kapatır. Açıkken dokunmalar alttaki
# ekrana gitmez. Sayılar cihaz Türkçe ise Türkçe, değilse İngilizce yazılır.

signal gecildi
signal kapandi

const KATMAN := 40
const KART := Vector2(1040, 580)
const TUS := Vector2(124, 100)
const TUS_ARASI := 14.0
const YAZI := Color("3b2f6b")
const SOLUK := Color("6f6790")
const MOR := Color("7a5cd6")
const ACIK_MOR := Color("e4ddff")
const KIRMIZI := Color("d9576b")
const GERI: Texture2D = preload("res://ortak/gorseller/geri.svg")
const SIL := "sil"
const TAMAM := "tamam"
const EN_UZUN := 3

const TR_BIRLER := ["", "bir", "iki", "üç", "dört", "beş", "altı", "yedi", "sekiz", "dokuz"]
const TR_ONLAR := ["", "on", "yirmi", "otuz", "kırk", "elli", "altmış", "yetmiş", "seksen", "doksan"]
const EN_BIRLER := ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
const EN_ONLU := ["ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen",
		"eighteen", "nineteen"]
const EN_ONLAR := ["", "ten", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]

var cevap := 0                    # doğru cevap (testler okur)
var yazilan := ""
var _soru: Label
var _uyari: Label
var _kutu: Panel
var _kutu_yazi: Label
var _kart: Panel
var _kapat: Control
var _tuslar := {}                 # Panel → "0".."9" / SIL / TAMAM
var _onceki_geri := Callable()
var _kapaniyor := false
var _gecti := false


static func ac(sahip: Node) -> EbeveynKapisi:
	var katman := CanvasLayer.new()
	katman.layer = KATMAN
	var kapi := EbeveynKapisi.new()
	katman.add_child(kapi)
	sahip.add_child(katman)
	return kapi


# Sayının yazıyla okunuşu (0-99)
static func yaziyla(sayi: int, turkce: bool) -> String:
	var onlar := sayi / 10
	var birler := sayi % 10
	if turkce:
		if sayi == 0:
			return "sıfır"
		return (TR_ONLAR[onlar] + " " + TR_BIRLER[birler]).strip_edges()
	if sayi == 0:
		return "zero"
	if onlar == 1:
		return EN_ONLU[birler]
	if onlar == 0:
		return EN_BIRLER[birler]
	return EN_ONLAR[onlar] + ("-" + EN_BIRLER[birler] if birler else "")


func _ready() -> void:
	var ekran := get_viewport_rect().size
	size = ekran
	mouse_filter = Control.MOUSE_FILTER_STOP
	var perde := ColorRect.new()
	perde.color = Color(0.13, 0.09, 0.26, 0.62)
	perde.size = ekran
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(perde)
	_karti_olustur(ekran)
	yeni_soru()
	_onceki_geri = SahneGecis.geri_yakalayici
	SahneGecis.geri_yakalayici = kapat
	modulate.a = 0.0
	_kart.scale = Vector2(0.92, 0.92)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.18)
	tween.tween_property(_kart, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _karti_olustur(ekran: Vector2) -> void:
	_kart = Panel.new()
	_kart.add_theme_stylebox_override("panel", _kutu_stili(Color("fbf8ff"), ACIK_MOR, 36, 4))
	_kart.size = KART
	_kart.position = ((ekran - KART) / 2.0).round()
	_kart.pivot_offset = KART / 2.0
	_kart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_kart)

	var sol_genislik := KART.x - _tus_takimi_boyu().x - 96.0
	var baslik := _etiket("Ebeveyn onayı", 40, YAZI, Vector2(130, 46), Vector2(sol_genislik - 90, 60))
	baslik.theme_type_variation = &"Baslik"
	baslik.add_theme_font_size_override("font_size", 44)
	baslik.add_theme_constant_override("shadow_offset_y", 3)
	_etiket("Devam etmek için soruyu yanıtlayın.", 26, SOLUK, Vector2(48, 128), Vector2(sol_genislik, 40))
	_soru = _etiket("", 46, YAZI, Vector2(48, 186), Vector2(sol_genislik, 150))
	_soru.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_soru.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	_kutu = Panel.new()
	_kutu.add_theme_stylebox_override("panel", _kutu_stili(Color.WHITE, MOR, 22, 4))
	_kutu.size = Vector2(260, 104)
	_kutu.position = Vector2(48, 360)
	_kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kart.add_child(_kutu)
	_kutu_yazi = _etiket("", 58, YAZI, Vector2.ZERO, _kutu.size, _kutu)
	_kutu_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_uyari = _etiket("", 24, KIRMIZI, Vector2(48, 480), Vector2(sol_genislik, 70))
	_uyari.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# Kapat düğmesi (Lisanslar ekranının geri düğmesiyle aynı görünüm)
	_kapat = Control.new()
	_kapat.size = Vector2(88, 88)
	_kapat.position = Vector2(30, 32)
	_kapat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kapat.draw.connect(_kapat_ciz)
	_kart.add_child(_kapat)

	# Sayı tuşları: 1 2 3 / 4 5 6 / 7 8 9 / ⌫ 0 ✓
	var sira := ["1", "2", "3", "4", "5", "6", "7", "8", "9", SIL, "0", TAMAM]
	var baslangic := Vector2(KART.x - _tus_takimi_boyu().x - 48.0, (KART.y - _tus_takimi_boyu().y) / 2.0)
	for i in sira.size():
		var deger: String = sira[i]
		var tus := Panel.new()
		var dolgu := MOR if deger == TAMAM else Color.WHITE
		tus.add_theme_stylebox_override("panel", _kutu_stili(dolgu, MOR, 24, 3))
		tus.size = TUS
		tus.position = baslangic + Vector2(i % 3, i / 3) * (TUS + Vector2(TUS_ARASI, TUS_ARASI))
		tus.pivot_offset = TUS / 2.0
		tus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_kart.add_child(tus)
		if deger == SIL or deger == TAMAM:
			var simge := Control.new()
			simge.size = TUS
			simge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			simge.draw.connect(_simge_ciz.bind(simge, deger))
			tus.add_child(simge)
		else:
			var yazi := _etiket(deger, 46, YAZI, Vector2.ZERO, TUS, tus)
			yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tuslar[tus] = deger


func _tus_takimi_boyu() -> Vector2:
	return Vector2(TUS.x * 3 + TUS_ARASI * 2, TUS.y * 4 + TUS_ARASI * 3)


func _etiket(metin: String, boyut: int, renk: Color, konum: Vector2, olcu: Vector2, ebeveyn: Control = null) -> Label:
	var etiket := Label.new()
	etiket.text = metin
	etiket.add_theme_font_size_override("font_size", boyut)
	etiket.add_theme_color_override("font_color", renk)
	etiket.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiket.position = konum
	etiket.size = olcu
	etiket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(ebeveyn if ebeveyn else _kart).add_child(etiket)
	return etiket


func _kutu_stili(dolgu: Color, cerceve: Color, yaricap: int, kalinlik: int) -> StyleBoxFlat:
	var stil := StyleBoxFlat.new()
	stil.bg_color = dolgu
	stil.border_color = cerceve
	stil.set_border_width_all(kalinlik)
	stil.set_corner_radius_all(yaricap)
	stil.anti_aliasing = true
	return stil


# Sil: sola bakan etiket biçiminde çarpı; tamam: onay işareti
func _simge_ciz(simge: Control, deger: String) -> void:
	var o := simge.size / 2.0
	if deger == TAMAM:
		simge.draw_polyline(PackedVector2Array([o + Vector2(-22, 2), o + Vector2(-7, 17), o + Vector2(22, -15)]),
				Color.WHITE, 9.0, true)
		return
	var govde := PackedVector2Array([o + Vector2(-34, 0), o + Vector2(-16, -22), o + Vector2(30, -22),
			o + Vector2(30, 22), o + Vector2(-16, 22), o + Vector2(-34, 0)])
	simge.draw_polyline(govde, YAZI, 5.0, true)
	simge.draw_line(o + Vector2(-2, -9), o + Vector2(16, 9), YAZI, 5.0, true)
	simge.draw_line(o + Vector2(16, -9), o + Vector2(-2, 9), YAZI, 5.0, true)


func _kapat_ciz() -> void:
	var orta := _kapat.size / 2.0
	_kapat.draw_circle(orta, 40.0, Color.WHITE)
	_kapat.draw_arc(orta, 40.0, 0.0, TAU, 48, YAZI, 5.0, true)
	_kapat.draw_texture_rect(GERI, Rect2(orta - Vector2(22, 22), Vector2(44, 44)), false)


# --- Soru ---

func yeni_soru() -> void:
	var turkce := TranslationServer.get_locale().begins_with("tr")
	var a: int
	var b: int
	var metin: String
	if randi() % 2 == 0:
		# Çıkarma: iki basamaklı, onluk bozmalı, sonuç en az 10
		b = randi_range(12, 39)
		a = randi_range(b + 10, 98)
		while a % 10 >= b % 10 or b % 10 == 0:
			b = randi_range(12, 39)
			a = randi_range(b + 10, 98)
		cevap = a - b
		metin = tr("%s eksi %s kaç?")
	else:
		# Toplama: iki basamaklı, eldeli, sonuç 99'u geçmez
		a = randi_range(21, 69)
		b = randi_range(12, 29)
		while a + b > 99 or a % 10 + b % 10 < 10:
			a = randi_range(21, 69)
			b = randi_range(12, 29)
		cevap = a + b
		metin = tr("%s artı %s kaç?")
	metin = metin % [yaziyla(a, turkce), yaziyla(b, turkce)]
	_soru.text = metin.substr(0, 1).to_upper() + metin.substr(1)
	yazilan = ""
	_kutu_yazi.text = ""


func tusa_bas(deger: String) -> void:
	if _kapaniyor:
		return
	if deger == SIL:
		yazilan = yazilan.left(-1)
	elif deger == TAMAM:
		_dene()
		return
	elif yazilan.length() < EN_UZUN:
		yazilan += deger
	_uyari.text = ""
	_kutu_yazi.text = yazilan
	SesYoneticisi.efekt("dugme_tik")


func _dene() -> void:
	if yazilan.is_empty():
		return
	if int(yazilan) == cevap:
		SesYoneticisi.efekt("ding")
		_gecti = true
		kapat()
		return
	SesYoneticisi.efekt("yumusak_hayir")
	_uyari.text = tr("Olmadı. Yeni bir soru deneyin.")
	var x := _kutu.position.x
	var tween := create_tween()
	for kayma in [14.0, -12.0, 8.0, -4.0, 0.0]:
		tween.tween_property(_kutu, "position:x", x + kayma, 0.05)
	yeni_soru()


# --- Kapatma ---

func kapat() -> void:
	if _kapaniyor:
		return
	_kapaniyor = true
	SahneGecis.geri_yakalayici = _onceki_geri
	if not _gecti:
		SesYoneticisi.efekt("geri")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	tween.tween_callback(_bitir)


func _bitir() -> void:
	if _gecti:
		gecildi.emit()
	kapandi.emit()
	get_parent().queue_free()


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if _kapaniyor:
		get_viewport().set_input_as_handled()
		return
	var tus := event as InputEventKey
	if tus and tus.pressed and not tus.echo:
		if tus.keycode >= KEY_0 and tus.keycode <= KEY_9:
			tusa_bas(str(tus.keycode - KEY_0))
		elif tus.keycode >= KEY_KP_0 and tus.keycode <= KEY_KP_9:
			tusa_bas(str(tus.keycode - KEY_KP_0))
		elif tus.keycode == KEY_BACKSPACE:
			tusa_bas(SIL)
		elif tus.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			tusa_bas(TAMAM)
		elif tus.keycode != KEY_ESCAPE:
			return
	var dokunma := event as InputEventScreenTouch
	if dokunma and dokunma.pressed:
		_dokunuldu(dokunma.position)
	# Escape SahneGecis'e gitsin (geri_yakalayici kapatır); gerisi alttaki ekrana gitmesin
	if not (tus and tus.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()


func _dokunuldu(nokta: Vector2) -> void:
	if _kapat.get_global_rect().grow(18.0).has_point(nokta):
		kapat()
		return
	for tus: Panel in _tuslar:
		if tus.get_global_rect().grow(TUS_ARASI / 2.0).has_point(nokta):
			tus.scale = Vector2(0.9, 0.9)
			create_tween().tween_property(tus, "scale", Vector2.ONE, 0.12)
			tusa_bas(_tuslar[tus])
			return
