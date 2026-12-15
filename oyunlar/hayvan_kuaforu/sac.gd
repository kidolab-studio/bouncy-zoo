extends Node2D
# Müşterinin saçı (Hair): kafanın tepesinde yelpaze gibi açılan tutamlar, kodla çizilir. Kafa SVG'siyle aynı 256'lık
# tuvalde çizer (kafa düğümü bu tuvali ölçekler; kafa sallanınca saç da sallanır). Her tutam kökünden dışarı çıkar,
# uzadıkça kendi yanına doğru aşağı kıvrılır (ıslakken daha çok); uzun saç yanlardan sarkar. Saçın durumu:
#   tozlu lekeler (spots; aşama p 0..3 = toz → köpük → su → temiz; yıkama),
#   düğümler (strands[i]["knot"] 1 → 0; tarama),
#   kesik çizgi (guide: tutamların kesileceği uzaklık; kesim),
#   boya (strands[i]["dye"] 0 → 1, dye_color rengine; bitince saçın rengi olur ve boya köpüğü kalır),
#   ıslaklık ve kabarma (strands[i]["damp"] duşla 0 → 1, fönle 1 → 0; kuruyan tutam kabarır: "fluff"; fön),
#   bukle (strands[i]["curl"] 0 → 1: tutam dalgalanır; curl_marks kıvrılacak tutamların dibindeki işaretler; bukle),
#   toka (clip: saç tepede topuz olur, tokası üstünde),
#   başa konan aksesuarlar (accessories; serbest süsleme).
# Oyun aletin ucunu bu tuvale çevirip (to_local) sorgular. Balondaki hedef resim de bu düğümle çizilir. Bitmiş saç
# to_dict ile kaydedilir (renk, tutam boyları, bukleler, kabarma, toka, aksesuarlar); from_dict onu geri kurar (portre.gd:
# fotoğraf duvarı).

const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")
const OUT := Color("3b2f6b")
const DIRT := Color("9a8f80")
const DUST := Color("b9b2a6")
const LEAF := Color("5cc95c")
const FOAM := Color("f4faff")
const DROP := Color("7cc8ff")
const GLOW := Color("ffd23f")
## Tutam örnekleme adımı, köklerin kafa yarıçapına oranı, tutamın kökteki kalınlığı (tuval birimi)
const SEG := 5.0
const ROOT := 0.9
const WIDTH := 30.0
## Birim boyda aşağı kıvrılma (radyan); ıslak saçta eklenen
const DROOP := 0.015
const WET_DROOP := 0.018
## Lekenin, düğümün ve buklenin tutam boyunca yeri (0 kök, 1 uç)
const SPOT_AT := 0.55
const KNOT_AT := 0.62
const CURL_AT := 0.6
## Kabarık tutam daha az sarkar ve kalınlaşır (oran)
const FLUFF_LIFT := 0.3
const FLUFF_WIDTH := 0.22
## Bukle: kıvırcık tutam boyunca dizilmiş yuvarlak toplar (aralık ve yarıçap: tutam kalınlığına oran)
const CURL_GAP := 0.62
const CURL_BALL := 0.5
const MARK := Color("ff7ab0")

var animal_id: String = ""
var center: Vector2 = Vector2(128, 134)
var radius: float = 64.0
var span: Vector2 = Vector2(-158, -22)
## Tutamlar: angle kökün açısı, side kıvrılacağı yan (-1 sol, 1 sağ), length boy, knot düğüm (1 tam, 0 yok), sway
## sallanma evresi
var strands: Array[Dictionary] = []
var color: String = "kahve"
## Tozlu lekeler: strand hangi tutamda, p aşama (0 toz, 1 köpük, 2 su, 3 temiz)
var spots: Array[Dictionary] = []
## Kesik çizginin yarıçapı (tuval birimi); 0: yok
var guide: float = 0.0
## Başa konan aksesuarlar: id, at (tuvalde), rot, texture (görsel burada tutulur)
var accessories: Array[Dictionary] = []
## Boyanın rengi (boya sürerken tutamlar bu renge döner); "" boya yok
var dye_color: String = ""
## Toka şekli (CLIP_SHAPES); "" yok. clip_amount topuzun açılması (0..1)
var clip: String = ""
var clip_amount: float = 0.0
# Tokanın görseli (çizimde her kare yüklenirse çizilmeden serbest kalır; burada tutulur)
var _clip_texture: Texture2D
## Kıvrılacak tutamlar (dibinde işaret durur; bukle adımında oyun verir)
var curl_marks: Array = []
## Maşanın tutulduğu tutam ve göstergenin doluluğu (0..1); -1 yok
var hold_strand: int = -1
var hold_progress: float = 0.0
## Hareket: tutamlar hafifçe sallanır (balondaki resimde kapalı)
var animate: bool = true

var _time: float = 0.0
var _flash: float = 0.0


## Saçı kurar: animal hayvanın adı (saç yeri), state randevu.gd start_hair / goal_hair
func setup(animal: String, state: Dictionary) -> void:
	var info := Settings.hair_info(animal)
	animal_id = animal
	center = info["center"]
	radius = info["radius"]
	span = info["span"]
	var count := int(info["count"])
	color = state["color"]
	strands.clear()
	for i in count:
		var a := deg_to_rad(lerpf(span.x, span.y, i / float(count - 1)))
		var side := -1.0 if i * 2 <= count - 1 else 1.0
		strands.append({"angle": a, "side": side, "length": 0.0, "knot": 0.0, "dye": 0.0, "damp": 0.0, "fluff": 0.0,
			"curl": 0.0, "curl_to": 0.0, "sway": randf() * TAU})
	for i in count:
		strands[i]["length"] = length_to_reach(i, float(state["reach"]) * radius)
	for i: int in state.get("knots", []):
		strands[i]["knot"] = 1.0
	spots.clear()
	for i: int in state.get("dirt", []):
		spots.append({"strand": i, "p": 0.0})
	guide = 0.0
	accessories.clear()
	dye_color = ""
	clip = state.get("clip", "")
	clip_amount = 1.0 if clip != "" else 0.0
	_clip_texture = Settings.texture("toka_" + clip) if clip != "" else null
	for i: int in state.get("curls", []):
		strands[i]["curl"] = 1.0
		strands[i]["curl_to"] = 1.0
	if state.get("fluff", false):
		for st in strands:
			st["fluff"] = 1.0
	curl_marks.clear()
	hold_strand = -1
	hold_progress = 0.0
	queue_redraw()


# --- Biçim ---

## Saçın görünümü (fotoğraf duvarı ve kayıt): hayvan, renk, tutam boyları, bukleler, kabarma, toka, aksesuarlar
func to_dict() -> Dictionary:
	var lengths: Array[float] = []
	var curls: Array[int] = []
	for i in strands.size():
		lengths.append(snappedf(float(strands[i]["length"]), 0.1))
		if float(strands[i]["curl_to"]) >= 1.0:
			curls.append(i)
	var items: Array[Dictionary] = []
	for item in accessories:
		items.append({"id": item["id"], "at": item["at"], "rot": item["rot"]})
	var fluffy := strands.any(func(st: Dictionary) -> bool: return float(st["fluff"]) > 0.5)
	return {"animal": animal_id, "color": color, "lengths": lengths, "curls": curls, "fluff": fluffy, "clip": clip,
		"accessories": items}


## to_dict ile kaydedilen saçı kurar (bilinmeyen değerler atlanır; eski kayıt bozuk olsa da çizim bozulmaz)
func from_dict(data: Dictionary) -> void:
	var animal := String(data.get("animal", "kedi"))
	if not animal in Settings.ANIMALS:
		animal = "kedi"
	var hair_color := String(data.get("color", "kahve"))
	var shape := String(data.get("clip", ""))
	setup(animal, {"color": hair_color if Settings.HAIR_COLORS.has(hair_color) else "kahve",
		"reach": float(Settings.LENGTHS["orta"]), "fluff": bool(data.get("fluff", false)),
		"clip": shape if shape in Settings.CLIP_SHAPES else ""})
	var lengths = data.get("lengths", [])
	if lengths is Array and lengths.size() == strands.size():
		for i in strands.size():
			strands[i]["length"] = clampf(float(lengths[i]), 0.0, 1000.0)
	var curls = data.get("curls", [])
	if curls is Array:
		for i in curls:
			if int(i) >= 0 and int(i) < strands.size():
				strands[int(i)]["curl"] = 1.0
				strands[int(i)]["curl_to"] = 1.0
	var items = data.get("accessories", [])
	if items is Array:
		for item in items:
			if item is Dictionary and Settings.ACCESSORIES.has(String(item.get("id", ""))) and item.get("at") is Vector2:
				accessories.append({"id": String(item["id"]), "at": item["at"], "rot": float(item.get("rot", 0.0)),
					"texture": Settings.texture(String(item["id"]))})
	queue_redraw()


## Tutamın noktaları (kökten uca; length verilmezse tutamın boyu)
func points(i: int, length: float = -1.0) -> PackedVector2Array:
	var s: Dictionary = strands[i]
	var total := float(s["length"]) if length < 0.0 else length
	var dir := float(s["angle"])
	var p := center + Vector2.from_angle(dir) * radius * ROOT
	var out := PackedVector2Array([p])
	var down := PI / 2.0 if float(s["side"]) > 0.0 else -1.5 * PI
	var bend := DROOP * (1.0 - FLUFF_LIFT * float(s["fluff"])) + WET_DROOP * minf(1.0, wetness() + float(s["damp"]))
	if animate:
		bend += sin(_time * 1.7 + float(s["sway"])) * 0.0012
	var walked := 0.0
	while walked < total - 0.01:
		var step := minf(SEG, total - walked)
		dir = move_toward(dir, down, bend * step)
		p += Vector2.from_angle(dir) * step
		out.append(p)
		walked += step
	return out


## Tutamın ucunun kafanın ortasından reach uzaklığa varması için gereken boy
func length_to_reach(i: int, reach: float) -> float:
	var s: Dictionary = strands[i]
	var dir := float(s["angle"])
	var p := center + Vector2.from_angle(dir) * radius * ROOT
	var down := PI / 2.0 if float(s["side"]) > 0.0 else -1.5 * PI
	var walked := 0.0
	while p.distance_to(center) < reach and walked < 400.0:
		dir = move_toward(dir, down, DROOP * SEG)
		p += Vector2.from_angle(dir) * SEG
		walked += SEG
	return walked


## Tutamın boyunca t (0 kök, 1 uç) noktası
func point_along(i: int, t: float) -> Vector2:
	var pts := points(i)
	var k := clampf(t, 0.0, 1.0) * (pts.size() - 1)
	var a := int(floor(k))
	if a >= pts.size() - 1:
		return pts[pts.size() - 1]
	return pts[a].lerp(pts[a + 1], k - a)


## Islaklık 0..1: lekeler köpükten suya geçerken artar, havluyla azalır
func wetness() -> float:
	if spots.is_empty():
		return 0.0
	var sum := 0.0
	for spot in spots:
		var p := float(spot["p"])
		sum += clampf(p - 1.0, 0.0, 1.0) if p < 2.0 else clampf(3.0 - p, 0.0, 1.0)
	return sum / spots.size()


# Tozluluk 0..1 (saç soluk görünür)
func _dirtiness() -> float:
	if spots.is_empty():
		return 0.0
	var sum := 0.0
	for spot in spots:
		sum += clampf(1.0 - float(spot["p"]), 0.0, 1.0)
	return sum / spots.size()


# --- Sorgular (tuval biriminde) ---

func spot_position(index: int) -> Vector2:
	return point_along(int(spots[index]["strand"]), SPOT_AT)


## Noktaya en yakın, stage aşamasındaki leke (SPOT_REACH içinde); yoksa -1
func spot_near(point: Vector2, stage: int) -> int:
	var best := -1
	var best_d := Settings.SPOT_REACH
	for i in spots.size():
		if int(floor(float(spots[i]["p"]))) != stage:
			continue
		var d := point.distance_to(spot_position(i))
		if d <= best_d:
			best = i
			best_d = d
	return best


## stage aşamasındaki ilk leke; yoksa -1
func first_spot(stage: int) -> int:
	for i in spots.size():
		if int(floor(float(spots[i]["p"]))) == stage:
			return i
	return -1


func knot_position(i: int) -> Vector2:
	return point_along(i, KNOT_AT)


## Noktaya en yakın düğüm (KNOT_REACH içinde); yoksa -1
func knot_near(point: Vector2) -> int:
	var best := -1
	var best_d := Settings.KNOT_REACH
	for i in strands.size():
		if float(strands[i]["knot"]) <= 0.0:
			continue
		var d := point.distance_to(knot_position(i))
		if d <= best_d:
			best = i
			best_d = d
	return best


func first_knot() -> int:
	for i in strands.size():
		if float(strands[i]["knot"]) > 0.0:
			return i
	return -1


## Kesik çizgiden uzun ilk tutam; yoksa -1
func first_long() -> int:
	for i in strands.size():
		if _cut_length(i) < float(strands[i]["length"]) - 1.0:
			return i
	return -1


## Tutamın kesileceği boy (kesik çizgiye vardığı yer)
func _cut_length(i: int) -> float:
	return length_to_reach(i, guide) if guide > 0.0 else float(strands[i]["length"])


## Kesik çizginin dışında kalan parçanın ortası (ipucu için); tutam kısaysa ucu
func long_part_center(i: int) -> Vector2:
	var pts := points(i)
	var cut := points(i, _cut_length(i))
	return (cut[cut.size() - 1] + pts[pts.size() - 1]) / 2.0


## Makasın ucu (point) kesik çizginin dışındaki bir parçanın üstünden geçerse o tutam çizgiden kesilir. Kesilen
## parçaların noktaları döner (tuval biriminde; efekt yere düşürür)
func cut_at(point: Vector2) -> Array[PackedVector2Array]:
	var pieces: Array[PackedVector2Array] = []
	if guide <= 0.0:
		return pieces
	for i in strands.size():
		var keep := _cut_length(i)
		var length := float(strands[i]["length"])
		if keep >= length - 1.0:
			continue
		var pts := points(i)
		var from := int(floor(keep / SEG))
		var hit := false
		for k in range(from, pts.size()):
			if point.distance_to(pts[k]) <= Settings.CUT_REACH:
				hit = true
				break
		if not hit:
			continue
		pieces.append(pts.slice(from))
		strands[i]["length"] = keep
	if not pieces.is_empty():
		queue_redraw()
	return pieces


## Bütün tutamlar kesik çizgide mi
func cut_done() -> bool:
	return first_long() == -1


## Boya: fırçanın ucuna (point) yakın, boyası bitmemiş tutamlar amount kadar boyanır (tutamın herhangi bir yeri
## SPOT_REACH içinde). Boyanan tutam sayısı döner.
func dye_at(point: Vector2, amount: float) -> int:
	var count := 0
	for i in strands.size():
		if float(strands[i]["dye"]) >= 1.0 or not _near_strand(i, point, Settings.SPOT_REACH):
			continue
		strands[i]["dye"] = minf(1.0, float(strands[i]["dye"]) + amount)
		count += 1
	return count


## Nokta saçın üstünde mi (herhangi bir tutama SPOT_REACH yakın; yanlış boya fırçası için)
func on_hair(point: Vector2) -> bool:
	for i in strands.size():
		if _near_strand(i, point, Settings.SPOT_REACH):
			return true
	return false


func _near_strand(i: int, point: Vector2, reach: float) -> bool:
	for p in points(i):
		if point.distance_to(p) <= reach:
			return true
	return false


## Boyası bitmemiş ilk tutam; yoksa -1
func first_undyed() -> int:
	for i in strands.size():
		if float(strands[i]["dye"]) < 1.0:
			return i
	return -1


func dye_position(i: int) -> Vector2:
	return point_along(i, 0.5)


## Boya bitti: saç boyanın rengi olur, tutamların üstünde boya köpüğü kalır (sonra duş ve havlu)
func finish_dye() -> void:
	color = dye_color
	dye_color = ""
	for s in strands:
		s["dye"] = 0.0
	spots.clear()
	var count := strands.size()
	for i in [1, int(count / 2.0), count - 2]:
		spots.append({"strand": i, "p": 1.0})
	queue_redraw()


## Duş: ucuna (point) yakın, ıslanmamış tutamlar amount kadar ıslanır (sarkar). Islanan tutam sayısı döner.
func soak_at(point: Vector2, amount: float) -> int:
	var count := 0
	for i in strands.size():
		if float(strands[i]["damp"]) >= 1.0 or not _near_strand(i, point, Settings.SPOT_REACH):
			continue
		strands[i]["damp"] = minf(1.0, float(strands[i]["damp"]) + amount)
		count += 1
	return count


## Fön: ucuna yakın ıslak tutamlar amount kadar kurur, kuruyan tutam kabarır. Kuruyan tutam sayısı döner.
func dry_at(point: Vector2, amount: float) -> int:
	var count := 0
	for i in strands.size():
		if float(strands[i]["damp"]) <= 0.0 or not _near_strand(i, point, Settings.SPOT_REACH):
			continue
		strands[i]["damp"] = maxf(0.0, float(strands[i]["damp"]) - amount)
		strands[i]["fluff"] = maxf(float(strands[i]["fluff"]), 1.0 - float(strands[i]["damp"]))
		count += 1
	return count


## Islanmamış ilk tutam (duş); yoksa -1
func first_dry() -> int:
	for i in strands.size():
		if float(strands[i]["damp"]) < 1.0:
			return i
	return -1


## Islak ilk tutam (fön); yoksa -1
func first_damp() -> int:
	for i in strands.size():
		if float(strands[i]["damp"]) > 0.0:
			return i
	return -1


func damp_position(i: int) -> Vector2:
	return point_along(i, SPOT_AT)


func curl_position(i: int) -> Vector2:
	return point_along(i, CURL_AT)


## Noktaya en yakın, kıvrılmamış tutam (işaretli ya da değil; CURL_REACH içinde); yoksa -1
func curl_near(point: Vector2) -> int:
	var best := -1
	var best_d := Settings.CURL_REACH
	for i in strands.size():
		if float(strands[i]["curl_to"]) >= 1.0:
			continue
		var d := point.distance_to(curl_position(i))
		if d <= best_d:
			best = i
			best_d = d
	return best


## Kıvrılmayı bekleyen ilk işaretli tutam; yoksa -1
func first_curl_target() -> int:
	for i: int in curl_marks:
		if float(strands[i]["curl_to"]) < 1.0:
			return i
	return -1


## Tutam kıvrılır (dalga yumuşakça açılır)
func set_curl(i: int) -> void:
	strands[i]["curl_to"] = 1.0


## Topuzun ortası (toka buraya takılır)
func clip_position() -> Vector2:
	return center + Vector2(0.0, -radius * 1.3)


## Toka bu noktaya bırakılırsa takılır mı (cömert)
func clip_near(point: Vector2) -> bool:
	return point.distance_to(clip_position()) <= radius * Settings.CLIP_REACH


## Toka takıldı: saç tepede topuz olur
func put_clip(shape: String) -> void:
	clip = shape
	clip_amount = 0.0
	_clip_texture = Settings.texture("toka_" + clip)


func add_accessory(id: String, at: Vector2) -> void:
	accessories.append({"id": id, "at": at, "rot": randf_range(-0.2, 0.2), "texture": Settings.texture(id)})
	queue_redraw()


## Nokta başın üstünde mi (aksesuar bırakmak için; cömert)
func on_head(point: Vector2) -> bool:
	return point.distance_to(center) <= radius * Settings.STICK_REACH


## İpucu: lekeler, düğümler ve kesik çizgi kısa süre sarı parlar
func flash() -> void:
	_flash = 1.0


func _process(delta: float) -> void:
	_time += delta
	_flash = move_toward(_flash, 0.0, delta * 0.8)
	clip_amount = move_toward(clip_amount, 1.0, delta * 3.0)
	for st in strands:
		st["curl"] = move_toward(float(st["curl"]), float(st["curl_to"]), delta * 2.5)
	queue_redraw()


# --- Çizim ---

## Saçın renkleri (açık, ana, koyu): dye kadar boyanın rengine dönmüş, tozlu ve ıslak hali
func shades(dye: float = 0.0, damp: float = 0.0) -> Array[Color]:
	var colors: Array = Settings.HAIR_COLORS.get(color, Settings.HAIR_COLORS["kahve"])
	var out: Array[Color] = [colors[0], colors[1], colors[2]]
	if dye > 0.0 and Settings.HAIR_COLORS.has(dye_color):
		for k in 3:
			out[k] = out[k].lerp(Settings.HAIR_COLORS[dye_color][k], dye)
	var dull := _dirtiness()
	var wet := minf(1.0, wetness() + damp)
	out[0] = out[0].lerp(DIRT, 0.35 * dull).darkened(0.18 * wet)
	out[1] = out[1].lerp(DIRT, 0.35 * dull).darkened(0.18 * wet)
	out[2] = out[2].darkened(0.15 * wet)
	return out


func _draw() -> void:
	var all: Array[PackedVector2Array] = []
	var dyed := 0.0
	for i in strands.size():
		all.append(points(i))
		dyed += float(strands[i]["dye"]) / strands.size()
	var base := shades(dyed)
	var cap := _cap()
	var bun := clip != "" and clip_amount > 0.0
	# Dış hat: kepçe, topuz ve bütün tutamlar kalın koyu çizgiyle (tek parça görünür)
	draw_colored_polygon(_grow(cap, 3.0), OUT)
	if bun:
		Cizim.daire(self, clip_position(), _bun_radius() + 3.0, OUT)
	for i in strands.size():
		_draw_hair_strand(i, all[i], OUT, 6.0)
	draw_colored_polygon(cap, base[1])
	for i in strands.size():
		_draw_hair_strand(i, all[i], _shade(i)[1], 0.0)
	# Işık: düz tutamın kökünden ortasına açık çizgi, kıvırcık tutamın her topunda parıltı
	for i in strands.size():
		var pts := all[i]
		var curl := float(strands[i]["curl"])
		if curl > 0.0:
			for ball in _curl_balls(pts, _width(i)):
				var r := ball.z * curl
				draw_arc(Vector2(ball.x, ball.y), r * 0.55, deg_to_rad(200.0), deg_to_rad(290.0), 6, Color(_shade(i)[0], 0.95), maxf(2.0, r * 0.25), true)
			continue
		var n := maxi(2, int(pts.size() * 0.6))
		if pts.size() >= 3:
			draw_polyline(pts.slice(1, n), Color(_shade(i)[0], 0.9), WIDTH * 0.22, true)
	_draw_cap_shine(base[0])
	if bun:
		Cizim.daire(self, clip_position(), _bun_radius() + 4.0, OUT)
		_draw_bun(base)
		_draw_clip()
	for i in strands.size():
		if float(strands[i]["knot"]) > 0.0:
			_draw_knot(knot_position(i), float(strands[i]["knot"]), base[2])
	for i in spots.size():
		_draw_spot(spot_position(i), float(spots[i]["p"]))
	for i: int in curl_marks:
		if float(strands[i]["curl_to"]) < 1.0:
			_draw_mark(point_along(i, 0.2))
	if hold_strand != -1:
		_draw_gauge(curl_position(hold_strand), hold_progress)
	if guide > 0.0:
		_draw_guide()
	for item in accessories:
		_draw_accessory(item)


func _shade(i: int) -> Array[Color]:
	return shades(float(strands[i]["dye"]), float(strands[i]["damp"]))


func _width(i: int) -> float:
	return WIDTH * (1.0 + FLUFF_WIDTH * float(strands[i]["fluff"]))


# Tutam: düzse incelen şerit; kıvırcıksa (curl) şerit incelir, boyunca yuvarlak toplar büyür
func _draw_hair_strand(i: int, pts: PackedVector2Array, fill: Color, extra: float) -> void:
	var curl := float(strands[i]["curl"])
	var width := _width(i)
	_draw_strand(pts, fill, extra, width * (1.0 - 0.45 * curl))
	if curl <= 0.0:
		return
	for ball in _curl_balls(pts, width):
		Cizim.daire(self, Vector2(ball.x, ball.y), ball.z * curl + extra / 2.0, fill)


# Kıvırcık tutamın topları (x, y, yarıçap): kökten uca eşit aralıkla, uca doğru biraz küçülür
func _curl_balls(pts: PackedVector2Array, width: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var gap := width * CURL_GAP
	var total := (pts.size() - 1) * SEG
	var d := gap * 0.6
	while d <= total:
		var k := d / SEG
		var a := mini(int(k), pts.size() - 1)
		var b := mini(a + 1, pts.size() - 1)
		var at := pts[a].lerp(pts[b], k - a)
		out.append(Vector3(at.x, at.y, width * CURL_BALL * (1.0 - 0.3 * d / maxf(total, 1.0))))
		d += gap
	return out


# Bukle işareti: tutamın dibinde beyaz yuvarlak içinde pembe kıvrım (ipucunda parlar)
func _draw_mark(at: Vector2) -> void:
	if _flash > 0.0:
		Cizim.daire(self, at, 16.0 + 8.0 * _flash, Color(GLOW, 0.6 * _flash))
	Cizim.daire(self, at, 13.0, OUT)
	Cizim.daire(self, at, 10.0, Color.WHITE)
	var spiral := PackedVector2Array()
	for k in 18:
		var t := k / 17.0
		spiral.append(at + Vector2.from_angle(t * TAU * 1.6) * (1.5 + 6.0 * t))
	draw_polyline(spiral, MARK, 3.0, true)


# Maşanın göstergesi: tutamın üstünde beyaz halka, doldukça pembe yay
func _draw_gauge(at: Vector2, amount: float) -> void:
	draw_arc(at, 22.0, 0.0, TAU, 32, OUT, 10.0, true)
	draw_arc(at, 22.0, 0.0, TAU, 32, Color.WHITE, 6.0, true)
	if amount > 0.0:
		draw_arc(at, 22.0, -PI / 2.0, -PI / 2.0 + TAU * amount, 32, MARK, 6.0, true)


func _bun_radius() -> float:
	return radius * 0.45 * clip_amount


# Topuz: tepede yuvarlak saç yumağı, sarmal ışık çizgileriyle
func _draw_bun(base: Array[Color]) -> void:
	var at := clip_position()
	var r := _bun_radius()
	Cizim.daire(self, at, r, base[1])
	for k in 3:
		var arc := PackedVector2Array()
		for j in 9:
			var a := deg_to_rad(lerpf(200.0, 330.0, j / 8.0) + k * 40.0)
			arc.append(at + Vector2.from_angle(a) * r * (0.75 - k * 0.18))
		draw_polyline(arc, Color(base[k % 2 * 2], 0.85), 4.0, true)


# Toka: topuzun önünde, sağ altında
func _draw_clip() -> void:
	if _clip_texture == null:
		return
	var texture := _clip_texture
	var w := radius * 0.8 * clip_amount
	var at := clip_position() + Vector2(radius * 0.28, radius * 0.22) * clip_amount
	draw_set_transform(at, 0.2, Vector2.ONE)
	draw_texture_rect(texture, Rect2(-Vector2.ONE * w / 2.0, Vector2.ONE * w), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Saç kepçesi: kafanın tepesini örten yay (yanlarda incelir, gözlere inmez)
func _cap() -> PackedVector2Array:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var a0 := deg_to_rad(span.x - 6.0)
	var a1 := deg_to_rad(span.y + 6.0)
	for k in 25:
		var a := lerpf(a0, a1, k / 24.0)
		outer.append(center + Vector2.from_angle(a) * radius * 1.02)
		inner.append(center + Vector2.from_angle(a) * radius * (0.72 + 0.24 * absf(cos(a))))
	inner.reverse()
	outer.append_array(inner)
	return outer


func _draw_cap_shine(light: Color) -> void:
	var arc := PackedVector2Array()
	for k in 9:
		var a := deg_to_rad(lerpf(-140.0, -95.0, k / 8.0))
		arc.append(center + Vector2.from_angle(a) * radius * 0.9)
	draw_polyline(arc, Color(light.lightened(0.3), 0.8), 5.0, true)


# Şeklin her noktası ortadan dışarı kaydırılmış hali (kaba dış hat)
func _grow(polygon: PackedVector2Array, amount: float) -> PackedVector2Array:
	var grown := Geometry2D.offset_polygon(polygon, amount)
	return grown[0] if not grown.is_empty() else polygon


# Tutam: kökte kalın, uca doğru incelen şerit ve yuvarlak uç; extra dış hat payı
func _draw_strand(pts: PackedVector2Array, fill: Color, extra: float, width: float = WIDTH) -> void:
	if pts.size() < 2:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := pts.size()
	for k in n:
		var a := pts[maxi(k - 1, 0)]
		var b := pts[mini(k + 1, n - 1)]
		var normal := (b - a).orthogonal().normalized()
		var w := (width * (1.0 - 0.45 * k / float(n - 1)) + extra) / 2.0
		left.append(pts[k] + normal * w)
		right.append(pts[k] - normal * w)
	right.reverse()
	left.append_array(right)
	if Geometry2D.triangulate_polygon(left).is_empty():
		draw_polyline(pts, fill, width * 0.8 + extra, true)
	else:
		draw_colored_polygon(left, fill)
	Cizim.daire(self, pts[0], (width + extra) / 2.0, fill)
	Cizim.daire(self, pts[n - 1], (width * 0.55 + extra) / 2.0, fill)


# Düğüm: tutamın üstünde karmakarışık küçük yumak (çözüldükçe küçülür)
func _draw_knot(at: Vector2, amount: float, dark: Color) -> void:
	var r := 13.0 * (0.4 + 0.6 * amount)
	if _flash > 0.0:
		Cizim.daire(self, at, r + 10.0 * _flash, Color(GLOW, 0.6 * _flash))
	var loops := PackedVector2Array()
	for k in 40:
		var t := k / 39.0 * TAU * 2.5
		loops.append(at + Vector2(cos(t * 1.0) * r * (0.6 + 0.4 * sin(t * 2.3)), sin(t * 1.3) * r * 0.8))
	draw_polyline(loops, OUT, 7.0, true)
	draw_polyline(loops, dark, 3.5, true)


# Leke: toz (kahverengi benekler) → köpük (beyaz baloncuklar) → su damlaları → temiz
func _draw_spot(at: Vector2, p: float) -> void:
	var dirt := clampf(1.0 - p, 0.0, 1.0)
	var foam := p if p < 1.0 else clampf(2.0 - p, 0.0, 1.0)
	var drops := clampf(p - 1.0, 0.0, 1.0) if p < 2.0 else clampf(3.0 - p, 0.0, 1.0)
	if _flash > 0.0 and p < 3.0:
		Cizim.daire(self, at, 26.0 + 8.0 * _flash, Color(GLOW, 0.5 * _flash))
	if dirt > 0.05:
		# Toz: gri benekler ve saça takılmış küçük yeşil yaprak
		for o in [Vector2(-9, -2), Vector2(8, -8), Vector2(3, 9), Vector2(-4, 10)]:
			Cizim.daire(self, at + o, 6.0 * dirt + 2.0, Color(OUT, 0.6 * dirt))
			Cizim.daire(self, at + o, 6.0 * dirt, Color(DUST, dirt))
		var leaf := PackedVector2Array([at + Vector2(-2, -4), at + Vector2(10, -16) * dirt + Vector2(-2, -4), at + Vector2(18, -2) * dirt + Vector2(-2, -4), at + Vector2(8, 4) * dirt + Vector2(-2, -4)])
		draw_colored_polygon(Geometry2D.offset_polygon(leaf, 2.5)[0], Color(OUT, dirt))
		draw_colored_polygon(leaf, Color(LEAF, dirt))
	if foam > 0.0:
		for o in [Vector2(-10, 0), Vector2(8, -6), Vector2(4, 9), Vector2(-3, -12), Vector2(13, 6)]:
			var r := 9.0 * foam
			Cizim.daire(self, at + o, r + 2.0, Color(OUT, 0.6 * foam))
			Cizim.daire(self, at + o, r, Color(FOAM, foam))
			Cizim.daire(self, at + o + Vector2(-r * 0.35, -r * 0.35), r * 0.25, Color(1, 1, 1, foam))
	if drops > 0.05:
		for o in [Vector2(-9, 6), Vector2(6, 12), Vector2(10, -4)]:
			var r := 4.5 * drops
			var drop := PackedVector2Array([at + o + Vector2(0, -r * 2.0), at + o + Vector2(r, 0), at + o + Vector2(0, r), at + o + Vector2(-r, 0)])
			draw_colored_polygon(drop, Color(DROP, drops))
			Cizim.daire(self, at + o, r, Color(DROP, drops))


# Kesik çizgi: tutamların kesileceği yay (beyaz zeminli koyu kesik çizgi); ipucunda parlar
func _draw_guide() -> void:
	var low := INF
	var high := -INF
	for i in strands.size():
		var pts := points(i, _cut_length(i))
		var a := (pts[pts.size() - 1] - center).angle()
		if float(strands[i]["side"]) < 0.0 and a > 0.0:
			a -= TAU
		low = minf(low, a)
		high = maxf(high, a)
	low -= 0.3
	high += 0.3
	var dash := 0.09
	var a := low
	while a < high:
		var b := minf(a + dash, high)
		var p0 := center + Vector2.from_angle(a) * guide
		var p1 := center + Vector2.from_angle(b) * guide
		if _flash > 0.0:
			draw_line(p0, p1, Color(GLOW, _flash), 14.0, true)
		draw_line(p0, p1, Color.WHITE, 8.0, true)
		draw_line(p0, p1, OUT, 4.0, true)
		a += dash * 1.8


func _draw_accessory(item: Dictionary) -> void:
	var texture: Texture2D = item["texture"]
	var width := float(Settings.ACCESSORIES[item["id"]]["size"])
	var size := texture.get_size() * width / texture.get_width()
	draw_set_transform(item["at"], float(item["rot"]), Vector2.ONE)
	draw_texture_rect(texture, Rect2(-size / 2.0, size), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
