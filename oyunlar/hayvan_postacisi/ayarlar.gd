extends RefCounted
# Hayvan Postacısı ayarları (tek yer). Oyun, testler ve çizim script'leri buradan okur.
# Konumlar tasarım biriminde: harita ve postane ekranın ortasındaki 1280x720'lik tasarım alanına göre (sol üst 0, 0);
# düğümler tasarım alanının sol üstüne konur, arka planlar ekranın tamamını kaplar.

enum Kind { SORT, DRIVE, DELIVER }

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
	Vector2(250, 480),    # 0 postanenin önü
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
	Vector2(850, 590), Vector2(250, 260), Vector2(1100, 640)]

# --- Araba ---

const VAN_SPEED := 430.0              # px / sn
const VAN_WIDTH := 124.0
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

# --- Günler (1. adım: geçici tablo; 5. adımda 12 gün) ---

## Her gün: evler (o günün gözleri; harita yerleri), mektup sayısı, anahtar ("color")
const DAYS: Array[Dictionary] = [
	{"houses": ["kedi", "kopek", "tavsan"], "letters": 4, "key": "color"},
	{"houses": ["maymun", "inek", "ayi"], "letters": 4, "key": "color"},
	{"houses": ["fare", "sincap", "panda", "kus"], "letters": 5, "key": "color"},
]

# --- Süreler ---

const FADE_TIME := 0.5
const HINT_DELAY := 6.0
const DAY_END_TIME := 2.6
const DELIVER_TIME := 1.6             # hayvanın kapının önünde sevinmesi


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
	return {
		"floor_y": floor_y, "belt_y": belt_y, "belt_end": area.position.x + 400.0, "letter": letter,
		"letter_width": LETTER_WIDTH, "cells": cells, "cabinet": Rect2(cx - total / 2.0 - 24.0, top - 60.0, total + 48.0, cell_h + 84.0),
		"go": go, "go_radius": go_r, "stars_center": _stars_center(screen, right_pad, back), "stars_width": _stars_width(screen, right_pad, back),
	}


## Harita: tasarım alanının sol üstü (harita düğümü oraya konur); gün yıldızları üstte
static func map_layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	return {
		"origin": area.position, "animal": 96.0,
		"stars_center": _stars_center(screen, right_pad, back), "stars_width": _stars_width(screen, right_pad, back),
	}


static func _stars_width(screen: Vector2, right_pad: float, back: Rect2) -> float:
	return minf(screen.x - right_pad - 40.0 - (back.end.x + 40.0), 620.0)


static func _stars_center(screen: Vector2, right_pad: float, back: Rect2) -> Vector2:
	var left := back.end.x + 40.0
	var right := screen.x - right_pad - 40.0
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
		for id: String in info["houses"]:
			if not HOUSES.has(id):
				out.append("%d. gün: ev yok (%s)" % [i + 1, id])
		if int(info["letters"]) < info["houses"].size():
			out.append("%d. gün: her eve en az bir mektup gitmeli" % [i + 1])
	return out
