extends Node2D
# Tamir edilen araç (Vehicle): yandan görünür, önü sağda; kodla, katmanlarla çizilir. Düğümün konumu aracın ortasının
# altındaki yer (platformun üstü); 1 birim = unit piksel, y yukarı doğru eksi. Parçalar: gövde (iş emrinin renginde,
# altı koyu, üst kenarı parlak), camlar ve camın arkasında sürücü (surucu_<hayvan>.svg; kırpılarak), kapı çizgisi,
# far, stop lambası, tamponlar, tekerler (lastik, jant, göbek) ve çamurluk kemerleri. Araçlar: araba, kamyonet,
# otobüs (yan camlarda yolcular), traktör (arkada büyük teker, dik egzoz), kurtarma aracı (vinç, tepe lambası).
# Tamir durumları (ayrıca far: light_state; göçük / çizik: patch):
#   - spots: çamur lekeleri; her lekenin aşaması p: 0 çamur → 1 köpük (süngerle) → 2 ıslak (hortumla) → 3 temiz
#     (bezle). Aşamalar arasında yumuşak geçiş çizilir.
#   - wheels: tekerler; flat 1 basık lastik (pompayla 0'a iner). Basık lastikte jant aşağı iner, gövde o yana eğilir.
#   - stickers: süslemede yapıştırılan çıkartmalar (gövdenin koordinatlarında).
# Gövdenin konumu ve eğimi (basık lastik, zıplama, kriko) body_transform() ile hesaplanır; oyun noktaları
# spot_global / wheel_center_global / to_body ile sorar.

const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")
const OUT := Color("3b2f6b")
const TIRE := Color("3a3a4e")
const TIRE_LIGHT := Color("5a5a72")
const RIM := Color("dfe8f4")
const RIM_DARK := Color("9fb2cc")
const GLASS := Color("cdeeff")
const GLASS_DARK := Color("9fd4f5")
const BUMPER := Color("c9d3e2")
const LIGHT := Color("fff6b0")
const TAIL := Color("ff5a6e")
const MUD := Color("8b5a3c")
const MUD_DARK := Color("653d26")
const MUD_LIGHT := Color("b98462")
const WATER := Color("7cc8ff")
const METAL := Color("b8c4d6")
const BEACON := Color("ffa63d")
const GLASS_BROKEN := Color("cfe3f2")
const LIGHT_NEW := Color("fff3c8")
const PRIMER := Color("c8ccd8")
const GLOW := Color("ffd23f")
## Dış hattın kalınlığı (piksel)
const LINE := 6.0
## Basık lastikte jantın inişi (yarıçapın oranı)
const SAG := 0.34
## Çıkartmanın boyu (birim)
const STICKER_SIZE := 0.22

var vehicle: String = "araba"
var unit: float = 300.0
var color: String = "kirmizi"
## Camdan görünen sürücü (yoksa cam boş)
var driver: Texture2D
## Kriko yüksekliği (birim): gövde ve tekerler kalkar
var lift: float = 0.0
## Gövdenin yaylanması (birim, artı: aşağı)
var bounce: float = 0.0
## Tekerlerin dönüşü (radyan; giderken artar)
var spin: float = 0.0
## Lekeler: {"at": Vector2 (gövdede, birim), "r": yarıçap, "p": aşama 0..3, "seed": şekil tohumu}
var spots: Array[Dictionary] = []
## Tekerler: {"x": konum, "r": yarıçap, "size": boy adı, "flat": 0..1}
var wheels: Array[Dictionary] = []
## Çıkartmalar: {"id", "at": Vector2 (gövdede, birim), "rot": açı}
var stickers: Array[Dictionary] = []
## Otobüsün yan camlarındaki yolcular: {"window": camın sırası, "texture": kafa görseli}
var passengers: Array[Dictionary] = []
## Farın şekli (ayarlar.gd SHAPES) ve durumu: "ok" sağlam, "broken" kırık cam, "empty" boş yuva (şeklin gölgesi),
## "new" yeni takılmış (tozlu, sönük; light_shine 1 olunca yanar ve "ok" olur)
var shape: String = "daire"
var light_state: String = "ok"
var light_shine: float = 0.0
## Kırık cam elle çekilirken yerinden kayar (gövdede, birim)
var glass_offset: Vector2 = Vector2.ZERO
## Göçük / çizik bölgesi; yoksa boş. {"at", "r", "kind": "dent" / "scratch", "dent" 1 → 0.5 (vantuz) → 0 (çekiç),
## "stretch" vantuz çekerken 0..1, "scratch" 1 → 0 (zımpara), "paint" 0 → 1 (boya), "polish" 0 → 1 (cila)}
var patch: Dictionary = {}
## Yanlış seçimde ipucu yeri kısa süre parlar: "light" far yuvası, "body" gövde (rengi), "" yok
var hint: String = ""
var _hint_time: float = 0.0
var _time: float = 0.0

var _parts: Dictionary = {}
var _sticker_textures: Dictionary = {}


## type: araç türü (ayarlar.gd VEHICLES), size: 1 birimin piksel boyu, order: iş emri (is_emri.gd; boşsa sağlam araç)
func setup(type: String, size: float, order: Dictionary = {}) -> void:
	vehicle = type
	unit = size
	_parts = parts(vehicle)
	color = order.get("color", "kirmizi")
	var animal: String = order.get("animal", "")
	driver = Settings.texture("surucu_" + animal) if animal != "" else null
	wheels.clear()
	for w: Dictionary in Settings.VEHICLES[vehicle]["wheels"]:
		wheels.append({"x": w["x"], "r": Settings.WHEELS[w["size"]], "size": w["size"], "flat": 0.0})
	spots.clear()
	stickers.clear()
	passengers.clear()
	# Otobüste iki yan camda başka hayvanlar oturur (sürücüden farklı)
	var seats: Array = _parts.get("passengers", []).duplicate()
	if animal != "" and not seats.is_empty():
		seats.shuffle()
		var others := Settings.ANIMALS.filter(func(a: String) -> bool: return a != animal)
		others.shuffle()
		for k in 2:
			passengers.append({"window": seats[k], "texture": Settings.texture("surucu_" + others[k])})
	var faults: Array = order.get("faults", [])
	if "camur" in faults:
		var places: Array = _parts["spots"].duplicate()
		places.shuffle()
		for k in mini(int(order.get("mud", 4)), places.size()):
			spots.append({"at": places[k], "r": randf_range(0.085, 0.11), "p": 0.0, "seed": randi() % 1000})
	if "inik" in faults:
		wheels[int(order.get("wheel", 0))]["flat"] = 1.0
	shape = order.get("shape", "daire")
	light_state = "broken" if "far" in faults else "ok"
	light_shine = 0.0
	glass_offset = Vector2.ZERO
	patch = {}
	for kind: String in ["gocuk", "cizik"]:
		if kind in faults:
			patch = {"at": _parts["patch"], "r": Settings.PATCH_R, "kind": "dent" if kind == "gocuk" else "scratch",
				"dent": 1.0 if kind == "gocuk" else 0.0, "stretch": 0.0, "scratch": 1.0 if kind == "cizik" else 0.0,
				"paint": 0.0, "polish": 0.0}
	hint = ""
	queue_redraw()


# --- Geometri ---

## Aracın parçaları (birim): body gövde çokgenleri (renkli, dış hatları birleşik), windows camlar, driver_window
## sürücünün göründüğü cam (sırası) ve driver kafasının ortası, light far, tail stop lambası, bumpers tamponlar,
## exhaust egzoz borusu ve exhaust_at dumanın çıktığı yer, shine üst kenardaki parlak çizgi, dark_y gövdenin koyu
## alt kısmının başladığı yükseklik, spots çamur lekelerinin (ve çıkartma testinin) olabileceği yerler (tekerlerin
## ve camların dışında), height en üst nokta. İsteğe bağlı: door kapı çizgisi, handle kapı kolu, trim gövde renginin
## açığıyla şerit, lines süs çizgileri, metal gövdenin arkasındaki metal parçalar (vinç, dik egzoz), hook vincin
## kancasının asıldığı yer, beacon tepe lambası, passengers yolcuların göründüğü camlar (otobüs).
static func parts(type: String) -> Dictionary:
	match type:
		"kamyonet":
			return _pickup()
		"otobus":
			return _bus()
		"traktor":
			return _tractor()
		"kurtarici":
			return _tow_truck()
		_:
			return _car()


static func _car() -> Dictionary:
	var lower := round_rect(Rect2(-0.8, -0.6, 1.6, 0.42), 0.16)
	var cabin := PackedVector2Array()
	cabin.append_array(_bezier(Vector2(-0.56, -0.56), Vector2(-0.52, -0.99), Vector2(-0.18, -0.99)))
	cabin.append_array(_bezier(Vector2(0.1, -0.99), Vector2(0.36, -0.99), Vector2(0.52, -0.56)))
	var rear := PackedVector2Array([Vector2(-0.45, -0.62), Vector2(-0.41, -0.86), Vector2(-0.3, -0.92), Vector2(-0.12, -0.92), Vector2(-0.12, -0.62)])
	var front := PackedVector2Array([Vector2(-0.03, -0.62), Vector2(-0.03, -0.92), Vector2(0.14, -0.92), Vector2(0.28, -0.86), Vector2(0.41, -0.62)])
	return {
		"body": [lower, cabin],
		"windows": [rear, front],
		"driver_window": 1, "driver": Vector2(0.17, -0.74),
		"light": Vector2(0.72, -0.45), "light_r": 0.1, "patch": Vector2(-0.2, -0.45),
		"tail": Rect2(-0.82, -0.52, 0.07, 0.1),
		"bumpers": [Rect2(0.7, -0.31, 0.18, 0.1), Rect2(-0.88, -0.31, 0.18, 0.1)],
		"exhaust": Rect2(-0.98, -0.25, 0.16, 0.06), "exhaust_at": Vector2(-0.98, -0.22),
		"door": [Vector2(-0.08, -0.6), Vector2(-0.08, -0.24)],
		"handle": Rect2(-0.26, -0.52, 0.1, 0.035),
		"shine": [Vector2(-0.68, -0.555), Vector2(0.62, -0.555)],
		"dark_y": -0.34,
		"spots": [Vector2(-0.6, -0.4), Vector2(-0.34, -0.5), Vector2(-0.2, -0.29), Vector2(0.02, -0.34), Vector2(0.24, -0.5),
			Vector2(0.38, -0.42), Vector2(0.18, -0.27), Vector2(0.56, -0.52)],
		"height": 0.99,
	}


# Kamyonet: önde kabin, arkada açık kasa (kasanın kenarı çizgiyle), iki orta teker
static func _pickup() -> Dictionary:
	var lower := round_rect(Rect2(-0.95, -0.68, 1.85, 0.44), 0.14)
	var cabin := PackedVector2Array([Vector2(-0.06, -0.62)])
	cabin.append_array(_bezier(Vector2(-0.06, -0.95), Vector2(-0.06, -1.04), Vector2(0.03, -1.04), 4))
	cabin.append_array(_bezier(Vector2(0.28, -1.04), Vector2(0.38, -1.04), Vector2(0.43, -0.96), 4))
	cabin.append(Vector2(0.66, -0.62))
	var window := PackedVector2Array([Vector2(0.03, -0.68), Vector2(0.03, -0.93), Vector2(0.08, -0.97), Vector2(0.3, -0.97),
		Vector2(0.37, -0.93), Vector2(0.54, -0.68)])
	return {
		"body": [lower, cabin],
		"windows": [window],
		"driver_window": 0, "driver": Vector2(0.26, -0.8),
		"light": Vector2(0.8, -0.52), "light_r": 0.1, "patch": Vector2(0.18, -0.48),
		"tail": Rect2(-0.97, -0.6, 0.07, 0.12),
		"bumpers": [Rect2(0.82, -0.36, 0.16, 0.1), Rect2(-1.0, -0.36, 0.16, 0.1)],
		"exhaust": Rect2(-1.1, -0.29, 0.16, 0.06), "exhaust_at": Vector2(-1.1, -0.26),
		"door": [Vector2(-0.01, -0.64), Vector2(-0.01, -0.28)],
		"handle": Rect2(0.05, -0.58, 0.1, 0.035),
		"lines": [[Vector2(-0.88, -0.6), Vector2(-0.12, -0.6)], [Vector2(-0.9, -0.66), Vector2(-0.9, -0.3)]],
		"shine": [Vector2(-0.84, -0.635), Vector2(0.8, -0.635)],
		"dark_y": -0.4,
		"spots": [Vector2(-0.8, -0.46), Vector2(-0.3, -0.5), Vector2(-0.14, -0.34), Vector2(0.16, -0.46), Vector2(0.22, -0.32),
			Vector2(0.5, -0.56), Vector2(0.3, -0.58), Vector2(-0.62, -0.62)],
		"height": 1.04,
	}


# Otobüs: uzun kutu, yan camlarda yolcular, önde sürücü camı, camların altında açık renkli şerit, iki orta teker
static func _bus() -> Dictionary:
	var windows: Array = []
	for i in 4:
		windows.append(round_rect(Rect2(-0.88 + i * 0.34, -0.98, 0.26, 0.28), 0.05, 3))
	windows.append(PackedVector2Array([Vector2(0.52, -0.98), Vector2(0.84, -0.98), Vector2(0.92, -0.88), Vector2(0.92, -0.7),
		Vector2(0.52, -0.7)]))
	return {
		"body": [round_rect(Rect2(-1.0, -1.08, 2.0, 0.84), 0.14)],
		"windows": windows,
		"driver_window": 4, "driver": Vector2(0.72, -0.82),
		"passengers": [0, 1, 2, 3],
		"light": Vector2(0.9, -0.52), "light_r": 0.1, "patch": Vector2(-0.2, -0.46),
		"tail": Rect2(-1.02, -0.56, 0.07, 0.14),
		"bumpers": [Rect2(0.92, -0.36, 0.14, 0.1), Rect2(-1.06, -0.36, 0.14, 0.1)],
		"exhaust": Rect2(-1.14, -0.3, 0.14, 0.06), "exhaust_at": Vector2(-1.14, -0.27),
		"trim": [Rect2(-0.98, -0.66, 1.96, 0.07)],
		"lines": [[Vector2(0.44, -0.98), Vector2(0.44, -0.3)]],
		"shine": [Vector2(-0.88, -1.035), Vector2(0.88, -1.035)],
		"dark_y": -0.42,
		"spots": [Vector2(-0.84, -0.48), Vector2(-0.56, -0.56), Vector2(-0.2, -0.36), Vector2(0.04, -0.5), Vector2(0.3, -0.42),
			Vector2(0.62, -0.56), Vector2(-0.36, -0.52), Vector2(0.18, -0.54)],
		"height": 1.08,
	}


# Traktör: önde kaput (dik egzozlu), arkada büyük camlı kabin; arkada büyük, önde küçük teker
static func _tractor() -> Dictionary:
	return {
		"body": [round_rect(Rect2(-0.2, -0.7, 1.02, 0.4), 0.1), round_rect(Rect2(-0.82, -1.06, 0.66, 0.62), 0.1)],
		"windows": [round_rect(Rect2(-0.72, -0.98, 0.46, 0.26), 0.06, 3)],
		"driver_window": 0, "driver": Vector2(-0.49, -0.84),
		"light": Vector2(0.72, -0.56), "light_r": 0.1, "patch": Vector2(0.18, -0.52),
		"tail": Rect2(-0.86, -0.7, 0.06, 0.12),
		"bumpers": [Rect2(0.8, -0.4, 0.12, 0.1)],
		"exhaust": Rect2(0.28, -0.96, 0.07, 0.3), "exhaust_at": Vector2(0.315, -0.96),
		"shine": [Vector2(-0.1, -0.655), Vector2(0.72, -0.655)],
		"dark_y": -0.44,
		"spots": [Vector2(-0.06, -0.58), Vector2(0.16, -0.42), Vector2(0.3, -0.6), Vector2(0.48, -0.46), Vector2(0.56, -0.62),
			Vector2(0.0, -0.4)],
		"height": 1.06,
	}


# Kurtarma aracı: önde kabin ve tepe lambası, arkada vinç ve kancası; iki büyük teker
static func _tow_truck() -> Dictionary:
	var cabin := PackedVector2Array([Vector2(0.12, -0.7)])
	cabin.append_array(_bezier(Vector2(0.12, -0.98), Vector2(0.12, -1.06), Vector2(0.2, -1.06), 4))
	cabin.append_array(_bezier(Vector2(0.44, -1.06), Vector2(0.54, -1.06), Vector2(0.58, -0.98), 4))
	cabin.append(Vector2(0.84, -0.7))
	var window := PackedVector2Array([Vector2(0.2, -0.77), Vector2(0.2, -0.96), Vector2(0.24, -0.99), Vector2(0.47, -0.99),
		Vector2(0.52, -0.95), Vector2(0.7, -0.77)])
	# Vinç kolu: direkten arkaya doğru yükselen kalın çubuk
	var pivot := Vector2(-0.14, -0.9)
	var tip := Vector2(-1.14, -1.02)
	var side := (tip - pivot).normalized().orthogonal() * 0.04
	var boom := PackedVector2Array([pivot + side, tip + side, tip - side, pivot - side])
	return {
		"body": [round_rect(Rect2(-0.95, -0.74, 1.86, 0.38), 0.12), cabin],
		"windows": [window],
		"driver_window": 0, "driver": Vector2(0.38, -0.86),
		"light": Vector2(0.84, -0.68), "light_r": 0.1, "patch": Vector2(-0.04, -0.56),
		"tail": Rect2(-0.97, -0.68, 0.07, 0.12),
		"bumpers": [Rect2(0.84, -0.46, 0.14, 0.1), Rect2(-1.0, -0.46, 0.14, 0.1)],
		"exhaust": Rect2(-1.07, -0.36, 0.14, 0.06), "exhaust_at": Vector2(-1.07, -0.33),
		"door": [Vector2(0.14, -0.72), Vector2(0.14, -0.42)],
		"handle": Rect2(0.2, -0.68, 0.1, 0.035),
		"trim": [Rect2(-0.93, -0.6, 1.82, 0.05)],
		"metal": [round_rect(Rect2(-0.21, -0.98, 0.14, 0.3), 0.03, 2), boom],
		"hook": tip, "beacon": Vector2(0.33, -1.06),
		"shine": [Vector2(-0.85, -0.695), Vector2(0.82, -0.695)],
		"dark_y": -0.5,
		"spots": [Vector2(-0.88, -0.64), Vector2(-0.12, -0.64), Vector2(-0.04, -0.46), Vector2(0.18, -0.56), Vector2(0.34, -0.68),
			Vector2(0.58, -0.68)],
		"height": 1.11,
	}


## Far şekli: yarıçapı 1 olan birim çokgen (gorseller/svg_uret.py shape_points ile aynı formül)
static func shape_points(name: String) -> PackedVector2Array:
	var points := PackedVector2Array()
	match name:
		"kare":
			var h := 0.8
			var c := 0.22
			var corners := [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]
			for i in 4:
				var o: Vector2 = corners[i] * (h - c)
				for k in 7:
					var a := -PI / 2.0 + i * PI / 2.0 + PI / 2.0 * k / 6.0
					points.append(o + Vector2(cos(a), sin(a)) * c)
		"kalp":
			for k in 48:
				var t := TAU * k / 48.0
				var x := 16.0 * pow(sin(t), 3)
				var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
				points.append(Vector2(x / 17.0, y / 17.0 + 0.12))
		"yildiz":
			for k in 10:
				var a := -PI / 2.0 + PI * k / 5.0
				points.append(Vector2(cos(a), sin(a)) * (1.0 if k % 2 == 0 else 0.5))
		"damla":
			for k in 29:
				var a := -0.25 + (PI + 0.5) * k / 28.0
				points.append(Vector2(0.68 * cos(a), 0.28 + 0.68 * sin(a)))
			points.append(Vector2(0.0, -1.0))
		"altigen":
			for k in 6:
				var a := -PI / 2.0 + TAU * k / 6.0
				points.append(Vector2(cos(a), sin(a)) * 0.95)
		_:
			for k in 40:
				points.append(Vector2(cos(TAU * k / 40.0), sin(TAU * k / 40.0)))
	return points


static func round_rect(rect: Rect2, radius: float, steps: int = 6) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var corners := [Vector2(rect.end.x - r, rect.position.y + r), Vector2(rect.end.x - r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.end.y - r), Vector2(rect.position.x + r, rect.position.y + r)]
	for c in 4:
		for k in steps + 1:
			var a := -PI / 2.0 + c * PI / 2.0 + PI / 2.0 * k / steps
			points.append(corners[c] + Vector2(cos(a), sin(a)) * r)
	return points


static func _bezier(a: Vector2, control: Vector2, b: Vector2, steps: int = 10) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in steps + 1:
		var t := float(k) / steps
		points.append(a.lerp(control, t).lerp(control.lerp(b, t), t))
	return points


# --- Gövdenin yeri ---

## Tekerin merkezi (araç düğümünde, birim): basık lastikte jant aşağı iner; kriko hepsini kaldırır
func wheel_center(index: int) -> Vector2:
	var w: Dictionary = wheels[index]
	return Vector2(w["x"], -float(w["r"]) * (1.0 - SAG * float(w["flat"])) - lift)


## Gövdenin dönüşümü (birimden araç düğümüne): basık lastik yana eğer, kriko kaldırır, yaylanma bastırır
func body_transform() -> Transform2D:
	var rear := wheels[0]
	var front := wheels[-1]
	var sag_rear := float(rear["r"]) * SAG * float(rear["flat"])
	var sag_front := float(front["r"]) * SAG * float(front["flat"])
	var span := float(front["x"]) - float(rear["x"])
	var angle := atan2(sag_front - sag_rear, span)
	var mid := sag_rear + (sag_front - sag_rear) * (0.0 - float(rear["x"])) / span
	return Transform2D(angle, Vector2(0.0, mid + bounce - lift))


## Gövdedeki bir noktanın (birim) ekrandaki yeri
func body_global(point: Vector2) -> Vector2:
	return to_global((body_transform() * point) * unit)


## Ekrandaki bir noktanın gövdedeki yeri (birim)
func to_body(point: Vector2) -> Vector2:
	return body_transform().affine_inverse() * (to_local(point) / unit)


## 1 birimin ekrandaki boyu
func unit_global() -> float:
	return unit * global_scale.x


func wheel_center_global(index: int) -> Vector2:
	return to_global(wheel_center(index) * unit)


## Egzozun ağzı (test sürüşünde duman buradan çıkar)
func exhaust_global() -> Vector2:
	return body_global(_parts["exhaust_at"])


## Farın ortası (ekranda)
func light_global() -> Vector2:
	return body_global(_parts["light"])


## Göçük / çizik bölgesinin ortası (ekranda)
func patch_global() -> Vector2:
	return body_global(_parts["patch"])


## Farın / bölgenin yarıçapı (birim)
func light_radius() -> float:
	return float(_parts["light_r"])


## Yanlış seçimde ipucu yeri parlar (what: "light" / "body")
func flash(what: String) -> void:
	hint = what
	_hint_time = 1.6


func spot_global(index: int) -> Vector2:
	return body_global(spots[index]["at"])


## Nokta gövdenin üstünde mi (margin: birim; cömert alan)
func body_contains(point: Vector2, margin: float = 0.0) -> bool:
	var p := to_body(point)
	for poly: PackedVector2Array in _parts["body"]:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
		if margin > 0.0:
			for k in poly.size():
				var closest := Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])
				if closest.distance_to(p) <= margin:
					return true
	return false


## Aracın kapladığı alan (araç düğümünde, piksel): en uzun kenarlar ve tavan
func bounds() -> Rect2:
	var half := float(Settings.VEHICLES[vehicle]["length"]) / 2.0 + 0.2
	var h := float(_parts["height"]) + lift
	return Rect2(Vector2(-half, -h) * unit, Vector2(half * 2.0, h) * unit)


## Bekleyen (aşaması step'ten küçük) en yakın leke; yoksa -1
func spot_near(point: Vector2, stage: int) -> int:
	var best := -1
	var best_d := INF
	for i in spots.size():
		if int(floor(spots[i]["p"])) != stage:
			continue
		var d := spot_global(i).distance_to(point)
		if d < float(spots[i]["r"]) * Settings.SPOT_REACH * unit_global() and d < best_d:
			best = i
			best_d = d
	return best


## Aşaması stage olan lekelerin hepsi bitti mi
func spots_done(stage: int) -> bool:
	return spots.all(func(s: Dictionary) -> bool: return float(s["p"]) >= stage + 1)


## Çıkartma ekle (ekrandaki noktaya; gövdenin koordinatlarında saklanır)
func add_sticker(id: String, point: Vector2) -> void:
	stickers.append({"id": id, "at": to_body(point), "rot": randf_range(-0.35, 0.35)})
	queue_redraw()


# --- Kayıt (pano ve çıkartma için) ---

func to_dict() -> Dictionary:
	var list := []
	for s in stickers:
		list.append({"id": s["id"], "x": s["at"].x, "y": s["at"].y, "rot": s["rot"]})
	return {"vehicle": vehicle, "color": color, "stickers": list}


func from_dict(data: Dictionary) -> void:
	vehicle = data.get("vehicle", "araba")
	if not Settings.VEHICLES.has(vehicle):
		vehicle = "araba"
	setup(vehicle, unit, {"color": data.get("color", "kirmizi")})
	for s: Dictionary in data.get("stickers", []):
		if String(s.get("id", "")) in Settings.STICKERS:
			stickers.append({"id": s["id"], "at": Vector2(s.get("x", 0.0), s.get("y", 0.0)), "rot": float(s.get("rot", 0.0))})
	queue_redraw()


# --- Çizim ---

func _process(delta: float) -> void:
	_time += delta
	if _hint_time > 0.0:
		_hint_time -= delta
		if _hint_time <= 0.0:
			hint = ""
	queue_redraw()


func _draw() -> void:
	if _parts.is_empty():
		return
	var colors: Array = Settings.COLORS[color]
	var line := LINE / unit
	# Gölge
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	var half := float(Settings.VEHICLES[vehicle]["length"]) / 2.0
	_ellipse(Vector2(0.0, 0.0), Vector2(half + 0.08, 0.05), Color(OUT, 0.22))
	# Gövde (eğik)
	var t := body_transform()
	draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE * unit, 0.0, Vector2.ZERO) * t)
	var pipe := round_rect(_parts["exhaust"], 0.025)
	for grown in Geometry2D.offset_polygon(pipe, line):
		draw_colored_polygon(grown, OUT)
	draw_colored_polygon(pipe, RIM_DARK)
	_draw_back_parts(line)
	if hint == "body":
		var glow := Color(GLOW, 0.55 + 0.45 * sin(_time * 10.0))
		for poly: PackedVector2Array in _parts["body"]:
			for grown in Geometry2D.offset_polygon(poly, line * 4.0):
				draw_colored_polygon(grown, glow)
	for poly: PackedVector2Array in _parts["body"]:
		for grown in Geometry2D.offset_polygon(poly, line):
			draw_colored_polygon(grown, OUT)
	for rect: Rect2 in _parts["bumpers"]:
		var bumper := round_rect(rect, 0.05)
		for grown in Geometry2D.offset_polygon(bumper, line):
			draw_colored_polygon(grown, OUT)
		draw_colored_polygon(bumper, BUMPER)
	for poly: PackedVector2Array in _parts["body"]:
		draw_colored_polygon(poly, colors[1])
	# Alt kısım koyu (gövdenin dark_y altı)
	var below := Rect2(-2.0, float(_parts["dark_y"]), 4.0, 2.0)
	var below_poly := PackedVector2Array([below.position, Vector2(below.end.x, below.position.y), below.end, Vector2(below.position.x, below.end.y)])
	for poly: PackedVector2Array in _parts["body"]:
		for part in Geometry2D.intersect_polygons(poly, below_poly):
			draw_colored_polygon(part, colors[2])
	for rect: Rect2 in _parts.get("trim", []):
		draw_colored_polygon(round_rect(rect, rect.size.y / 2.0, 2), colors[0])
	var shine: Array = _parts["shine"]
	draw_line(shine[0], shine[1], Color(colors[0], 0.9), 0.035, true)
	# Camlar, yolcular ve sürücü
	var windows: Array = _parts["windows"]
	for poly: PackedVector2Array in windows:
		draw_colored_polygon(poly, GLASS)
	for p in passengers:
		var window: PackedVector2Array = windows[p["window"]]
		var box := _bounds_of(window)
		_draw_head(window, box.get_center() + Vector2(0.0, box.size.y * 0.12), p["texture"])
	if driver:
		_draw_head(windows[_parts["driver_window"]], _parts["driver"], driver)
	for poly: PackedVector2Array in _parts["windows"]:
		var closed := poly.duplicate()
		closed.append(poly[0])
		draw_polyline(closed, OUT, line * 0.8, true)
		# Cam parıltısı: çapraz beyaz çizgi
		var box := _bounds_of(poly)
		draw_line(box.position + Vector2(box.size.x * 0.25, box.size.y * 0.85), box.position + Vector2(box.size.x * 0.55, box.size.y * 0.15), Color(1, 1, 1, 0.55), 0.03, true)
	# Kapı, kol, süs çizgileri
	var door: Array = _parts.get("door", [])
	if not door.is_empty():
		draw_line(door[0], door[1], Color(OUT, 0.55), line * 0.7, true)
	if _parts.has("handle"):
		var handle: Rect2 = _parts["handle"]
		draw_colored_polygon(round_rect(handle, handle.size.y / 2.0), Color(OUT, 0.6))
	for pair: Array in _parts.get("lines", []):
		draw_line(pair[0], pair[1], Color(OUT, 0.55), line * 0.7, true)
	# Çamurluk kemerleri (tekerin üst yarısında koyu yay)
	var inverse := t.affine_inverse()
	for i in wheels.size():
		var c := inverse * wheel_center(i)
		var r: float = wheels[i]["r"]
		var arch := PackedVector2Array()
		for k in 17:
			var a := PI + PI * k / 16.0
			arch.append(c + Vector2(cos(a), sin(a)) * (r + 0.045))
		draw_colored_polygon(arch, colors[2].darkened(0.35))
		draw_polyline(arch, OUT, line, true)
	# Far ve stop lambası kemerlerin üstünde (büyük tekerli araçlarda kemer farın yanına kadar gelir)
	_draw_light(line)
	var tail: Rect2 = _parts["tail"]
	draw_colored_polygon(round_rect(tail.grow(line), 0.03), OUT)
	draw_colored_polygon(round_rect(tail, 0.025), TAIL)
	# Göçük / çizik bölgesi, lekeler ve çıkartmalar (gövdenin üstünde)
	if not patch.is_empty():
		_draw_patch(colors, line)
	for spot in spots:
		_draw_spot(spot)
	for s in stickers:
		var texture := _sticker_texture(s["id"])
		draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE * unit, 0.0, Vector2.ZERO) * t * Transform2D(float(s["rot"]), s["at"]))
		draw_texture_rect(texture, Rect2(-Vector2.ONE * STICKER_SIZE / 2.0, Vector2.ONE * STICKER_SIZE), false)
	# Tekerler (düz)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	for i in wheels.size():
		_draw_wheel(i, line)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_wheel(index: int, line: float) -> void:
	var w: Dictionary = wheels[index]
	var r: float = w["r"]
	var flat: float = w["flat"]
	var c := wheel_center(index)
	# Lastik: basıkken yere değen alt kısmı yayılır (alt kenarı yerde kalır)
	var ry := r * (1.0 - SAG * flat)
	var rx := r * (1.0 + 0.2 * flat)
	var tire_center := Vector2(c.x, -lift - ry)
	_ellipse(tire_center, Vector2(rx, ry) + Vector2.ONE * line, OUT)
	_ellipse(tire_center, Vector2(rx, ry), TIRE)
	# Lastik dişleri: dönen kısa çizgiler
	for k in 10:
		var a := spin + TAU * k / 10.0
		var p := tire_center + Vector2(cos(a) * rx * 0.86, sin(a) * ry * 0.86)
		draw_circle(p, r * 0.06, TIRE_LIGHT)
	# Jant (hep yuvarlak), göbek, parıltı
	draw_circle(c, r * 0.6 + line, OUT)
	draw_circle(c, r * 0.6, RIM_DARK)
	draw_circle(c + Vector2(-r * 0.04, -r * 0.04), r * 0.52, RIM)
	for k in 5:
		var a := spin + TAU * k / 5.0
		draw_line(c + Vector2(cos(a), sin(a)) * r * 0.2, c + Vector2(cos(a), sin(a)) * r * 0.5, RIM_DARK, r * 0.08, true)
	draw_circle(c, r * 0.18 + line * 0.6, OUT)
	draw_circle(c, r * 0.18, BUMPER)
	draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.08, Color(1, 1, 1, 0.9))


# Far: şeklinde çizilir; kırık (çatlak cam, çekilirken kayar), boş (şeklin koyu gölgesi), yeni (tozlu, sönük; bezle
# silindikçe toz kalkar), sağlam (sarı, parıltılı). Yanlış seçimde yuva sarı halkayla parlar.
func _draw_light(line: float) -> void:
	var center: Vector2 = _parts["light"]
	var r: float = _parts["light_r"]
	var unit_shape := shape_points(shape)
	var poly := PackedVector2Array()
	for p in unit_shape:
		poly.append(center + p * r)
	if hint == "light":
		var halo := PackedVector2Array()
		var grow := 1.7 + 0.15 * sin(_time * 10.0)
		for p in unit_shape:
			halo.append(center + p * r * grow)
		draw_colored_polygon(halo, Color(GLOW, 0.75))
	for grown in Geometry2D.offset_polygon(poly, line):
		draw_colored_polygon(grown, OUT)
	match light_state:
		"empty":
			draw_colored_polygon(poly, Color(OUT, 0.85))
		"broken":
			var moved := PackedVector2Array()
			for p in poly:
				moved.append(p + glass_offset)
			draw_colored_polygon(moved, GLASS_BROKEN)
			var c := center + glass_offset
			for k in 5:
				var a := 0.6 + TAU * k / 5.0
				draw_line(c, c + Vector2(cos(a), sin(a)) * r * 0.9, Color(OUT, 0.8), line * 0.5, true)
			draw_line(c + Vector2(-r * 0.5, -r * 0.2), c + Vector2(-r * 0.2, -r * 0.55), Color(OUT, 0.8), line * 0.5, true)
		"new":
			draw_colored_polygon(poly, LIGHT_NEW.lerp(LIGHT, light_shine))
			var dust := 1.0 - light_shine
			for k in 5:
				var a := 1.3 * k + 0.4
				draw_circle(center + Vector2(cos(a), sin(a)) * r * 0.45, r * 0.16, Color(0.62, 0.6, 0.66, 0.55 * dust))
		_:
			draw_colored_polygon(poly, LIGHT)
			draw_circle(center + Vector2(-r * 0.3, -r * 0.3), r * 0.25, Color(1, 1, 1, 0.9))


# Göçük / çizik bölgesi: göçük (koyu çukur, açık kenar, kıvrım çizgisi; vantuz çekerken kabarır), çizik (beyaz
# zikzaklar), astar (düzelen yerde gri boya altı), boya (aracın renginde kaplar), cila (parıltılar)
func _draw_patch(colors: Array, line: float) -> void:
	var at: Vector2 = patch["at"]
	var r: float = patch["r"]
	var dent: float = patch["dent"]
	var scratch: float = patch["scratch"]
	var paint: float = patch["paint"]
	var primer := clampf((0.5 - dent) / 0.5, 0.0, 1.0) if patch["kind"] == "dent" else 1.0 - scratch
	if primer > 0.0 and paint < 1.0:
		var blob := PackedVector2Array()
		for k in 20:
			var a := TAU * k / 20.0
			blob.append(at + Vector2(cos(a), sin(a) * 0.8) * r * (1.0 + 0.08 * sin(a * 5.0)))
		draw_colored_polygon(blob, Color(PRIMER, primer * (1.0 - paint)))
		# Boya izleri: boyanırken bölgeye aracın renginde benekler yayılır
		if paint > 0.0:
			for k in 9:
				var a := k * 2.4
				var d := r * 0.55 * fmod(k * 0.37, 1.0)
				draw_circle(at + Vector2(cos(a), sin(a)) * d, r * 0.5 * paint, Color(colors[1], minf(1.0, paint * 1.6)))
	if dent > 0.0:
		var k := minf(1.0, dent * 1.5) * (1.0 - 0.6 * float(patch["stretch"]))
		var size := r * (0.55 + 0.45 * dent)
		_ellipse(at + Vector2(size * 0.08, size * 0.1), Vector2(size, size * 0.72), Color(colors[2].darkened(0.3), 0.85 * k))
		var arc := PackedVector2Array()
		for j in 13:
			var a := PI * 1.05 + PI * 0.9 * j / 12.0
			arc.append(at + Vector2(cos(a) * size, sin(a) * size * 0.72))
		draw_polyline(arc, Color(colors[0], k), line * 1.2, true)
		draw_polyline(PackedVector2Array([at + Vector2(-size * 0.5, 0.0), at + Vector2(-size * 0.15, -size * 0.18),
			at + Vector2(size * 0.15, size * 0.12), at + Vector2(size * 0.5, -size * 0.06)]), Color(OUT, 0.7 * k), line * 0.6, true)
	if scratch > 0.0:
		for j in 3:
			var y := at.y + (j - 1) * r * 0.42
			var zig := PackedVector2Array()
			for q in 5:
				zig.append(Vector2(at.x - r * 0.85 + q * r * 0.42, y + (0.0 if q % 2 == 0 else -r * 0.16)))
			draw_polyline(zig, Color(OUT, 0.6 * scratch), line * 1.1, true)
			draw_polyline(zig, Color(1, 1, 1, 0.95 * scratch), line * 0.5, true)
	var polish: float = patch["polish"]
	if polish > 0.0:
		for j in 3:
			var c := at + Vector2((j - 1) * r * 0.7, (j % 2) * r * 0.3 - r * 0.2)
			var s := r * (0.22 + 0.06 * sin(_time * 6.0 + j)) * polish
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.25, -s * 0.25), c + Vector2(s, 0),
				c + Vector2(s * 0.25, s * 0.25), c + Vector2(0, s), c + Vector2(-s * 0.25, s * 0.25), c + Vector2(-s, 0),
				c + Vector2(-s * 0.25, -s * 0.25)]), Color(1, 1, 1, polish))


# Leke: çamur → köpük → su damlaları; aşamanın kesiri kadar sonraki görünür
func _draw_spot(spot: Dictionary) -> void:
	var p: float = spot["p"]
	if p >= 3.0:
		return
	var at: Vector2 = spot["at"]
	var r: float = spot["r"]
	var seed: int = spot["seed"]
	var mud := clampf(1.0 - p, 0.0, 1.0)
	var foam := clampf(p if p < 1.0 else 2.0 - p, 0.0, 1.0)
	var wet := clampf(p - 1.0 if p < 2.0 else 3.0 - p, 0.0, 1.0)
	if mud > 0.0:
		var blob := PackedVector2Array()
		for k in 16:
			var a := TAU * k / 16.0
			var rr := r * (1.0 + 0.22 * sin(a * 3.0 + seed) + 0.12 * cos(a * 5.0 + seed * 0.7))
			blob.append(at + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(blob, Color(MUD, mud))
		draw_circle(at + Vector2(r * 0.3, r * 0.2), r * 0.3, Color(MUD_DARK, mud * 0.8))
		draw_circle(at + Vector2(-r * 0.35, -r * 0.3), r * 0.18, Color(MUD_LIGHT, mud * 0.8))
		for k in 3:
			var a := seed + k * 2.1
			draw_circle(at + Vector2(cos(a), sin(a)) * r * 1.45, r * 0.16, Color(MUD, mud))
	if foam > 0.0:
		for k in 6:
			var a := TAU * k / 6.0 + seed
			var c := at + Vector2(cos(a), sin(a)) * r * 0.62 * (k % 2 * 0.4 + 0.7)
			var br := r * (0.42 + 0.12 * ((k + seed) % 3)) * foam
			draw_circle(c, br + 0.008, Color(OUT, 0.5 * foam))
			draw_circle(c, br, Color(1, 1, 1, foam))
			draw_circle(c + Vector2(-br * 0.35, -br * 0.35), br * 0.25, Color(0.85, 0.94, 1.0, foam))
	if wet > 0.0:
		for k in 3:
			var c := at + Vector2((k - 1) * r * 0.75, (k % 2) * r * 0.5 - r * 0.2)
			var dr := r * 0.28 * wet
			var drop := PackedVector2Array([c + Vector2(0, -dr * 1.9)])
			for j in 11:
				var a := -0.35 + (PI + 0.7) * j / 10.0
				drop.append(c + Vector2(cos(a), sin(a)) * dr)
			draw_colored_polygon(drop, Color(WATER, wet))
			draw_circle(c + Vector2(-dr * 0.3, -dr * 0.1), dr * 0.28, Color(1, 1, 1, wet))


# Gövdenin arkasındaki parçalar: metal (vinç direği ve kolu), vincin kancası, tepe lambası
func _draw_back_parts(line: float) -> void:
	if _parts.has("hook"):
		# Vincin ucundan sarkan halat ve kalın, J biçimli kanca
		var top: Vector2 = _parts["hook"]
		var bottom := top + Vector2(0.0, 0.26)
		draw_line(top, bottom, OUT, line, true)
		var hook := PackedVector2Array([bottom])
		for k in 13:
			var a := -PI * 0.5 + PI * 1.3 * k / 12.0
			hook.append(bottom + Vector2(0.0, 0.07) + Vector2(cos(a), sin(a)) * 0.07)
		draw_polyline(hook, OUT, line * 3.2, true)
		draw_polyline(hook, METAL, line * 1.4, true)
		draw_circle(bottom, line * 1.6, OUT)
		draw_circle(bottom, line * 0.8, METAL)
	for poly: PackedVector2Array in _parts.get("metal", []):
		for grown in Geometry2D.offset_polygon(poly, line):
			draw_colored_polygon(grown, OUT)
		draw_colored_polygon(poly, METAL)
	if _parts.has("beacon"):
		var b: Vector2 = _parts["beacon"]
		var dome := PackedVector2Array()
		for k in 13:
			var a := PI + PI * k / 12.0
			dome.append(b + Vector2(cos(a) * 0.07, sin(a) * 0.06))
		for grown in Geometry2D.offset_polygon(dome, line):
			draw_colored_polygon(grown, OUT)
		draw_colored_polygon(dome, BEACON)
		draw_circle(b + Vector2(-0.025, -0.03), 0.015, Color(1, 1, 1, 0.9))


func _draw_head(window: PackedVector2Array, center: Vector2, texture: Texture2D) -> void:
	# Hayvanın kafası camın içinde: cam çokgeni kafanın görseliyle dokulanır (camın dışına taşmaz)
	var box := _bounds_of(window)
	var size := box.size.y * 1.5
	var head := Rect2(center - Vector2(size / 2.0, size * 0.5), Vector2(size, size))
	var uvs := PackedVector2Array()
	for p in window:
		uvs.append((p - head.position) / head.size)
	draw_colored_polygon(window, Color.WHITE, uvs, texture)


func _sticker_texture(id: String) -> Texture2D:
	if not _sticker_textures.has(id):
		_sticker_textures[id] = Settings.texture(id)
	return _sticker_textures[id]


func _ellipse(center: Vector2, radius: Vector2, fill: Color) -> void:
	var points := PackedVector2Array()
	for k in 32:
		var a := TAU * k / 32.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, fill)


static func _bounds_of(poly: PackedVector2Array) -> Rect2:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	return box
