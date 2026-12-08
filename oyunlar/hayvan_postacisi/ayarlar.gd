extends RefCounted
# Hayvan Postacısı ayarları (tek yer). Oyun, testler ve çizim script'leri buradan okur.
# Konumlar tasarım biriminde: harita ve postane ekranın ortasındaki 1280x720'lik tasarım alanına göre (sol üst 0, 0);
# düğümler tasarım alanının sol üstüne konur, arka planlar ekranın tamamını kaplar.

enum Kind { SORT, DRIVE, DELIVER, BOX, PACK, FOLD, TAPE, WEIGH, STICK, STAMP }

const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]

## Evlerin renkleri (duvar; zarf da aynı renkte): açık, ana, koyu
const COLORS := {
	"kirmizi": [Color("ffb0b0"), Color("f05a5a"), Color("c23a3a")],
	"turuncu": [Color("ffdcb4"), Color("ff9a3d"), Color("d9741e")],
	"sari": [Color("fff1b0"), Color("ffcc4d"), Color("d9a21e")],
	"yesil": [Color("d2f4c2"), Color("5cc24a"), Color("3a9030")],
	"mavi": [Color("c8e4ff"), Color("4f9df0"), Color("2f6fc0")],
	"mor": [Color("e6d8ff"), Color("a274f0"), Color("7650c4")],
	"pembe": [Color("ffd6e8"), Color("ff8fc0"), Color("d9609a")],
	"kahve": [Color("ecd2b4"), Color("b07a4a"), Color("85552c")],
	"turkuaz": [Color("c8f4f0"), Color("3cc8c0"), Color("229a92")],
	"beyaz": [Color("ffffff"), Color("f4f0e8"), Color("c9c0b0")],
}
## Kapıdaki şekiller (ev.gd, zarf.gd çizer)
const SHAPES: Array[String] = ["daire", "kare", "ucgen", "yildiz", "kalp"]

## Hayvanların evleri: duvar rengi, kapıdaki şekil, numara (1-5 nokta), haritadaki yeri (HOUSE_SPOTS'ta bir sıra)
const HOUSES := {
	"kedi": {"color": "kirmizi", "shape": "kalp", "number": 1, "spot": 0},
	"kopek": {"color": "mavi", "shape": "kare", "number": 2, "spot": 1},
	"tavsan": {"color": "sari", "shape": "yildiz", "number": 3, "spot": 4},
	"inek": {"color": "beyaz", "shape": "daire", "number": 4, "spot": 5},
	"maymun": {"color": "turuncu", "shape": "ucgen", "number": 5, "spot": 2},
	"fare": {"color": "pembe", "shape": "daire", "number": 1, "spot": 7},
	"ayi": {"color": "kahve", "shape": "kare", "number": 2, "spot": 3},
	"sincap": {"color": "yesil", "shape": "kalp", "number": 3, "spot": 6},
	"panda": {"color": "mor", "shape": "yildiz", "number": 4, "spot": 8},
	"kus": {"color": "turkuaz", "shape": "ucgen", "number": 5, "spot": 9},
}

# --- Harita (tasarım alanında) ---

## Yol ağı: düğümler ve aralarındaki yollar (yatay ve dikey; köşeler yuvarlak çizilir)
const ROAD_NODES: Array[Vector2] = [
	Vector2(200, 480),    # 0 postanenin önü
	Vector2(400, 480),    # 1
	Vector2(400, 280),    # 2
	Vector2(790, 280),    # 3
	Vector2(790, 480),    # 4
	Vector2(1170, 480),   # 5
	Vector2(1170, 280),   # 6
	Vector2(400, 680),    # 7
	Vector2(790, 680),    # 8
	Vector2(1170, 680),   # 9
]
const ROAD_EDGES: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(1, 4), Vector2i(4, 5), Vector2i(5, 6),
	Vector2i(3, 6), Vector2i(1, 7), Vector2i(7, 8), Vector2i(8, 4), Vector2i(8, 9), Vector2i(9, 5),
]
const OFFICE_NODE := 0
## Postane binasının ortası (zemin çizgisi) ve evlerin yerleri (x, önündeki yolun y'si): evin zemini yolun üst kenarının
## biraz üstünde
const OFFICE_AT := Vector2(150, 448)
const HOUSE_SPOTS: Array[Vector2] = [
	Vector2(490, 280), Vector2(660, 280), Vector2(880, 280), Vector2(1050, 280),
	Vector2(490, 480), Vector2(880, 480), Vector2(1050, 480),
	Vector2(490, 680), Vector2(660, 680), Vector2(960, 680),
]
const ROAD_WIDTH := 56.0
const HOUSE_WIDTH := 96.0
## Ev, yolun üst kenarından bu kadar yukarıda durur (aradaki çimende kapının önü ve posta kutusu)
const HOUSE_GAP := 8.0
## Posta kutusu evin sağında (evin ortasından uzaklığı)
const MAILBOX_DX := 62.0
## Arabanın durduğu nokta evin ortasından bu kadar sağda
const STOP_DX := 75.0
## Haritadaki ağaçlar (süs; boş yerlerde)
const TREES: Array[Vector2] = [Vector2(650, 444), Vector2(1235, 370), Vector2(300, 646), Vector2(1235, 600),
	Vector2(250, 260), Vector2(1100, 640)]

## Kapalı yollar: yol → açıldığı gün (0'dan); listede olmayan yollar baştan açık. Kapalı yol toprak çizilir, iki ucunda
## bariyer durur; açıldığı gün haritaya ilk girişte bariyerler kalkar (köprü yolunda köprü kurulur).
## 2. gün alt yol, 4. gün köprü, 7. gün tepe yolu, 9. gün sahil yolu.
const GATES := {
	Vector2i(1, 7): 1, Vector2i(7, 8): 1, Vector2i(8, 4): 1,
	Vector2i(4, 5): 3,
	Vector2i(3, 6): 6, Vector2i(5, 6): 6,
	Vector2i(8, 9): 8, Vector2i(9, 5): 8,
}
## Köprü: hangi yolda, derenin geçtiği x; derenin aktığı gölet (orta, yarıçap)
const BRIDGE_EDGE := Vector2i(4, 5)
const BRIDGE_X := 835.0
const POND := Vector2(855, 590)
const POND_RADIUS := 46.0

# --- Trafik ---

## Trafik ışığı (LIGHT_DAY. günden sonra, 0'dan): kavşak düğümü ve direğin yeri. Normalde yeşil; araba yaklaşınca
## (LIGHT_APPROACH) sarı, sonra kırmızı yanar; sarı ve kırmızıda arabanın burnu kavşağın LIGHT_ZONE kadar önünde durur
## (bölgeler arabanın burnuyla ölçülür: VAN_NOSE).
const LIGHT_DAY := 4
const LIGHT_NODE := 4
const LIGHT_POLE := Vector2(745, 442)
const LIGHT_APPROACH := 180.0
const LIGHT_ZONE := 46.0
const LIGHT_YELLOW := 0.6
const LIGHT_RED := 1.6
const LIGHT_COOLDOWN := 7.0
## Yaya geçidi (CROSSING_DAY. günden sonra): ördek ailesi araba yaklaşınca karşıya geçer, araba bekler
const CROSSING_DAY := 7
const CROSSING := Vector2(332, 480)
const DUCK_FROM := Vector2(332, 416)
const DUCK_TO := Vector2(332, 550)
const DUCK_TIME := 2.6
const CROSSING_APPROACH := 170.0
const CROSSING_ZONE := 40.0
const CROSSING_COOLDOWN := 8.0

# --- Araba ---

const VAN_SPEED := 430.0              # px / sn
const VAN_WIDTH := 124.0
## Arabanın burnu ortasından bu kadar önde (trafikte bekleme bölgeleri buna göre)
const VAN_NOSE := 56.0
## Araba bir evin durma noktasına bu kadar yaklaşınca durur; ayrıldıktan sonra bu evde yeniden durması için bu kadar
## uzaklaşmalı
const STOP_RADIUS := 26.0
const LEAVE_RADIUS := 80.0

# --- Postane ---

const LETTER_WIDTH := 150.0
## Bırakılan mektup gözün bu kadar büyütülmüş alanına düşerse sayılır
const SLOT_TOLERANCE := 0.3
## Mektup posta kutusunun / evin bu kadar yakınına bırakılırsa teslim edilir
const DELIVER_REACH := 120.0
const LETTER_LIFT := 40.0

# --- Gişe (paketleme) ---

## Eşyalar (gorseller/esya_<ad>.svg): sığdığı kutu ve ağırlığı (terazide 1-3 nokta = yapıştırılacak pul)
const ITEMS := {
	"top": {"size": "kucuk", "weight": 1},
	"bal": {"size": "kucuk", "weight": 2},
	"resim": {"size": "orta", "weight": 1},
	"saat": {"size": "orta", "weight": 2},
	"bitki": {"size": "orta", "weight": 3},
	"abajur": {"size": "buyuk", "weight": 1},
	"sandalye": {"size": "buyuk", "weight": 2},
	"akvaryum": {"size": "buyuk", "weight": 3},
}
const BOX_ORDER: Array[String] = ["kucuk", "orta", "buyuk"]
## Kutunun genişliği (tezgahta, tasarım pikseli); yüksekliği genişliğin BOX_RATIO'su
const BOX_WIDTH := {"kucuk": 112.0, "orta": 152.0, "buyuk": 196.0}
const BOX_RATIO := 0.72
## Gişenin adımları (sırayla)
const COUNTER_STEPS: Array[Kind] = [Kind.BOX, Kind.PACK, Kind.FOLD, Kind.TAPE, Kind.WEIGH, Kind.STICK, Kind.STAMP]
## Bant adımı: bandın kutunun üstünde aldığı yol (kutu genişliğine oran)
const TAPE_PATH := 1.6
## Raftan alınan şey parmağın bu kadar üstünde durur
const HOLD_LIFT := 30.0

# --- Pul albümü ---

## Pul türleri (albümün sayfaları): mektubun anahtarı ya da paket; her hayvan × tür bir pul (10 x 5 = 50)
const STAMP_KINDS: Array[String] = ["color", "shape", "animal", "number", "parcel"]

# --- Günler ---

## Mektuptaki anahtarlar: renk (zarf evin renginde), şekil (pulda kapıdaki şekil), hayvan (alıcının yüzü; gözde siluet),
## numara (yan yana noktalar; gözde zar düzeninde)
const KEYS: Array[String] = ["color", "shape", "animal", "number"]
## Aynı gün renk anahtarında birlikte gelmeyen, birbirine benzeyen renkler
const CLASHES: Array = [["kirmizi", "pembe"], ["mavi", "turkuaz"], ["sari", "turuncu"]]
## Aynı gün hayvan anahtarında birlikte gelmeyen, siluetleri birbirine benzeyen hayvanlar
const SILHOUETTE_CLASHES: Array = [["ayi", "panda"], ["ayi", "fare"], ["panda", "fare"]]
## Her gün (posta.gd make_day): "keys" günün anahtarları (birden çoksa her mektup birini taşır), "houses" göz / ev sayısı
## (en çok 5: şekil ve numara anahtarında ayırt edilebilen en çok ev), "letters" mektup sayısı (her eve en az bir),
## "numbers" numara anahtarında evlerin numarası en çok bu kadar, "parcel" (varsa) gişede bir paket: "boxes" raftaki kutu
## seçeneği (2-3), "stamps" eşyanın en çok ağırlığı (pul sayısı). Yeni bir anahtar ilk geldiği gün tek başına gelir.
const DAYS: Array[Dictionary] = [
	{"keys": ["color"], "houses": 3, "letters": 4},
	{"keys": ["color"], "houses": 3, "letters": 5},
	{"keys": ["shape"], "houses": 3, "letters": 4, "parcel": {"boxes": 2, "stamps": 1}},
	{"keys": ["color", "shape"], "houses": 4, "letters": 5, "parcel": {"boxes": 2, "stamps": 1}},
	{"keys": ["animal"], "houses": 4, "letters": 5, "parcel": {"boxes": 2, "stamps": 2}},
	{"keys": ["number"], "houses": 3, "letters": 5, "numbers": 3, "parcel": {"boxes": 2, "stamps": 2}},
	{"keys": ["shape", "animal"], "houses": 4, "letters": 6, "parcel": {"boxes": 3, "stamps": 2}},
	{"keys": ["number"], "houses": 4, "letters": 6, "numbers": 5, "parcel": {"boxes": 3, "stamps": 3}},
	{"keys": ["color", "number"], "houses": 5, "letters": 7, "parcel": {"boxes": 3, "stamps": 3}},
	{"keys": ["shape", "animal", "number"], "houses": 5, "letters": 7, "parcel": {"boxes": 3, "stamps": 3}},
	{"keys": ["color", "shape", "animal", "number"], "houses": 5, "letters": 7, "parcel": {"boxes": 3, "stamps": 3}},
	{"keys": ["color", "shape", "animal", "number"], "houses": 5, "letters": 7, "parcel": {"boxes": 3, "stamps": 3}},
]
const MAX_HOUSES := 5
## Sonsuz posta (oyun bittikten sonra): bütün yollar ve trafik açık, her gün 2-4 rastgele anahtar, 5 ev, 6-8 mektup,
## paket (3 kutu, en çok 3 pul)
const ENDLESS_KEYS := Vector2i(2, 4)
const ENDLESS_LETTERS := Vector2i(6, 8)
const ENDLESS_PARCEL := {"boxes": 3, "stamps": 3}

# --- Süreler ---

const FADE_TIME := 0.5
const HINT_DELAY := 6.0
const DAY_END_TIME := 2.6
const FINALE_TIME := 3.2
const DELIVER_TIME := 1.6             # hayvanın kapının önünde sevinmesi


## Günün tanımı: tabloda (DAYS) ya da sonsuz modda rastgele
static func day_info(day_index: int, endless: bool) -> Dictionary:
	if not endless:
		return DAYS[day_index]
	var keys := KEYS.duplicate()
	keys.shuffle()
	return {"keys": keys.slice(0, randi_range(ENDLESS_KEYS.x, ENDLESS_KEYS.y)), "houses": MAX_HOUSES,
		"letters": randi_range(ENDLESS_LETTERS.x, ENDLESS_LETTERS.y), "parcel": ENDLESS_PARCEL}


## Gündeki açık yollar (yol_agi.gd open); sonsuz modda hepsi
static func open_edges(day_index: int, endless: bool = false) -> Array[bool]:
	var out: Array[bool] = []
	for e in ROAD_EDGES:
		out.append(endless or day_index >= int(GATES.get(e, 0)))
	return out


## Bugün açılan yollar (haritaya ilk girişte kutlanır)
static func opened_today(day_index: int) -> Array[int]:
	var out: Array[int] = []
	for i in ROAD_EDGES.size():
		if day_index > 0 and int(GATES.get(ROAD_EDGES[i], 0)) == day_index:
			out.append(i)
	return out


## Durma noktası açık bir yolda olan evler
static func open_houses(day_index: int, endless: bool = false) -> Array[String]:
	var open := open_edges(day_index, endless)
	var out: Array[String] = []
	for id in ANIMALS:
		var stop := house_stop(id)
		for i in ROAD_EDGES.size():
			var a := ROAD_NODES[ROAD_EDGES[i].x]
			var b := ROAD_NODES[ROAD_EDGES[i].y]
			if open[i] and Geometry2D.get_closest_point_to_segment(stop, a, b).distance_to(stop) < 0.5:
				out.append(id)
				break
	return out


static func animal(id: String) -> MailAnimalData:
	return load("res://oyunlar/hayvan_postacisi/hayvanlar/%s.tres" % id) as MailAnimalData


static func house_color(id: String) -> Array:
	return COLORS[HOUSES[id]["color"]]


## Evin zemin ortası (tasarım alanında): yolun üst kenarının biraz üstü
static func house_base(id: String) -> Vector2:
	var spot: Vector2 = HOUSE_SPOTS[HOUSES[id]["spot"]]
	return spot - Vector2(0.0, ROAD_WIDTH / 2.0 + HOUSE_GAP)


## Arabanın durduğu nokta: yolun ortasında posta kutusunun önü (kapıdan çıkan hayvan arabanın arkasında kalmasın)
static func house_stop(id: String) -> Vector2:
	return HOUSE_SPOTS[HOUSES[id]["spot"]] + Vector2(STOP_DX, 0.0)


static func mailbox_at(id: String) -> Vector2:
	return house_base(id) + Vector2(MAILBOX_DX, 0.0)


# --- Yerleşim ---

## Postane: solda bant ve üstünde sıradaki mektup, sağda dolap (günün gözleri), altta yola çıkma düğmesi
## Albüm düğmesi: sağ üst köşede, geri düğmesiyle aynı yükseklikte
static func album_button(screen: Vector2, right_pad: float, back: Rect2) -> Dictionary:
	var r := 50.0
	return {"center": Vector2(screen.x - right_pad - r, back.get_center().y), "radius": r}


static func office_layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2, slots: int) -> Dictionary:
	var floor_y := area.position.y + area.size.y * 0.78
	var belt_y := area.position.y + area.size.y * 0.7
	var letter := Vector2(area.position.x + 290.0, belt_y - LETTER_WIDTH * 0.36)
	var right := minf(area.end.x, screen.x - right_pad) - 30.0
	var left := area.position.x + 500.0
	var gap := 18.0
	var cell_w := minf(170.0, (right - left - gap * (slots - 1)) / maxf(slots, 1))
	var cell_h := cell_w * 1.3
	var total := cell_w * slots + gap * (slots - 1)
	var cx := (left + right) / 2.0
	var top := area.position.y + area.size.y * 0.27
	var cells: Array[Rect2] = []
	for i in slots:
		cells.append(Rect2(cx - total / 2.0 + i * (cell_w + gap), top, cell_w, cell_h))
	var go_r := 70.0
	var go := Vector2(cx, minf(top + cell_h + 40.0 + go_r, screen.y - EkranYardimcisi.kenar_payi(SIDE_BOTTOM, 30.0) - go_r))
	var pelican_size := 190.0
	var pelican := Vector2(minf(area.end.x, screen.x - right_pad) - 110.0, minf(area.end.y - 20.0, screen.y - EkranYardimcisi.kenar_payi(SIDE_BOTTOM, 20.0)))
	return {
		"pelican": pelican, "pelican_size": pelican_size,
		"floor_y": floor_y, "belt_y": belt_y, "belt_end": area.position.x + 400.0, "letter": letter,
		"letter_width": LETTER_WIDTH, "cells": cells, "cabinet": Rect2(cx - total / 2.0 - 24.0, top - 60.0, total + 48.0, cell_h + 84.0),
		"go": go, "go_radius": go_r, "stars_center": _stars_center(screen, right_pad, back), "stars_width": _stars_width(screen, right_pad, back),
	}


## Gişe: solda tezgahın arkasında müşteri ve balonu, tezgahın üstünde eşya, kutunun yeri ve terazi, sağda raf
static func counter_layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	var top := area.position.y + area.size.y * 0.6
	var shelf_x := minf(area.end.x, screen.x - right_pad) - 100.0
	var slots: Array[Vector2] = []
	for i in 3:
		slots.append(Vector2(shelf_x, area.position.y + 210.0 + i * 160.0))
	return {
		"top": top, "customer": Vector2(area.position.x + 200.0, top + 50.0), "customer_size": 300.0,
		"bubble": Vector2(area.position.x + 450.0, area.position.y + 168.0),
		"item": Vector2(area.position.x + 400.0, top + 8.0), "item_height": 96.0,
		"box": Vector2(area.position.x + 650.0, top + 10.0),
		"scale": Vector2(area.position.x + 885.0, top + 8.0),
		"shelf": Rect2(shelf_x - 90.0, area.position.y + 120.0, 180.0, 500.0), "slots": slots, "slot_size": 140.0,
		"stars_center": _stars_center(screen, right_pad, back), "stars_width": _stars_width(screen, right_pad, back),
	}


## Harita: tasarım alanının sol üstü (harita düğümü oraya konur); gün yıldızları üstte
static func map_layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	return {
		"origin": area.position, "animal": 96.0,
		"stars_center": _stars_center(screen, right_pad, back), "stars_width": _stars_width(screen, right_pad, back),
	}


static func _stars_width(screen: Vector2, right_pad: float, back: Rect2) -> float:
	return minf(screen.x - right_pad - 140.0 - (back.end.x + 40.0), 620.0)


static func _stars_center(screen: Vector2, right_pad: float, back: Rect2) -> Vector2:
	var left := back.end.x + 40.0
	var right := screen.x - right_pad - 140.0
	var width := _stars_width(screen, right_pad, back)
	return Vector2(clampf(screen.x / 2.0, left + width / 2.0, right - width / 2.0), back.get_center().y)


# --- Denetim (açılışta ve tablo testinde) ---

static func problems() -> Array[String]:
	var out: Array[String] = []
	var colors := {}
	var spots := {}
	for id in ANIMALS:
		if not ResourceLoader.exists("res://oyunlar/hayvan_postacisi/hayvanlar/%s.tres" % id):
			out.append("hayvan verisi yok: %s" % id)
		if not HOUSES.has(id):
			out.append("hayvanın evi yok: %s" % id)
			continue
		var house: Dictionary = HOUSES[id]
		if not COLORS.has(house["color"]):
			out.append("%s: renk yok (%s)" % [id, house["color"]])
		if colors.has(house["color"]):
			out.append("%s: renk iki evde (%s)" % [id, house["color"]])
		colors[house["color"]] = true
		if not house["shape"] in SHAPES:
			out.append("%s: şekil yok (%s)" % [id, house["shape"]])
		if int(house["number"]) < 1 or int(house["number"]) > 5:
			out.append("%s: numara 1-5 değil" % id)
		var spot: int = house["spot"]
		if spot < 0 or spot >= HOUSE_SPOTS.size() or spots.has(spot):
			out.append("%s: harita yeri geçersiz ya da iki evde (%d)" % [id, spot])
		spots[spot] = true
	for e in ROAD_EDGES:
		if e.x < 0 or e.y < 0 or e.x >= ROAD_NODES.size() or e.y >= ROAD_NODES.size():
			out.append("yol düğümü yok: %s" % e)
		elif ROAD_NODES[e.x].x != ROAD_NODES[e.y].x and ROAD_NODES[e.x].y != ROAD_NODES[e.y].y:
			out.append("yol yatay ya da dikey değil: %s" % e)
	for i in DAYS.size():
		var info: Dictionary = DAYS[i]
		for k: String in info["keys"]:
			if not k in KEYS:
				out.append("%d. gün: anahtar yok (%s)" % [i + 1, k])
		if int(info["houses"]) < 2 or int(info["houses"]) > MAX_HOUSES:
			out.append("%d. gün: ev sayısı 2-%d olmalı" % [i + 1, MAX_HOUSES])
		if int(info["letters"]) < int(info["houses"]):
			out.append("%d. gün: her eve en az bir mektup gitmeli" % [i + 1])
		if "number" in info["keys"] and int(info.get("numbers", 5)) < int(info["houses"]):
			out.append("%d. gün: numaralar ev sayısından az" % [i + 1])
	for e: Vector2i in GATES:
		if not e in ROAD_EDGES:
			out.append("kapalı yol listede yok: %s" % e)
	if not BRIDGE_EDGE in GATES:
		out.append("köprü yolu kapalı yollarda değil")
	for i in DAYS.size():
		if open_houses(i).size() < int(DAYS[i]["houses"]):
			out.append("%d. gün: açık yollarda yeterli ev yok" % [i + 1])
	for i in DAYS.size():
		var parcel: Dictionary = DAYS[i].get("parcel", {})
		if parcel.is_empty():
			continue
		if int(parcel["boxes"]) < 2 or int(parcel["boxes"]) > BOX_ORDER.size():
			out.append("%d. gün: kutu seçeneği 2-3 olmalı" % [i + 1])
		if int(parcel["stamps"]) < 1 or int(parcel["stamps"]) > 3:
			out.append("%d. gün: pul 1-3 olmalı" % [i + 1])
	for id: String in ITEMS:
		if not ITEMS[id]["size"] in BOX_ORDER:
			out.append("eşyanın kutusu yok: %s" % id)
		if not ResourceLoader.exists("res://oyunlar/hayvan_postacisi/gorseller/esya_%s.svg" % id):
			out.append("eşyanın görseli yok: %s" % id)
	for pair: Array in CLASHES:
		for c: String in pair:
			if not COLORS.has(c):
				out.append("benzer renk yok: %s" % c)
	for pair: Array in SILHOUETTE_CLASHES:
		for a: String in pair:
			if not a in ANIMALS:
				out.append("benzer siluet: hayvan yok (%s)" % a)
	return out
