extends RefCounted
# Hayvan Spor Şenliği ayarları (tek yer). Oyun, testler ve çizim script'leri buradan okur.
# Konumlar tasarım biriminde: dallar ve kürsü ekranın ortasındaki 1280x720'lik tasarım alanına göre (sol üst 0, 0);
# düğümler tasarım alanının sol üstüne konur, arka planlar ekranın tamamını kaplar.

## Dalların hareketleri (plan: ROADMAP.md 14. bölüm). Şimdilik yalnızca uzun atlama (HOLD_RELEASE) var.
enum Kind { TAP, HOLD_RELEASE, ALTERNATE, FLING, CIRCLE, STEER, HANDOFF }

const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]

## Dallar: hareketi, kaç deneme, rekoru var mı
const EVENTS := {
	"uzun_atlama": {"kind": Kind.HOLD_RELEASE, "attempts": 3, "record": true},
}

# --- Forma (forma.gd çizer; soyunma odasında seçilir) ---
## Forma renkleri: açık, ana, koyu
const KIT_COLORS := {
	"kirmizi": [Color("ffb0b0"), Color("f05a5a"), Color("c23a3a")],
	"turuncu": [Color("ffdcb4"), Color("ff9a3d"), Color("d9741e")],
	"sari": [Color("fff1b0"), Color("ffcc4d"), Color("d9a21e")],
	"yesil": [Color("d2f4c2"), Color("5cc24a"), Color("3a9030")],
	"turkuaz": [Color("c8f4f0"), Color("3cc8c0"), Color("229a92")],
	"mavi": [Color("c8e4ff"), Color("4f9df0"), Color("2f6fc0")],
	"mor": [Color("e6d8ff"), Color("a274f0"), Color("7650c4")],
	"pembe": [Color("ffd6e8"), Color("ff8fc0"), Color("d9609a")],
}
## Desenler (gerçek spor markası çağrışımı yok: üç paralel şerit, kıvrık tik kullanılmaz)
const KIT_PATTERNS: Array[String] = ["duz", "cizgili", "puantiye", "yildizli", "yarim"]
## Göğüsteki amblem (rakam yok)
const EMBLEMS: Array[String] = ["yok", "yildiz", "kalp", "simsek", "cicek", "nota"]
## Kafa aksesuarı
const ACCESSORIES: Array[String] = ["yok", "ter_bandi", "sapka", "gozluk", "fiyonk"]
const DEFAULT_KIT := {"color": "kirmizi", "pattern": "duz", "emblem": "yildiz", "accessory": "ter_bandi"}
const DEFAULT_ATHLETE := "kedi"

# --- Soyunma odası (tasarım alanında) ---
## Sekmeler (sağda alt alta) ve sırası
const LOCKER_TABS: Array[String] = ["animal", "color", "pattern", "emblem", "accessory"]
const LOCKER_PREVIEW := Vector2(270, 620)     # büyük sporcunun ayakları
const LOCKER_PREVIEW_SIZE := 380.0
const LOCKER_TAB_X := 1175.0                   # sekmelerin ortası (sağ kenar payı daha büyükse sola kayar)
const LOCKER_TAB_TOP := 150.0
const LOCKER_TAB_GAP := 112.0
const LOCKER_TAB_SIZE := 100.0
const LOCKER_GRID_CENTER := Vector2(780, 265)  # seçenek ızgarasının ortası (5 sütun x 2 satır)
const LOCKER_CELL := 118.0
const LOCKER_CELL_GAP := 10.0
const LOCKER_READY := Vector2(780, 560)        # hazır düğmesi (düdük)
const LOCKER_READY_RADIUS := 74.0

# --- Ortak sahne (tasarım alanında) ---
const GROUND_Y := 560.0               # pistin üstü: sporcunun ayakları
const ATHLETE_SIZE := 190.0           # sporcunun boyu (256'lık tuvalin ekrandaki boyu)
const SPECTATOR_SIZE := 92.0          # tribündeki arkadaşların boyu
const STAND_TOP := 300.0              # tribünün üst basamağı
const STAND_ROWS := 3
const STAND_ROW_HEIGHT := 46.0
## Tribündeki arkadaşların yerleri (x, sıra) ve kaç arkadaş
const SPECTATOR_SPOTS: Array[Vector2] = [Vector2(250, 1), Vector2(420, 0), Vector2(600, 2), Vector2(790, 1), Vector2(980, 0), Vector2(1120, 2)]
## Törende kürsüdeki sporcunun ve madalya askısının arkasında bu kadar yakın yerler boş kalır
const STAND_GAP := 110.0

# --- Uzun atlama ---
const RUN_START_X := 150.0            # sporcunun bekleme yeri
const BOARD_X := 560.0                # atlama tahtası: sporcu hep burada sıçrar (faul yok)
const BOARD_WIDTH := 34.0
const ZONE_LENGTH := 210.0            # tahtadan önceki parlak şerit: burada bırakmak "tam zamanında" sayılır
const SAND_START := 610.0
const SAND_END := 1230.0
const SAND_DEPTH := 46.0
const JOG_SPEED := 150.0              # parmak kalkınca sporcu bu hıza yavaşlar ama tahtaya koşmaya devam eder
const MAX_SPEED := 540.0
const RUN_ACCEL := 440.0              # basılı tutarken hızlanma (px/sn²)
const RUN_DECEL := 320.0              # bırakınca yavaşlama
const JUMP_MIN := 150.0               # en kısa atlayış (tahtadan iniş yerine)
const JUMP_MAX := 600.0               # en uzun atlayış
const JUMP_BASE := 0.22               # hiç hızlanmadan atlayışın oranı
const JUMP_SPEED_SHARE := 0.58        # hızın katkısı (0..1 hız → bu kadar)
const JUMP_PERFECT_BONUS := 0.2       # şeritte bırakınca eklenen
const FLIGHT_TIME := Vector2(0.6, 1.0)     # atlayışın süresi (en kısa, en uzun)
const FLIGHT_HEIGHT := Vector2(90.0, 220.0)  # atlayışın tepe yüksekliği
const SPEED_BAR := Vector2(150.0, 22.0)    # sporcunun üstündeki hız şeridi (genişlik, yükseklik)

# --- Kürsü ve madalya ---
const PODIUM_X := 560.0               # kürsünün ortası
const PODIUM_TOP := 470.0             # kürsünün üstü (sporcunun ayakları)
const PODIUM_SIZE := Vector2(300.0, 120.0)
const MEDAL_STAND := Vector2(1000.0, 330.0)   # madalyanın asılı durduğu askının kancası
const MEDAL_RADIUS := 50.0
const MEDAL_REACH := 120.0            # madalya göğse bu kadar yakın bırakılınca takılır
const MEDAL_LIFT := 40.0              # tutulan madalya parmağın bu kadar üstünde

# --- Süreler ---
const FADE_TIME := 0.5
const START_DELAY := 0.5              # düdükten sonra sporcunun hazırlanması
const LANDED_TIME := 1.4              # iniş sonrası sevinç, sonra sıradaki deneme
const PODIUM_TIME := 3.2              # madalya takıldıktan sonra kutlama


## Soyunma odasında bir sekmenin seçenekleri
static func tab_options(tab: String) -> Array[String]:
	var out: Array[String] = []
	match tab:
		"animal":
			out.assign(ANIMALS)
		"color":
			out.assign(KIT_COLORS.keys())
		"pattern":
			out.assign(KIT_PATTERNS)
		"emblem":
			out.assign(EMBLEMS)
		"accessory":
			out.assign(ACCESSORIES)
	return out


## Soyunma odası yerleşimi (tasarım alanında): sekmeler, ızgaranın 10 hücresi, hazır düğmesi, büyük sporcu.
## screen_right: ekranın sağ kenarı tasarım alanının solundan; right: sağ kenar payı (güvenli alan)
static func locker_layout(screen_right: float, right: float) -> Dictionary:
	var tab_x := minf(LOCKER_TAB_X, screen_right - right - LOCKER_TAB_SIZE / 2.0)
	var tabs: Array[Vector2] = []
	for i in LOCKER_TABS.size():
		tabs.append(Vector2(tab_x, LOCKER_TAB_TOP + i * LOCKER_TAB_GAP))
	# Sekmeler sola kayarsa (geniş sağ pay) ızgara ve düdük de onlarla kayar, araları korunur
	var step := LOCKER_CELL + LOCKER_CELL_GAP
	var shift := minf(0.0, tab_x - LOCKER_TAB_SIZE / 2.0 - LOCKER_CELL_GAP * 2.0 - (LOCKER_GRID_CENTER.x + 2.0 * step + LOCKER_CELL / 2.0))
	var grid := LOCKER_GRID_CENTER + Vector2(shift, 0.0)
	var cells: Array[Rect2] = []
	for i in 10:
		var c := grid + Vector2((i % 5 - 2) * step, (i / 5 - 0.5) * step)
		cells.append(Rect2(c - Vector2.ONE * LOCKER_CELL / 2.0, Vector2.ONE * LOCKER_CELL))
	return {"tabs": tabs, "tab_size": LOCKER_TAB_SIZE, "cells": cells, "ready": LOCKER_READY + Vector2(shift, 0.0),
		"ready_radius": LOCKER_READY_RADIUS, "preview": LOCKER_PREVIEW, "preview_size": LOCKER_PREVIEW_SIZE}


static func animal(id: String) -> SportAnimalData:
	return load("res://oyunlar/spor_senligi/hayvanlar/%s.tres" % id) as SportAnimalData


## Tribündeki arkadaşlar: sporcu dışındaki hayvanlardan SPECTATOR_SPOTS kadar (karışık sırayla)
static func spectators(athlete: String) -> Array[String]:
	var out: Array[String] = []
	for id in ANIMALS:
		if id != athlete:
			out.append(id)
	out.shuffle()
	out.resize(SPECTATOR_SPOTS.size())
	return out


## Tribündeki bir yerin ayak noktası
static func spectator_point(spot: Vector2) -> Vector2:
	return Vector2(spot.x, STAND_TOP + spot.y * STAND_ROW_HEIGHT + STAND_ROW_HEIGHT * 0.7)


static func problems() -> Array[String]:
	var out: Array[String] = []
	for id in ANIMALS:
		if not ResourceLoader.exists("res://oyunlar/spor_senligi/hayvanlar/%s.tres" % id):
			out.append("hayvan verisi yok: %s" % id)
	if SPECTATOR_SPOTS.size() > ANIMALS.size() - 1:
		out.append("tribünde hayvandan fazla yer var")
	if BOARD_X - ZONE_LENGTH <= RUN_START_X:
		out.append("parlak şerit koşu başlangıcından önce başlıyor")
	if BOARD_X + JUMP_MAX > SAND_END - 30.0:
		out.append("en uzun atlayış kum havuzunun dışına düşüyor")
	if BOARD_X + JUMP_MIN < SAND_START + 20.0:
		out.append("en kısa atlayış kum havuzunun önüne düşüyor")
	if JUMP_BASE + JUMP_SPEED_SHARE + JUMP_PERFECT_BONUS > 1.001:
		out.append("atlayış oranları 1'i aşıyor")
	if JOG_SPEED >= MAX_SPEED:
		out.append("koşu hızları ters")
	for tab in LOCKER_TABS:
		if tab_options(tab).size() > 10:
			out.append("soyunma odasında 10'dan fazla seçenek: %s" % tab)
	if not KIT_COLORS.has(DEFAULT_KIT["color"]) or not KIT_PATTERNS.has(DEFAULT_KIT["pattern"]) \
			or not EMBLEMS.has(DEFAULT_KIT["emblem"]) or not ACCESSORIES.has(DEFAULT_KIT["accessory"]):
		out.append("varsayılan forma listelerde yok")
	if not ANIMALS.has(DEFAULT_ATHLETE):
		out.append("varsayılan sporcu listede yok")
	for id: String in EVENTS:
		if int(EVENTS[id]["attempts"]) < 1:
			out.append("deneme sayısı yok: %s" % id)
	return out
