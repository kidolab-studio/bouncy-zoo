extends Node2D
# Ana sayfadaki trambolin: üstünde bir hayvan durmadan zıplar, yanında (çimende) sırasını bekleyen ikinci hayvan
# durur. Birkaç zıplayıştan sonra ikisi yer değiştirir (biri inip bekleme yerine, öteki trambolin üstüne atlar).
# Zıplayan hayvana dokununca takla atarak çok yükseğe zıplar; bekleyene dokununca yerinde hopluyor. İkisinde de
# hayvan kendi sesini çıkarır (`ses` sinyali; sesi ana sayfa çalar). Dokunmayı ana sayfa iletir: dokun(nokta).
# Çizim sırası (z_index değil, düğüm sırası; yoksa hayvanlar Oyna düğmesinin üstüne çıkar): arka yarı ve minder,
# zıplayan, ön çerçeve, bekleyen. Konum (0, 0) minderin ortasıdır; ayaklar y = +58'de yere basar. Hayvan çizimleri hayvanlar/ (varlik_uret.py).

signal ses(hayvan: String, super_ziplama: bool)

const G := 1800.0               # yerçekimi (px/sn²)
const YAY := 420.0              # minderin sertliği (1/sn²): batınca hayvanı geri iter
const NORMAL := 95.0            # normal zıplama yüksekliği (px)
const SUPER := 270.0            # dokununca
const BATMA_SINIRI := 18.0      # minderin görünen en büyük çöküşü (daha derini hayvanı çerçevenin arkasına gömer)
const BOY := 140.0              # hayvanın ekrandaki boyu
const AYAK := 232.0             # çizimde (512 px'lik doku) ayakların ortadan uzaklığı
const RX := 108.0               # trambolin çerçevesinin yarıçapları
const RY := 26.0
const BEKLEME_YERI := Vector2(190, 66)   # bekleyen hayvanın ayaklarının yeri (yon ile çarpılır)

var yon := 1.0                  # bekleme yeri trambolinin sağında (+1) ya da solunda (-1)
var _arka: Node2D
var _on: Node2D
var _zipla: Node2D = null       # trambolin üstündeki hayvan (ayak noktası)
var _bekle: Node2D = null       # çimende bekleyen
var _y := 0.0                   # zıplayanın minderden yüksekliği (eksi = minder çöküyor)
var _hiz := 0.0
var _hedef := NORMAL            # bir sonraki kalkışın yüksekliği
var _super := false             # dokunuldu: bir sonraki (ya da şimdiki) uçuş yüksek ve taklalı
var _takla := false             # takla atılan uçuş sürüyor
var _havada_sure := 0.0
var _takla_suresi := 1.0
var _sayac := 0                 # yer değiştirmeye kalan zıplayış
var _degisiyor := false
var _bekleme_hop := 0.0         # bekleyen hayvanın bir sonraki küçük hoplamasına kalan süre
var _basladi := false


# hayvanlar: [zıplayan, bekleyen] çizim adları; gecikme: hayvanın yukarıdan düşmeye başladığı an
func kur(hayvanlar: Array, gecikme: float) -> void:
	_arka = Node2D.new()
	_arka.draw.connect(_arkayi_ciz)
	add_child(_arka)
	_zipla = _hayvan_olustur(hayvanlar[0])
	_on = Node2D.new()
	_on.draw.connect(_onu_ciz)
	add_child(_on)
	_bekle = _hayvan_olustur(hayvanlar[1])
	_bekle_yerine_koy(_bekle)
	_sayac = randi_range(5, 8)
	_bekleme_hop = randf_range(1.5, 3.0)
	# Açılış: zıplayan yukarıdan düşer, bekleyen büyüyerek belirir
	_zipla.visible = false
	_bekle.scale = Vector2.ZERO
	var t := create_tween()
	t.tween_interval(gecikme)
	t.tween_callback(func() -> void:
		_y = 420.0
		_hiz = 0.0
		_zipla.visible = true
		_basladi = true)
	t.tween_property(_bekle, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Hayvan: ayak noktasında bir Node2D (ezilip uzama buna), içinde gövde Sprite2D (takla buna; ortasından döner)
func _hayvan_olustur(ad: String) -> Node2D:
	var hayvan := Node2D.new()
	hayvan.name = ad
	hayvan.set_meta("ad", ad)
	var govde := Sprite2D.new()
	govde.name = "Govde"
	govde.texture = load("res://ana_menu/ana_sayfa/hayvanlar/%s.svg" % ad)
	var olcek := BOY / govde.texture.get_height()
	govde.scale = Vector2(olcek, olcek)
	govde.position = Vector2(0, -AYAK * olcek)
	hayvan.add_child(govde)
	add_child(hayvan)
	return hayvan


func _bekle_yerine_koy(hayvan: Node2D) -> void:
	hayvan.position = Vector2(BEKLEME_YERI.x * yon, BEKLEME_YERI.y)
	move_child(hayvan, -1)            # çerçevenin önünde
	hayvan.get_node("Govde").rotation = 0.0


func zipla_hayvani() -> String:
	return String(_zipla.get_meta("ad"))


func bekleyen_hayvan() -> String:
	return String(_bekle.get_meta("ad"))


func super_mi() -> bool:
	return _super


# Ekran noktası bir hayvana denk gelirse o hayvanı oynatır, true döner
func dokun(nokta: Vector2) -> bool:
	if not _basladi or _degisiyor:
		return false
	if _isabet(_zipla, nokta):
		_super_ziplat()
		return true
	if _isabet(_bekle, nokta):
		_bekleyeni_hoplat(46.0)
		ses.emit(bekleyen_hayvan(), false)
		return true
	return false


# Dokunma alanı hayvandan geniş: gövdenin ortasında 85 px yarıçaplı daire (170 px)
func _isabet(hayvan: Node2D, nokta: Vector2) -> bool:
	var merkez := to_global(hayvan.position + Vector2(0, -BOY * 0.5))
	return merkez.distance_to(nokta) <= 85.0 * global_scale.x


# Dokununca: minderdeyse kalkış güçlenir, havadaysa hemen yükselir; takla atar
func _super_ziplat() -> void:
	if _super:
		return
	_super = true
	_hedef = SUPER
	if _y > 0.0:
		_hiz = sqrt(2.0 * G * maxf(SUPER - _y, 60.0))
		_takla_baslat()
	ses.emit(zipla_hayvani(), true)


func _takla_baslat() -> void:
	_takla = true
	_havada_sure = 0.0
	_takla_suresi = 2.0 * _hiz / G


func _bekleyeni_hoplat(yukseklik: float) -> void:
	var hayvan := _bekle
	var ayak := hayvan.position.y
	var t := hayvan.create_tween()
	t.tween_property(hayvan, "position:y", ayak - yukseklik, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(hayvan, "position:y", ayak, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(hayvan, "scale", Vector2(1.15, 0.85), 0.06)
	t.tween_property(hayvan, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Her kare ---

func _process(delta: float) -> void:
	if not _basladi:
		return
	if not _degisiyor:
		_zipla_adim(delta)
		_bekleme_hop -= delta
		if _bekleme_hop <= 0.0:
			_bekleme_hop = randf_range(2.5, 4.5)
			_bekleyeni_hoplat(14.0)
	_arka.queue_redraw()


func _zipla_adim(delta: float) -> void:
	var minderde := _y <= 0.0
	if minderde:
		_hiz += (YAY * -_y - G) * delta
	else:
		_hiz -= G * delta
		_havada_sure += delta
	var onceki := _y
	_y += _hiz * delta
	if onceki <= 0.0 and _y > 0.0 and _hiz > 0.0:
		_kalkis()
	elif onceki > 0.0 and _y <= 0.0 and _takla:          # takla bitti, indi
		_takla = false
		_super = false
		_hedef = NORMAL
		_zipla.get_node("Govde").rotation = 0.0
	var govde: Node2D = _zipla.get_node("Govde")
	if _takla:
		govde.rotation = TAU * yon * clampf(_havada_sure / (_takla_suresi * 0.85), 0.0, 1.0)
	# Ezilip uzama: minderde basık, hızlı giderken hafif uzun
	var batma := clampf(-_y, 0.0, BATMA_SINIRI)
	var uzama := clampf(absf(_hiz) / 2600.0, 0.0, 0.12) if _y > 0.0 else 0.0
	var ez := batma / BATMA_SINIRI * 0.22
	_zipla.scale = Vector2(1.0 + ez - uzama * 0.5, 1.0 - ez + uzama)
	_zipla.position = Vector2(0, -maxf(_y, -BATMA_SINIRI))


# Minderden ayrılış: istenen yüksekliğe göre hız; sırası gelmişse bu kalkış yer değiştirmeye döner
func _kalkis() -> void:
	if not _super:
		_sayac -= 1
		if _sayac <= 0:
			_yer_degistir()
			return
	_hiz = sqrt(2.0 * G * (_hedef if _super else randf_range(NORMAL - 12.0, NORMAL + 12.0)))
	if _super:
		_takla_baslat()


# Zıplayan bekleme yerine atlar, bekleyen biraz sonra trambolinin üstüne atlar
func _yer_degistir() -> void:
	_degisiyor = true
	var inen := _zipla
	var cikan := _bekle
	inen.scale = Vector2.ONE
	move_child(inen, -1)                 # atlarken ikisi de çerçevenin önünde
	var yer := Vector2(BEKLEME_YERI.x * yon, BEKLEME_YERI.y)
	_kavis(inen, Vector2.ZERO, yer, 150.0, 0.0)
	var t := _kavis(cikan, yer, Vector2.ZERO, 210.0, 0.35)
	t.tween_callback(func() -> void:
		_zipla = cikan
		_bekle = inen
		_bekle_yerine_koy(inen)
		move_child(_zipla, 1)              # minderde: arka yarı ile ön çerçevenin arasında
		_y = 0.0
		_hiz = -sqrt(2.0 * G * 60.0)        # minderin içine iner, oradan zıplamaya devam eder
		_havada_sure = 0.0
		_sayac = randi_range(5, 8)
		_bekleme_hop = randf_range(1.5, 3.0)
		_degisiyor = false)


func _kavis(hayvan: Node2D, nereden: Vector2, nereye: Vector2, yukseklik: float, gecikme: float) -> Tween:
	var t := hayvan.create_tween()
	t.tween_interval(gecikme)
	t.tween_method(func(k: float) -> void:
		hayvan.position = nereden.lerp(nereye, k) + Vector2(0, -sin(k * PI) * yukseklik), 0.0, 1.0, 0.7)
	return t


# --- Çizim ---

func _elips(merkez: Vector2, rx: float, ry: float, bas: float, son: float, adim := 40) -> PackedVector2Array:
	var noktalar := PackedVector2Array()
	for i in adim + 1:
		var a := lerpf(bas, son, float(i) / adim)
		noktalar.append(merkez + Vector2(cos(a) * rx, sin(a) * ry))
	return noktalar


# Arkada: yerdeki gölge, ayaklar, çerçevenin arka yarısı, minder (ortası hayvan bastıkça çöker)
func _arkayi_ciz() -> void:
	_arka.draw_colored_polygon(_elips(Vector2(0, 60), RX + 6.0, 13.0, 0.0, TAU), Color(0.15, 0.3, 0.1, 0.18))
	var bacak := Color("2f3a8f")
	for x in [-1.0, 1.0]:
		for b in [[Vector2(78, 14), Vector2(86, 58)], [Vector2(30, 22), Vector2(28, 62)]]:
			var a: Vector2 = b[0] * Vector2(x, 1)
			var c: Vector2 = b[1] * Vector2(x, 1)
			_arka.draw_line(a, c, bacak, 10.0, true)
			Cizim.daire(_arka, c, 5.0, bacak)
	_cerceve(_arka, PI, TAU)
	var batma := clampf(-_y, 0.0, BATMA_SINIRI) if not _degisiyor else 0.0
	var minder := PackedVector2Array()
	for p in _elips(Vector2.ZERO, RX - 8.0, RY - 5.0, 0.0, TAU, 48):
		minder.append(p + Vector2(0, batma * (1.0 - pow(p.x / (RX - 8.0), 2))))
	_arka.draw_colored_polygon(minder, Color("3442a8"))
	_arka.draw_colored_polygon(_elips(Vector2(0, 5 + batma * 0.9), 60.0, 13.0, 0.0, TAU), Color("26307f"))
	_arka.draw_colored_polygon(_elips(Vector2(-38, -9 + batma * 0.4), 42.0, 6.0, 0.0, TAU), Color(0.4, 0.45, 0.9, 0.6))


func _onu_ciz() -> void:
	_cerceve(_on, 0.0, PI)
	_on.draw_polyline(_elips(Vector2(0, 3), RX - 34.0, RY + 2.0, PI * 0.25, PI * 0.75, 12), Color(1, 1, 1, 0.45), 4.0, true)


# Çerçeve: koyu dış çizgi, kırmızı halka, üstünde sarı kesik çizgiler (yalnızca bas..son açısı arası)
func _cerceve(hedef: Node2D, bas: float, son: float) -> void:
	var yay := _elips(Vector2.ZERO, RX, RY, bas, son, 32)
	hedef.draw_polyline(yay, Color("7a2a1a"), 22.0, true)
	hedef.draw_polyline(yay, Color("ff5a5f"), 14.0, true)
	for i in range(0, yay.size() - 2, 4):
		hedef.draw_polyline(yay.slice(i, i + 3), Color("ffd23f"), 14.0, true)
