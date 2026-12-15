extends Node2D
# Şantiyede yapılan yapı (Building): kodla, katmanlarla çizilir. Düğümün merkezi yapının ortasında zemin çizgisi;
# u = size / 2, y yukarı doğru eksi. Hepsi çukur (dig: toprak kazıldıkça derinleşir, solda toprak yığını büyür) ve temelle
# (found: beton çukuru doldurur, zeminin biraz üstünde düz bir taban olur) başlar; sonra yapı tipine göre:
#   tugla  tuğla ev: duvar (rows: alttan üste tuğla sıraları, her sıranın rengi) → pencereler (window_slots) → kapı →
#          çatı (vinçle iner) → çatı boyası (paint: soldan sağa, renk paint_color)
#   kutuk  kütük ev: kütük yığını (logs: log_count kat, vinçle iner) → çiviler (nail_hits) → kapı → çatı
#   ahir   ahır: tahta paneller (panels: soldan sağa yuvalar) → çiviler → kapı → duvar boyası (wall_paint) → çatı
#   okul   tuğla ev gibi (dört pencere, büyük kapı) + çatının tepesine zil
#   kule   saat kulesi: üç taş kat (alttan üste) → kapı → çatı → saat
#   agac_ev ağaç ev (temel yok; ağaç hazır): platform vinçle → çiviler → duvar kutusu → kapı (platformda) → çatı →
#          merdiven basamakları (alttan üste)
#   kus_evi kuş evi (temel yok): direk → kutu vinçle (çatısıyla) → delik (şekli seçilir) → kutu boyanır
# Yeni yapıların parçaları genel yuvalardadır (slots: parça → konanlar; slot_points); kasaba işi is_yeri.gd de aynı
# yuvaları kullanır.
# ghost: sırası gelen parçanın yeri yarı saydam beyaz görünür (çocuk nereye koyacağını görsün; seçimi belli etmez).
# Bitince pencereler yanar (lit), hayvan girerken kapı açılır (door_open). Sipariş balonu da bunu kullanır:
# show_finished(sipariş). Pencere ve kapı görselleri raftaki aletlerle aynı SVG'ler; tuğla sırası, kütük, panel ve çatı
# kodla çizilir (svg_uret.py aynı ölçülerle çizer).

const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")

const OUT := Color("3b2f6b")
const DIRT := Color("b9835a")
const DIRT_DARK := Color("7e5236")
const CONCRETE := Color("c3c7d3")
const CONCRETE_DARK := Color("9298ab")
const MORTAR := Color("f1eadf")
const ROOF_BARE := Color("e6d6bb")
const ROOF_BARE_DARK := Color("c4ae8c")
const LOG := Color("c98b4e")
const LOG_LIGHT := Color("e8b273")
const LOG_RING := Color("f2cf98")
const BOARD := Color("e8b679")
const BOARD_DARK := Color("b98245")
const NAIL := Color("aeb6c8")
const GLOW := Color("ffe27a")
const FLAG := Color("ff8a3d")
## Çukur (u biriminde): üstteki ve dipteki yarım genişlik, derinlik
const PIT_HALF := 0.84
const PIT_HALF_BOTTOM := 0.66
const PIT_DEPTH := 0.3
## Temel: yarım genişlik ve üst kenarı (zeminin biraz üstünde)
const SLAB_HALF := 0.88
const SLAB_TOP := -0.1
## Duvar: yarım genişlik ve bir tuğla sırasının yüksekliği (tuğla sırası görseli de bu oranda)
const WALL_HALF := 0.75
const ROW_H := 0.22
## Kütük: yarım genişlik (duvardan taşar) ve bir kütüğün yüksekliği
const LOG_HALF := 0.82
const LOG_H := 0.24
## Ahır: duvar yüksekliği ve bir panelin genişliği (PANELS panel duvarı kaplar)
const BARN_H := 1.1
const PANEL_W := 0.5
## Pencere: yuvaların ortaları ve boyu
const WINDOW_SLOTS: Array[Vector2] = [Vector2(-0.5, -0.88), Vector2(0.5, -0.88), Vector2(-0.5, -0.44), Vector2(0.5, -0.44)]
const WINDOW_SIZE := 0.4
## Kapı görsellerinin tuvali (en büyük kapının boyunda; kapı tuvalin altında durur) ve kapıların görünen boyu
const DOOR_CANVAS := Vector2(0.6, 0.94)
const DOOR_BOTTOM := 0.97
const DOOR_SIZES := {"kucuk": Vector2(0.3, 0.46), "orta": Vector2(0.42, 0.68), "buyuk": Vector2(0.56, 0.88)}
## Çatı: yarım genişlik; görselinin tuvali (çatının tabanı tuvalin ROOF_BASE oranında)
const ROOF_HALF := 0.98
const ROOF_CANVAS_H := 0.8
const ROOF_BASE := 0.94
## Ağaç ev: platformun üstü, duvar kutusunun yarım genişliği ve yüksekliği, merdivenin yeri
const PLATFORM_Y := -0.55
const PLATFORM_HALF := 0.85
const TREE_WALL_HALF := 0.62
const TREE_WALL_H := 0.75
const LADDER_X := -1.0
## Kuş evi: direğin tepesi, kutunun yarım genişliği ve yüksekliği, kutunun çatısının yüksekliği
const POLE_TOP := -1.0
const BOX_HALF := 0.4
const BOX_H := 0.5
const BOX_ROOF := 0.32
## Saat kulesi: taş katların yüksekliği ve sayısı
const TIER_H := 0.42
const TIERS := 3
## Temeli (çukur ve beton) olan yapılar
const FOUNDATION: Array[String] = ["tugla", "kutuk", "ahir", "okul", "kule"]
const TRUNK := Color("a8723f")
const LEAF := Color("6fcf5a")
const LEAF_DARK := Color("4e9e3e")
const STONE := Color("cfd5e3")
const STONE_DARK := Color("9aa4bc")
const BOX_ROOF_COLOR := Color("c2603a")
## Çivi başının yarıçapı ve dışarıda kalan çivinin uzunluğu (vurulmamışken)
const NAIL_R := 0.055
const NAIL_LEN := 0.16

var size: float = 340.0
var building: String = "tugla"
var dig: float = 0.0
var found: float = 0.0
var rows: Array[String] = []
var window_shape: String = "kare"
var window_count: int = 2
var window_slots: Array[int] = []
var log_count: int = 4
var logs: int = 0
var panels: Array[int] = []
var show_nails: bool = false
var nail_hits: Array[int] = []
var door: String = ""
var roof: String = ""
var paint: float = 0.0
var wall_paint: float = 0.0
var paint_color: String = "kirmizi"
var lit: float = 0.0
var door_open: float = 0.0
## Genel yuvalar: parça → konan aletlerin adları ("" boş); ağaç evin basamak sayısı
var slots: Dictionary = {}
var rung_count: int = 4
## Düzleme (SMOOTH; evlerde kullanılmaz, kasaba işleri is_yeri.gd)
var smooth: float = 0.0
## Toprak altı (çukurdaki beton) çizilsin mi (haritada ve balonda çizilmez)
var underground: bool = true
## Mikserin oluğu (ekranda): beton buradan çukura akar; INF: akmıyor
var stream_from: Vector2 = Vector2.INF
## Sırası gelen parça: "", "pit", "wall", "windows", "door", "roof", "logs", "panels", "nails"
var ghost: String = ""

var _time: float = 0.0
var _textures := {}                   # çizimde kullanılan görseller (çizim komutu dokuyu tutmaz, burada tutulur)


func setup(building_size: float) -> void:
	size = building_size
	queue_redraw()


## Siparişin yapısı boş arsadan başlar (ahırda çukur kazılmış)
func begin(order: Dictionary) -> void:
	building = order["building"]
	dig = 1.0 if Settings.BUILDINGS[building].get("dug", false) or not building in FOUNDATION else 0.0
	found = 0.0
	rows.clear()
	window_shape = order["window"]
	window_count = int(order["windows"]) if building in ["tugla", "okul"] else 0
	window_slots.clear()
	log_count = int(order["logs"])
	logs = 0
	panels.clear()
	show_nails = false
	nail_hits.clear()
	for k in nail_points().size():
		nail_hits.append(0)
	door = ""
	roof = ""
	paint = 0.0
	wall_paint = 0.0
	paint_color = order["color"]
	lit = 0.0
	door_open = 0.0
	ghost = ""
	rung_count = int(order.get("rungs", 4))
	_init_slots()
	queue_redraw()


# Yapının adımlarındaki genel yuvaları boşaltır
func _init_slots() -> void:
	slots.clear()
	for st: Dictionary in Settings.BUILDINGS[building]["steps"]:
		var part: String = st.get("part", "")
		var points := slot_points(part)
		if not points.is_empty():
			var empty: Array[String] = []
			for k in points.size():
				empty.append("")
			slots[part] = empty


## Bitmiş hali (sipariş balonu)
func show_finished(order: Dictionary) -> void:
	begin(order)
	dig = 1.0
	found = 1.0
	door = order["door"]
	roof = order["roof"]
	match building:
		"tugla":
			rows.assign(order["pattern"])
			for i in window_count:
				window_slots.append(i)
			paint = 1.0
		"kutuk":
			logs = log_count
			_finish_nails()
		"ahir":
			for i in Settings.PANELS:
				panels.append(i)
			_finish_nails()
			wall_paint = 1.0
		"okul":
			rows.assign(order["pattern"])
			for i in window_count:
				window_slots.append(i)
			paint = 1.0
		"agac_ev":
			_finish_nails()
		"kus_evi":
			paint = 1.0
	for st: Dictionary in Settings.BUILDINGS[building]["steps"]:
		var part: String = st.get("part", "")
		if slots.has(part):
			for k in slots[part].size():
				slots[part][k] = st["tool"] if st.has("tool") else st["prefix"] + str(order[st["choice"]])


func _finish_nails() -> void:
	show_nails = true
	for k in nail_hits.size():
		nail_hits[k] = Settings.HAMMER_HITS


## Haritada ve kayıtta yapının hali
func to_dict() -> Dictionary:
	return {"building": building, "rows": rows.duplicate(), "window": window_shape, "slots": window_slots.duplicate(),
		"logs": logs, "door": door, "roof": roof, "color": paint_color, "paint": paint, "wall_paint": wall_paint,
		"parts": slots.duplicate(true), "rungs": rung_count}


func from_dict(item: Dictionary) -> void:
	building = item.get("building", "tugla")
	dig = 1.0
	found = 1.0
	rows.assign(item.get("rows", []))
	window_shape = item.get("window", "kare")
	window_slots.assign(item.get("slots", []))
	window_count = window_slots.size()
	logs = int(item.get("logs", 0))
	log_count = maxi(logs, 1)
	panels.clear()
	if building == "ahir":
		for i in Settings.PANELS:
			panels.append(i)
	rung_count = int(item.get("rungs", 4))
	slots.clear()
	var parts: Dictionary = item.get("parts", {})
	for part: String in parts:
		var ids: Array[String] = []
		ids.assign(parts[part])
		slots[part] = ids
	nail_hits.clear()
	for k in nail_points().size():
		nail_hits.append(0)
	if building != "tugla":
		_finish_nails()
	door = item.get("door", "")
	roof = item.get("roof", "")
	paint_color = item.get("color", "kirmizi")
	paint = float(item.get("paint", 0.0))
	wall_paint = float(item.get("wall_paint", 0.0))
	queue_redraw()


# --- Sorgular (ekran koordinatı) ---

func unit() -> float:
	return size / 2.0 * global_scale.y


func _u(p: Vector2) -> Vector2:
	return to_global(p * size / 2.0)


func _local(point: Vector2) -> Vector2:
	return to_local(point) / (size / 2.0)


## Nokta yapının çevresinde mi (margin: cömertlik)
func contains(point: Vector2, margin: float = 1.0) -> bool:
	var p := _local(point)
	return absf(p.x) <= 1.0 * margin and p.y >= wall_top() - 0.9 * margin and p.y <= 0.45 * margin


## Duvarın tepesi (çatı buraya oturur; yapı tipine göre)
func wall_top() -> float:
	match building:
		"kutuk":
			return SLAB_TOP - log_count * LOG_H
		"ahir":
			return SLAB_TOP - BARN_H
		"agac_ev":
			return PLATFORM_Y - TREE_WALL_H
		"kus_evi":
			return POLE_TOP - BOX_H
		"kule":
			return SLAB_TOP - TIERS * TIER_H
	return SLAB_TOP - Settings.WALL_ROWS * ROW_H


## Kapının durduğu zemin (ağaç evde platform)
func floor_y() -> float:
	return PLATFORM_Y if building == "agac_ev" else SLAB_TOP


func pit_global() -> Vector2:
	return _u(Vector2(0.0, PIT_DEPTH * 0.3))


## Nokta çukurun üstünde mi (yatayda çukurun genişliği, dikeyde zeminin biraz altından yukarısı; above: yukarı uzanım)
func over_pit(point: Vector2, above: float) -> bool:
	var p := _local(point)
	return absf(p.x) <= PIT_HALF + 0.1 and p.y <= PIT_DEPTH + 0.15 and p.y >= -above


func next_row_global() -> Vector2:
	return _u(Vector2(0.0, SLAB_TOP - (rows.size() + 0.5) * ROW_H))


func wall_center_global() -> Vector2:
	return _u(Vector2(0.0, (SLAB_TOP + wall_top()) / 2.0))


## Temelin üstünün ortası (kütük yığını buraya oturur)
func base_global() -> Vector2:
	return _u(Vector2(0.0, SLAB_TOP))


func window_global(slot: int) -> Vector2:
	return _u(WINDOW_SLOTS[slot])


## İlk boş pencere yuvası (yoksa -1)
func free_window() -> int:
	for i in window_count:
		if not i in window_slots:
			return i
	return -1


## Noktaya en yakın boş pencere yuvası (reach x u uzaklıkta değilse -1)
func nearest_free_window(point: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach * unit()
	for i in window_count:
		if i in window_slots:
			continue
		var d := point.distance_to(window_global(i))
		if d <= best_d:
			best = i
			best_d = d
	return best


func panel_global(slot: int) -> Vector2:
	return _u(Vector2(-WALL_HALF + PANEL_W * (slot + 0.5), SLAB_TOP - BARN_H / 2.0))


func free_panel() -> int:
	for i in Settings.PANELS:
		if not i in panels:
			return i
	return -1


## Noktaya en yakın boş panel yuvası (yatayda yakınlık; reach x u uzaklıkta değilse -1)
func nearest_free_panel(point: Vector2, reach: float) -> int:
	var p := _local(point)
	if p.y < SLAB_TOP - BARN_H - 0.3 or p.y > 0.3:
		return -1
	var best := -1
	var best_d := reach
	for i in Settings.PANELS:
		if i in panels:
			continue
		var d := absf(p.x - (-WALL_HALF + PANEL_W * (i + 0.5)))
		if d <= best_d:
			best = i
			best_d = d
	return best


## Çivilerin yerleri (u biriminde; yapı tipine göre: kütüklerin uçlarında, panellerin birleştiği yerlerde)
func nail_points() -> Array[Vector2]:
	var out: Array[Vector2] = []
	match building:
		"kutuk":
			for y in [SLAB_TOP - LOG_H * 0.5, SLAB_TOP - LOG_H * (log_count - 0.5)]:
				out.append(Vector2(-LOG_HALF + 0.17, y))
				out.append(Vector2(LOG_HALF - 0.17, y))
		"ahir":
			# Yan panellerin üst ve alt kuşaklarında
			for y in [SLAB_TOP - BARN_H + 0.1, SLAB_TOP - 0.1]:
				out.append(Vector2(-WALL_HALF + PANEL_W * 0.5, y))
				out.append(Vector2(WALL_HALF - PANEL_W * 0.5, y))
		"agac_ev":
			for x in [-0.62, -0.21, 0.21, 0.62]:
				out.append(Vector2(x, PLATFORM_Y + 0.06))
	return out


func nail_global(index: int) -> Vector2:
	return _u(nail_points()[index])


## Noktadaki (reach x u yakınındaki) henüz girmemiş çivi (yoksa -1)
func nail_at(point: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach * unit()
	for i in nail_hits.size():
		if nail_hits[i] >= Settings.HAMMER_HITS:
			continue
		var d := point.distance_to(nail_global(i))
		if d <= best_d:
			best = i
			best_d = d
	return best


## Sıradaki (ilk girmemiş) çivi (yoksa -1)
func free_nail() -> int:
	for i in nail_hits.size():
		if nail_hits[i] < Settings.HAMMER_HITS:
			return i
	return -1


func door_global(door_size: String = "") -> Vector2:
	var s: Vector2 = DOOR_SIZES.get(door if door_size == "" else door_size, DOOR_SIZES["orta"])
	return _u(Vector2(0.0, floor_y() - s.y / 2.0))


## Kapının alt kenarının ortası (kapı görselinin uç noktası buraya oturur)
func door_base_global() -> Vector2:
	return _u(Vector2(0.0, floor_y()))


## Kapının yerine yakın mı (cömert: kapı yerinin çevresi)
func near_door(point: Vector2, reach: float) -> bool:
	return point.distance_to(_u(Vector2(0.0, floor_y() - 0.3))) <= reach * unit()


## Çatının oturduğu yer (duvarın tepesinin ortası)
func roof_global() -> Vector2:
	return _u(Vector2(0.0, wall_top()))


## Çatının ortası (boyanırken)
func roof_center_global() -> Vector2:
	return _u(Vector2(0.0, wall_top() - 0.3))


## Nokta çatının üstünde mi (cömert)
func over_roof(point: Vector2, margin: float = 1.0) -> bool:
	var p := _local(point)
	return absf(p.x) <= (ROOF_HALF + 0.05) * margin and p.y <= wall_top() + 0.12 * margin and p.y >= wall_top() - 0.8 * margin


## Nokta duvarın (ahırda panellerin) üstünde mi (cömert)
func over_wall(point: Vector2) -> bool:
	var p := _local(point)
	return absf(p.x) <= WALL_HALF + 0.12 and p.y >= wall_top() - 0.1 and p.y <= SLAB_TOP + 0.1


# --- Genel uçlar (oyun bunları çağırır; kasaba işi is_yeri.gd kendi parçaları için ezer) ---

## Nokta düzlenecek yüzeyin üstünde mi (evde düzleme yok)
func over_smooth(_point: Vector2) -> bool:
	return false


## Nokta boyanacak parçanın üstünde mi (evde çatı, ahırın duvarı ya da kuş evinin kutusu)
func over_paint(part: String, point: Vector2) -> bool:
	if part == "box_paint":
		var p := _local(point)
		return absf(p.x) <= BOX_HALF + 0.2 and p.y >= POLE_TOP - BOX_H - BOX_ROOF - 0.1 and p.y <= POLE_TOP + 0.15
	return over_wall(point) if part == "wall_paint" else over_roof(point)


## Boyanın ilerlemesi (0..1)
func paint_of(part: String) -> float:
	return wall_paint if part == "wall_paint" else paint


func add_paint(part: String, amount: float) -> void:
	if part == "wall_paint":
		wall_paint = minf(1.0, wall_paint + amount)
	else:
		paint = minf(1.0, paint + amount)


## Genel yuvaların yerleri (u biriminde; aletin uç noktası buraya oturur): yeni yapıların parçaları (evin eski parçaları
## oyunda ayrı ele alınır; kasaba işi is_yeri.gd kendi yuvalarıyla ezer)
func slot_points(part: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	match part:
		"platform":
			out.append(Vector2(0.0, PLATFORM_Y + 0.06))
		"treewall":
			out.append(Vector2(0.0, PLATFORM_Y - TREE_WALL_H / 2.0))
		"rungs":
			for k in rung_count:
				out.append(Vector2(LADDER_X, PLATFORM_Y * (k + 1) / (rung_count + 1)))
		"pole":
			out.append(Vector2(0.0, 0.0))
		"box":
			out.append(Vector2(0.0, POLE_TOP))
		"hole":
			out.append(Vector2(0.0, POLE_TOP - BOX_H * 0.5))
		"tiers":
			for k in TIERS:
				out.append(Vector2(0.0, SLAB_TOP - (k + 0.5) * TIER_H))
		"clock":
			out.append(Vector2(0.0, SLAB_TOP - (TIERS - 0.5) * TIER_H))
		"bell":
			out.append(Vector2(0.0, wall_top() - roof_height(roof) + 0.02))
	return out


## Noktaya en yakın boş (sırası gelmiş) yuva (reach x u uzaklıkta değilse -1)
func nearest_free_slot(part: String, point: Vector2, reach: float) -> int:
	if not slots.has(part):
		return -1
	var best := -1
	var best_d := reach * unit()
	for i in slots[part].size():
		if slots[part][i] != "" or not _slot_open(part, i):
			continue
		var d := point.distance_to(slot_global(part, i))
		if d <= best_d:
			best = i
			best_d = d
	return best


# Basamaklar ve taş katlar alttan üste sırayla
func _slot_open(part: String, index: int) -> bool:
	if part in ["rungs", "tiers"]:
		return index == 0 or slots[part][index - 1] != ""
	return true


func slot_global(part: String, index: int) -> Vector2:
	return _u(slot_points(part)[index])


func fill_slot(part: String, index: int, id: String) -> void:
	slots[part][index] = id


func free_slot(part: String) -> int:
	if not slots.has(part):
		return -1
	for i in slots[part].size():
		if slots[part][i] == "" and _slot_open(part, i):
			return i
	return -1


func _slot_id(part: String, index: int) -> String:
	if not slots.has(part) or index >= slots[part].size():
		return ""
	return slots[part][index]


## Çatının tepesinin yüksekliği (zil çatının tepesine oturur)
static func roof_height(shape: String) -> float:
	return {"ucgen": 0.72, "kubbe": 0.66}.get(shape, 0.24)


## Kutlamada ışıltıların çıktığı yer
func center_global() -> Vector2:
	return wall_center_global()


# --- Çizim ---

## Çatının çokgeni (u biriminde, tabanın ortasına göre; svg_uret.py roof_points ile aynı)
static func roof_points(shape: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		"ucgen":
			pts = PackedVector2Array([Vector2(-ROOF_HALF, 0.0), Vector2(0.0, -0.72), Vector2(ROOF_HALF, 0.0)])
		"kubbe":
			for k in 33:
				var a := PI + PI * k / 32.0
				pts.append(Vector2(cos(a) * ROOF_HALF, sin(a) * 0.66))
		_:
			pts = PackedVector2Array([Vector2(-ROOF_HALF, 0.0), Vector2(-ROOF_HALF, -0.24), Vector2(ROOF_HALF, -0.24), Vector2(ROOF_HALF, 0.0)])
	return pts


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var u := size / 2.0
	if building in FOUNDATION:
		_draw_pile(u)
		if found < 1.0:
			_draw_pit(u)
		_draw_concrete(u)
		_draw_stream(u)
	match building:
		"agac_ev":
			_draw_tree_house(u)
		"kus_evi":
			_draw_bird_house(u)
		"kule":
			for i in TIERS:
				if _slot_id("tiers", i) != "":
					_draw_tier(u, i)
	for i in rows.size():
		_draw_row(u, i, rows[i])
	for i in logs:
		_draw_log(u, i)
	for i in panels:
		_draw_panel(u, i)
	if wall_paint > 0.0:
		_draw_wall_paint(u)
	if show_nails:
		for i in nail_hits.size():
			_draw_nail(u, i)
	for slot in window_slots:
		_draw_window(u, slot)
	if door != "":
		_draw_door(u)
	if _slot_id("clock", 0) != "":
		_draw_item(u, _slot_id("clock", 0), slot_points("clock")[0])
	if roof != "":
		_draw_roof(u)
	if _slot_id("bell", 0) != "":
		_draw_item(u, _slot_id("bell", 0), slot_points("bell")[0])
	_draw_ghost(u)


# Yuvadaki parçanın görseli: aletin uç noktası yuvaya gelir (scale_by: büyüme, tint: boya)
func _draw_item(u: float, id: String, at: Vector2, scale_by: float = 1.0, tint: Color = Color.WHITE) -> void:
	var info := Settings.tool_info(id)
	var texture := _texture(id)
	var w := float(info["width"]) * 2.0 * u * scale_by
	var item_size := Vector2(w, w * texture.get_height() / texture.get_width())
	var tip: Vector2 = info["tip"]
	draw_texture_rect(texture, Rect2(at * u - item_size * tip, item_size), false, tint)


# Ağaç ev: gövde ve iki yanda yapraklar (hep); platform, nail sonrası duvar kutusu, merdiven (rayları platformla gelir)
func _draw_tree_house(u: float) -> void:
	var sway := sin(_time * 1.6) * 0.015
	for p in [[Vector2(-1.0, PLATFORM_Y - 0.35), 0.42], [Vector2(1.0, PLATFORM_Y - 0.25), 0.46], [Vector2(-0.75, PLATFORM_Y - 0.95), 0.38], [Vector2(0.85, PLATFORM_Y - 0.95), 0.34]]:
		Cizim.daire(self, (p[0] + Vector2(sway, 0.0)) * u, p[1] * u + 4.0, OUT)
		Cizim.daire(self, (p[0] + Vector2(sway, 0.0)) * u, p[1] * u, LEAF)
		Cizim.daire(self, (p[0] + Vector2(sway - 0.1, -0.1)) * u, p[1] * 0.4 * u, Color(1, 1, 1, 0.25))
	var trunk := PackedVector2Array([Vector2(-0.2, 0.0) * u, Vector2(0.2, 0.0) * u, Vector2(0.14, PLATFORM_Y) * u, Vector2(-0.14, PLATFORM_Y) * u])
	draw_colored_polygon(trunk, TRUNK)
	trunk.append(trunk[0])
	draw_polyline(trunk, OUT, 4.0, true)
	draw_line(Vector2(0.05, -0.15) * u, Vector2(0.02, -0.4) * u, Color(OUT, 0.35), 3.0, true)
	if _slot_id("platform", 0) != "":
		# Merdivenin rayları
		for x in [LADDER_X - 0.14, LADDER_X + 0.14]:
			draw_line(Vector2(x, 0.0) * u, Vector2(x, PLATFORM_Y) * u, OUT, u * 0.07, true)
			draw_line(Vector2(x, 0.0) * u, Vector2(x, PLATFORM_Y) * u, BOARD, u * 0.04, true)
		_draw_item(u, _slot_id("platform", 0), slot_points("platform")[0])
	if slots.has("rungs"):
		for i in slots["rungs"].size():
			if slots["rungs"][i] != "":
				_draw_item(u, slots["rungs"][i], slot_points("rungs")[i])
	if _slot_id("treewall", 0) != "":
		_draw_item(u, _slot_id("treewall", 0), slot_points("treewall")[0])


# Kuş evi: direk (dibinde toprak tümseği), kutu ve çatısı (boya soldan sağa), delik
func _draw_bird_house(u: float) -> void:
	if _slot_id("pole", 0) != "":
		var mound := PackedVector2Array()
		for k in 13:
			var a := PI + PI * k / 12.0
			mound.append(Vector2(cos(a) * 0.3, 0.02 + sin(a) * 0.07) * u)
		draw_colored_polygon(mound, DIRT)
		_draw_item(u, _slot_id("pole", 0), slot_points("pole")[0])
	if _slot_id("box", 0) == "":
		return
	var box := Rect2(Vector2(-BOX_HALF, POLE_TOP - BOX_H) * u, Vector2(BOX_HALF * 2.0, BOX_H) * u)
	_box(box, BOARD, OUT, 4.0, u * 0.04)
	if paint > 0.0:
		var colors: Array = Settings.PAINTS[paint_color]
		_box(Rect2(box.position, Vector2(box.size.x * paint, box.size.y)).grow(-2.0), colors[1], Color(0, 0, 0, 0), 0.0, u * 0.04)
	var roof_pts := PackedVector2Array([Vector2(-BOX_HALF - 0.1, POLE_TOP - BOX_H + 0.02) * u, Vector2(0.0, POLE_TOP - BOX_H - BOX_ROOF) * u,
		Vector2(BOX_HALF + 0.1, POLE_TOP - BOX_H + 0.02) * u])
	draw_colored_polygon(roof_pts, BOX_ROOF_COLOR)
	roof_pts.append(roof_pts[0])
	draw_polyline(roof_pts, OUT, 4.0, true)
	draw_rect(Rect2(Vector2(-0.06, POLE_TOP - 0.12) * u, Vector2(0.12, 0.1) * u), BOARD_DARK)
	if _slot_id("hole", 0) != "":
		_draw_item(u, _slot_id("hole", 0), slot_points("hole")[0])


# Saat kulesinin taş katı (alttan sayılır): gri taşlar
func _draw_tier(u: float, index: int) -> void:
	var y := SLAB_TOP - (index + 1) * TIER_H
	var rect := Rect2(Vector2(-WALL_HALF, y) * u, Vector2(WALL_HALF * 2.0, TIER_H) * u)
	draw_rect(rect, STONE_DARK)
	var rows_n := 2
	var h := rect.size.y / rows_n
	for r in rows_n:
		var w := rect.size.x / (3 if (r + index) % 2 == 0 else 4)
		var x := rect.position.x
		while x < rect.end.x - 1.0:
			var stone := Rect2(Vector2(x, rect.position.y + r * h), Vector2(minf(w, rect.end.x - x), h)).grow(-u * 0.015)
			_box(stone, STONE, OUT, 3.0, u * 0.03)
			x += w
	draw_rect(rect, OUT, false, 3.5, true)


# Kazılan toprak solda yığılır; beton dökülürken kaybolur (ahırda çukur hazır geldiği için yığın yok)
func _draw_pile(u: float) -> void:
	if Settings.BUILDINGS[building].get("dug", false):
		return
	var amount := dig * (1.0 - found)
	if amount <= 0.01:
		return
	var c := Vector2(-1.18, 0.02) * u
	var r := Vector2(0.3 + 0.12 * amount, 0.3 * amount) * u
	var pts := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y * (1.0 + 0.08 * sin(k * 2.3))))
	draw_colored_polygon(pts, DIRT)
	draw_polyline(pts, OUT, 4.0, true)
	for k in 4:
		Cizim.daire(self, c + Vector2((-0.5 + k * 0.33) * r.x, -r.y * 0.35), u * 0.025, DIRT_DARK)


# Çukur: kazıldıkça derinleşen koyu toprak
func _draw_pit(u: float) -> void:
	if dig > 0.01:
		var depth := PIT_DEPTH * dig
		var half_bottom := lerpf(PIT_HALF, PIT_HALF_BOTTOM, dig)
		var pts := PackedVector2Array([Vector2(-PIT_HALF, 0.0) * u, Vector2(PIT_HALF, 0.0) * u,
			Vector2(half_bottom, depth) * u, Vector2(-half_bottom, depth) * u])
		draw_colored_polygon(pts, DIRT_DARK)
		pts.append(pts[0])
		draw_polyline(pts, OUT, 4.0, true)


func _draw_concrete(u: float) -> void:
	if found <= 0.0:
		return
	var level := lerpf(PIT_DEPTH, SLAB_TOP, found)
	# Çukurun içindeki beton
	var top := maxf(level, 0.0)
	if top < PIT_DEPTH and underground:
		var half_top := lerpf(PIT_HALF, PIT_HALF_BOTTOM, top / PIT_DEPTH)
		var pts := PackedVector2Array([Vector2(-half_top, top) * u, Vector2(half_top, top) * u,
			Vector2(PIT_HALF_BOTTOM, PIT_DEPTH) * u, Vector2(-PIT_HALF_BOTTOM, PIT_DEPTH) * u])
		draw_colored_polygon(pts, CONCRETE)
	# Zeminin üstüne çıkan düz taban
	if level < 0.0:
		var rect := Rect2(Vector2(-SLAB_HALF, level) * u, Vector2(SLAB_HALF * 2.0, -level) * u)
		_box(rect, CONCRETE, OUT, 4.0, u * 0.03)
		draw_line(rect.position + Vector2(u * 0.08, u * 0.035), Vector2(rect.end.x - u * 0.5, rect.position.y + u * 0.035), Color(1, 1, 1, 0.7), 4.0, true)


# Mikserden çukura akan koyu gri beton şeridi
func _draw_stream(u: float) -> void:
	if stream_from == Vector2.INF or found >= 1.0:
		return
	var from := to_local(stream_from)
	var level := lerpf(PIT_DEPTH, SLAB_TOP, found) * u
	var wave := sin(_time * 18.0) * u * 0.012
	draw_line(from, Vector2(from.x + wave, level), CONCRETE_DARK, u * 0.09, true)
	draw_line(from, Vector2(from.x + wave, level), CONCRETE, u * 0.05, true)
	Cizim.daire(self, Vector2(from.x, level), u * 0.07, CONCRETE)


func _draw_row(u: float, index: int, color: String) -> void:
	var y := SLAB_TOP - (index + 1) * ROW_H
	var rect := Rect2(Vector2(-WALL_HALF, y) * u, Vector2(WALL_HALF * 2.0, ROW_H) * u)
	draw_rect(rect, MORTAR)
	var colors: Array = Settings.BRICKS[color]
	var w := rect.size.x / 3.0
	for k in 3:
		var brick := Rect2(rect.position + Vector2(k * w, 0.0), Vector2(w, rect.size.y)).grow(-u * 0.018)
		_box(brick, colors[1], OUT, 3.5, u * 0.03)
		draw_line(brick.position + Vector2(u * 0.05, u * 0.04), Vector2(brick.end.x - u * 0.12, brick.position.y + u * 0.04), colors[0], 4.0, true)
	draw_rect(rect, OUT, false, 3.0, true)


# Kütük: yatay yuvarlak uçlu tahta silindir, uçlarında yıllık halkalar (svg_uret.py log_stack ile aynı)
func _draw_log(u: float, index: int) -> void:
	var y := SLAB_TOP - (index + 1) * LOG_H
	var rect := Rect2(Vector2(-LOG_HALF, y) * u, Vector2(LOG_HALF * 2.0, LOG_H) * u).grow(-u * 0.01)
	_box(rect, LOG, OUT, 4.0, rect.size.y / 2.0)
	draw_line(rect.position + Vector2(rect.size.y * 0.8, rect.size.y * 0.3), Vector2(rect.end.x - rect.size.y * 1.2, rect.position.y + rect.size.y * 0.3), LOG_LIGHT, 5.0, true)
	for side in [-1.0, 1.0]:
		var c := Vector2(side * (LOG_HALF - LOG_H * 0.5), y + LOG_H * 0.5) * u
		var r := LOG_H * 0.42 * u
		Cizim.daire(self, c, r + 2.5, OUT)
		Cizim.daire(self, c, r, LOG_RING)
		draw_arc(c, r * 0.6, 0.0, TAU, 16, LOG, 2.5, true)
		Cizim.daire(self, c, r * 0.22, LOG)


# Ahır paneli: dikey tahtalar, üstte ve altta enine kuşak
func _draw_panel(u: float, index: int) -> void:
	var rect := Rect2(Vector2(-WALL_HALF + PANEL_W * index, SLAB_TOP - BARN_H) * u, Vector2(PANEL_W, BARN_H) * u)
	draw_rect(rect, BOARD)
	for k in range(1, 4):
		var x := rect.position.x + rect.size.x * k / 4.0
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), BOARD_DARK, 3.0, true)
	for y in [rect.position.y + u * 0.1, rect.end.y - u * 0.1]:
		draw_rect(Rect2(rect.position.x, y - u * 0.05, rect.size.x, u * 0.1), BOARD_DARK)
	draw_rect(rect, OUT, false, 4.0, true)


# Ahırın duvar boyası: soldan sağa yayılır (tahta çizgileri boyanın altından görünür)
func _draw_wall_paint(u: float) -> void:
	var colors: Array = Settings.PAINTS[paint_color]
	var top := (SLAB_TOP - BARN_H) * u
	var x := (-WALL_HALF + WALL_HALF * 2.0 * wall_paint) * u
	var rect := Rect2(Vector2(-WALL_HALF * u, top), Vector2(x + WALL_HALF * u, BARN_H * u))
	draw_rect(rect, colors[1])
	var k := 0
	var bx := -WALL_HALF * u + PANEL_W * u / 4.0
	while bx < x:
		if k % 4 != 3:
			draw_line(Vector2(bx, top), Vector2(bx, top + BARN_H * u), colors[2], 3.0, true)
		bx += PANEL_W * u / 4.0
		k += 1
	for y in [top + u * 0.1, top + BARN_H * u - u * 0.1]:
		draw_rect(Rect2(-WALL_HALF * u, y - u * 0.05, x + WALL_HALF * u, u * 0.1), colors[2])
	# Yan panellerde kuşakların arasında beyaz çarpı (ahır gibi), boyanan yerde
	for i in [0, Settings.PANELS - 1]:
		var r := Rect2(Vector2(-WALL_HALF + PANEL_W * i + 0.06, SLAB_TOP - BARN_H + 0.17) * u, Vector2(PANEL_W - 0.12, BARN_H - 0.34) * u)
		if x >= r.end.x:
			for line in [[r.position, r.end], [Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]]:
				draw_line(line[0], line[1], OUT, u * 0.07, true)
				draw_line(line[0], line[1], Color.WHITE, u * 0.04, true)
	for i in Settings.PANELS + 1:
		var px := (-WALL_HALF + PANEL_W * i) * u
		if px <= x:
			draw_line(Vector2(px, top), Vector2(px, top + BARN_H * u), OUT, 4.0, true)
	draw_rect(Rect2(Vector2(-WALL_HALF * u, top), Vector2(WALL_HALF * 2.0 * u, BARN_H * u)), OUT, false, 4.0, true)


# Çivi: gri baş ve dışarıda kalan gövde (vuruldukça kısalır); girince yalnızca baş kalır
func _draw_nail(u: float, index: int) -> void:
	var c := nail_points()[index] * u
	var left := 1.0 - float(nail_hits[index]) / Settings.HAMMER_HITS
	if left > 0.0:
		var tip := c + Vector2(0.6, -0.8).normalized() * NAIL_LEN * left * u
		draw_line(c, tip, OUT, u * 0.05, true)
		draw_line(c, tip, NAIL, u * 0.025, true)
		Cizim.daire(self, tip, NAIL_R * u + 2.5, OUT)
		Cizim.daire(self, tip, NAIL_R * u, NAIL)
		Cizim.daire(self, tip + Vector2(-0.015, -0.015) * u, NAIL_R * 0.35 * u, Color(1, 1, 1, 0.8))
	else:
		Cizim.daire(self, c, NAIL_R * u + 2.5, OUT)
		Cizim.daire(self, c, NAIL_R * u, NAIL)


func _draw_window(u: float, slot: int) -> void:
	var c := WINDOW_SLOTS[slot] * u
	var s := WINDOW_SIZE * u
	var rect := Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s))
	if lit > 0.0:
		Cizim.daire(self, c, s * 0.75, Color(GLOW, 0.35 * lit))
	draw_texture_rect(_texture("pencere_" + window_shape), rect, false)
	if lit > 0.0:
		Cizim.daire(self, c, s * 0.28, Color(GLOW, 0.55 * lit))


func _draw_door(u: float) -> void:
	var canvas := Rect2(Vector2(-DOOR_CANVAS.x / 2.0, floor_y() - DOOR_CANVAS.y * DOOR_BOTTOM) * u, DOOR_CANVAS * u)
	var s: Vector2 = DOOR_SIZES[door]
	var left := -s.x / 2.0 * u
	if lit > 0.0 and window_count == 0:
		# Penceresiz yapıda kapının çevresi ışıldar
		Cizim.daire(self, Vector2(0.0, (floor_y() - s.y / 2.0) * u), s.y * 0.7 * u, Color(GLOW, 0.3 * lit))
	if door_open > 0.0:
		# İçerisi: sıcak ışık; kapı sol menteşesinde açılır (daralır)
		var inside := Rect2(Vector2(-s.x / 2.0, floor_y() - s.y) * u, s * u).grow(-u * 0.02)
		draw_rect(inside, Color("ffd98a"))
		var sx := 1.0 - 0.85 * door_open
		canvas = Rect2(Vector2(left + (canvas.position.x - left) * sx, canvas.position.y), Vector2(canvas.size.x * sx, canvas.size.y))
	draw_texture_rect(_texture("kapi_" + door), canvas, false)


func _draw_roof(u: float) -> void:
	var base := Vector2(0.0, wall_top()) * u
	var pts := roof_points(roof)
	var poly := PackedVector2Array()
	for p in pts:
		poly.append(base + p * u)
	draw_colored_polygon(poly, ROOF_BARE)
	_shingles(poly, base, u, ROOF_BARE_DARK)
	if paint > 0.0:
		# Boya soldan sağa yayılır
		var colors: Array = Settings.PAINTS[paint_color]
		var x := (-ROOF_HALF - 0.05 + (ROOF_HALF * 2.0 + 0.1) * paint) * u
		var clip := PackedVector2Array([Vector2(-ROOF_HALF * u - 10.0, base.y - u), Vector2(x, base.y - u), Vector2(x, base.y + 10.0), Vector2(-ROOF_HALF * u - 10.0, base.y + 10.0)])
		for piece in Geometry2D.intersect_polygons(poly, clip):
			draw_colored_polygon(piece, colors[1])
			_shingles(piece, base, u, colors[2])
		if paint < 1.0:
			draw_line(Vector2(x, base.y - 0.75 * u), Vector2(x, base.y), Color(colors[2], 0.6), 3.0, true)
	var outline := poly.duplicate()
	outline.append(poly[0])
	draw_polyline(outline, OUT, 5.0, true)


# Çatı kiremit çizgileri (çokgenin içinde kalan yatay çizgiler)
func _shingles(poly: PackedVector2Array, base: Vector2, u: float, color: Color) -> void:
	for k in range(1, 4):
		var y := base.y - k * 0.17 * u
		var line := PackedVector2Array([Vector2(-ROOF_HALF * u - 5.0, y), Vector2(ROOF_HALF * u + 5.0, y)])
		for piece in Geometry2D.intersect_polyline_with_polygon(line, poly):
			if piece.size() >= 2:
				draw_line(piece[0] + Vector2(6.0, 0.0), piece[piece.size() - 1] - Vector2(6.0, 0.0), color, 4.0, true)


# Sırası gelen parçanın yeri: nabız gibi atan yarı saydam beyaz (seçimi belli etmez: kapı orta boy, çatı ve kütük şerit)
func _draw_ghost(u: float) -> void:
	if ghost == "":
		return
	var a := 0.32 + 0.14 * sin(_time * 4.0)
	var fill := Color(1, 1, 1, a)
	var line := Color(1, 1, 1, a + 0.3)
	match ghost:
		"pit":
			var rect := Rect2(Vector2(-PIT_HALF, -0.04) * u, Vector2(PIT_HALF * 2.0, 0.14) * u)
			draw_rect(rect, fill)
			for x in [-PIT_HALF, PIT_HALF]:
				var foot := Vector2(x * u, 0.0)
				draw_line(foot, foot + Vector2(0.0, -0.32 * u), OUT, 5.0, true)
				var flag := PackedVector2Array([foot + Vector2(0.0, -0.32 * u), foot + Vector2(0.18 * u * signf(-x), -0.26 * u), foot + Vector2(0.0, -0.2 * u)])
				draw_colored_polygon(flag, FLAG)
				flag.append(flag[0])
				draw_polyline(flag, OUT, 3.0, true)
		"wall":
			if rows.size() < Settings.WALL_ROWS:
				var y := SLAB_TOP - (rows.size() + 1) * ROW_H
				_ghost_rect(Rect2(Vector2(-WALL_HALF, y) * u, Vector2(WALL_HALF * 2.0, ROW_H) * u), fill, line)
		"windows":
			for i in window_count:
				if not i in window_slots:
					var c := WINDOW_SLOTS[i] * u
					var s := WINDOW_SIZE * u
					_ghost_rect(Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)).grow(-u * 0.03), fill, line)
		"panels":
			for i in Settings.PANELS:
				if not i in panels:
					_ghost_rect(Rect2(Vector2(-WALL_HALF + PANEL_W * i, SLAB_TOP - BARN_H) * u, Vector2(PANEL_W, BARN_H) * u).grow(-u * 0.03), fill, line)
		"nails":
			for i in nail_hits.size():
				if nail_hits[i] < Settings.HAMMER_HITS:
					draw_arc(nail_points()[i] * u, (0.14 + 0.02 * sin(_time * 5.0)) * u, 0.0, TAU, 24, Color(GLOW, 0.9), 5.0, true)
		"door":
			var s: Vector2 = DOOR_SIZES["orta"]
			_ghost_rect(Rect2(Vector2(-s.x / 2.0, floor_y() - s.y) * u, s * u), fill, line)
		"logs":
			_ghost_rect(Rect2(Vector2(-LOG_HALF, SLAB_TOP - 0.16) * u, Vector2(LOG_HALF * 2.0, 0.16) * u), fill, line)
		"roof":
			# Şekli belli etmeden: çatının oturacağı şerit
			_ghost_rect(Rect2(Vector2(-ROOF_HALF, wall_top() - 0.16) * u, Vector2(ROOF_HALF * 2.0, 0.16) * u), fill, line)
		_:
			_ghost_slots(u, fill, line)


# Genel yuvaların hayaleti: parçanın görselinin kaplayacağı yer (seçimde ilk seçeneğin boyunda; sırası gelenler)
func _ghost_slots(u: float, fill: Color, line: Color) -> void:
	if not slots.has(ghost):
		return
	var st := {}
	for step_def: Dictionary in Settings.steps_of({"building": building}) if building != "is" else []:
		if step_def.get("part", "") == ghost:
			st = step_def
	if st.is_empty():
		return
	var id: String = st["tool"] if st.has("tool") else st["prefix"] + str(Settings.CHOICES[st["choice"]][0])
	var info := Settings.tool_info(id)
	var texture := _texture(id)
	var w := float(info["width"]) * 2.0 * u
	var item_size := Vector2(w, w * texture.get_height() / texture.get_width())
	var points := slot_points(ghost)
	for i in slots[ghost].size():
		if slots[ghost][i] == "" and _slot_open(ghost, i):
			_ghost_rect(Rect2(points[i] * u - item_size * Vector2(info["tip"]), item_size).grow(-u * 0.02), fill, line)


func _ghost_rect(rect: Rect2, fill: Color, line: Color) -> void:
	draw_rect(rect, fill)
	draw_rect(rect, line, false, 3.0, true)


func _texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = Settings.texture(id)
	return _textures[id]


func _box(rect: Rect2, color: Color, border: Color, width: float, radius: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(int(width))
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	draw_style_box(box, rect)
