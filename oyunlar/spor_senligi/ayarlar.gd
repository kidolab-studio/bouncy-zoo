extends RefCounted
# Hayvan Spor Şenliği ayarları (tek yer). Oyun, testler ve çizim script'leri buradan okur.
# Konumlar tasarım biriminde: dallar ve kürsü ekranın ortasındaki 1280x720'lik tasarım alanına göre (sol üst 0, 0);
# düğümler tasarım alanının sol üstüne konur, arka planlar ekranın tamamını kaplar.

## Dalların hareketleri (plan: ROADMAP.md 14. bölüm)
enum Kind { TAP, HOLD_RELEASE, ALTERNATE, FLING, CIRCLE, STEER, HANDOFF }

const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]

## Dallar: hareketi, kaç deneme (atış), rekoru var mı (rekor: büyük değer iyi)
## music: dal boyunca çalan müzik (ortak/sesler/muzik_<ad>.ogg; SesYoneticisi.muzik)
const EVENTS := {
	"cuval": {"kind": Kind.TAP, "record": false, "music": "spor_cuval"},
	"okculuk": {"kind": Kind.HOLD_RELEASE, "attempts": 5, "record": true, "music": "spor_okculuk"},
	"yuzme": {"kind": Kind.ALTERNATE, "record": false, "music": "spor_yuzme"},
	"basket": {"kind": Kind.FLING, "attempts": 5, "record": true, "music": "spor_basket"},
	"bisiklet": {"kind": Kind.CIRCLE, "record": false, "music": "spor_bisiklet"},
	"kayak": {"kind": Kind.STEER, "record": false, "music": "spor_kayak"},
	"bayrak_kosusu": {"kind": Kind.HANDOFF, "record": false, "music": "spor_bayrak"},
}
## Altı dal (mekânları ve madalya albümü bunlar; bayrak koşusu yalnızca 12. gün, meydanda)
const EVENT_ORDER: Array[String] = ["cuval", "okculuk", "yuzme", "basket", "bisiklet", "kayak"]

# --- Günler ve şenlik alanı ---
## Günler: o günün dalları (iki dal; 12. gün yalnızca bayrak koşusu) ve zorluk düzeyi (0 kolay, 1 orta, 2 zor). Bir
## dalın mekânı ilk geldiği gün açılır.
const DAYS: Array[Dictionary] = [
	{"events": ["cuval", "okculuk"], "level": 0},
	{"events": ["yuzme", "cuval"], "level": 0},
	{"events": ["basket", "okculuk"], "level": 0},
	{"events": ["bisiklet", "yuzme"], "level": 0},
	{"events": ["kayak", "basket"], "level": 0},
	{"events": ["cuval", "bisiklet"], "level": 1},
	{"events": ["okculuk", "kayak"], "level": 1},
	{"events": ["yuzme", "basket"], "level": 1},
	{"events": ["bisiklet", "cuval"], "level": 2},
	{"events": ["kayak", "okculuk"], "level": 2},
	{"events": ["basket", "yuzme"], "level": 2},
	{"events": ["bayrak_kosusu"], "level": 2},
]
const ENDLESS_LEVEL := 2
## Zorluk düzeyine göre (0, 1, 2): çuval halkasının süresi, okçuluk nişanının hızı, kayak kapısının yarı
## açıklığı ve pistin hızı
const LEVEL_BEAT_TIME: Array[float] = [0.75, 0.66, 0.58]
const LEVEL_AIM: Array[float] = [0.8, 1.0, 1.25]
const LEVEL_GATE_HALF: Array[float] = [56.0, 50.0, 45.0]
const LEVEL_SKI_SPEED: Array[float] = [270.0, 300.0, 330.0]
## Mekânların şenlik alanındaki yerleri (tasarım alanında) ve platform renkleri
const VENUES := {
	"cuval": {"at": Vector2(230, 320), "color": Color("ffb36b")},
	"okculuk": {"at": Vector2(495, 250), "color": Color("ffd96b")},
	"yuzme": {"at": Vector2(785, 250), "color": Color("7fd0f5")},
	"basket": {"at": Vector2(1050, 320), "color": Color("ff9a7a")},
	"bisiklet": {"at": Vector2(380, 555), "color": Color("9fe08a")},
	"kayak": {"at": Vector2(900, 555), "color": Color("c6d4ff")},
}
const VENUE_RADIUS := 86.0
const PLAZA := Vector2(640, 440)        # ortadaki meydan (kürsü)
const STARS_CENTER := Vector2(640, 62)  # gün yıldızları
const STARS_WIDTH := 560.0
const DAY_END_TIME := 2.6
const FINALE_TIME := 3.2
const OPENING_TIME := 1.2
const ALBUM_BUTTON_RADIUS := 50.0       # şenlik alanının sağ üstündeki albüm düğmesi
const RELAY := "bayrak_kosusu"         # meydanda yapılan dal (mekânı yok)

# --- Bayrak koşusu ---
const RELAY_STATIONS: Array[float] = [150.0, 400.0, 650.0, 900.0]   # dört koşucunun bekleme yeri
const RELAY_FINISH := 1150.0
const RELAY_TAP := 170.0               # her dokunuşta koşucunun hızına eklenen
const RELAY_MAX := 520.0
const RELAY_DECAY := 200.0             # dokunulmazsa hız böyle azalır (durana kadar)
const RELAY_REACH := 110.0             # sopa arkadaşın eline bu kadar yakın bırakılınca geçer
const BATON_LIFT := 30.0

# --- Kapanış töreni ---
const CLOSING_TIME := 4.2              # bütün sporcular sahnede dans eder, sonra final ekranı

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

# --- Okçuluk ---
const ARCHER_X := 250.0               # okçunun ayakları (GROUND_Y'de)
const TARGET := Vector2(1010, 410)    # hedef tahtasının ortası
const TARGET_RADIUS := 108.0          # en dış halka (içeri girmeyen ok ıskalar)
const TARGET_RINGS: Array[float] = [30.0, 66.0, 108.0]   # sarı (3 puan), kırmızı (2), mavi (1) halkaların yarıçapı
const DRAW_TIME := 0.85               # yayın tam gerilme süresi (basılı tutarken)
const AIM_RANGE := Vector2(150.0, 120.0)   # nişanın hedef çevresindeki salınım genişliği (yatay, dikey; yay gevşekken)
const AIM_TIGHTEN := 0.5              # yay tam gerilince salınım bu kata iner
const AIM_DROOP := 100.0              # yarım gerilmemiş yayda okun aşağı düşme payı
const ARROW_TIME := 0.5               # okun hedefe uçuş süresi
const ARROW_ARC := 46.0
const ARROW_REST := 0.7               # okun ardından sonraki oka geçmeden önce bekleme (sn)

# --- Yarış (çuval, yüzme, bisiklet, kayak: sporcu + rakipler yan yana şeritlerde) ---
const LANES := 4
const PLAYER_LANE := 2                  # sporcunun şeridi (0 arkada, 3 önde)
## Şeritlerin ayak noktaları (arkadan öne; aralık büyür = derinlik) ve boyutları (perspektif)
const LANE_Y: Array[float] = [474.0, 531.0, 596.0, 668.0]
const LANE_SCALE: Array[float] = [0.56, 0.62, 0.69, 0.77]
const PLAYER_SCREEN_X := 330.0          # kamera sporcuyu ekranda bu x'te tutar
const CAMERA_FINISH_X := 1030.0         # kamera durunca bitiş çizgisi ekranda burada
const RIVALS := 3
const LIGHTS_TIME := 2.1                # üç ışık yanıp yeşile döner, sonra yarış başlar
const RANK_WAIT := 1.6                  # sporcu bitirdikten sonra rakipleri bekleme (en çok)
const RANK_BOARD_TIME := 3.0            # sıralama panosu
const FINISH_SLANT := 0.28              # bitiş çizgisinin eğikliği (derinlik hissi)
## Rakibin bitiş süresi, referans sürenin bu aralıkla çarpımı (düzeye göre); kolayda rakipler yavaş, zorda hızlı
const RIVAL_FACTOR: Array[Vector2] = [Vector2(1.1, 1.6), Vector2(0.95, 1.35), Vector2(0.85, 1.15)]
## Dala göre referans süre (sn): iyi oynayan bir çocuğun yaklaşık süresi
const REF_TIME := {"cuval": 24.0, "yuzme": 20.0, "bisiklet": 26.0, "kayak": 18.0}

# --- Çuval yarışı ---
const SACK_LENGTH := 2400.0          # başlangıçtan bitiş çizgisine (kurdele); kamera sporcuyu izler
const HOP_DISTANCE := 52.0           # her dokunuşta hop
const SUPER_DISTANCE := 92.0         # ritimde dokununca süper hop
const HOP_TIME := 0.34
const HOP_HEIGHT := 44.0
const SUPER_HEIGHT := 86.0
const BEAT_TIME := 0.75              # inişten sonra halkanın sporcuya küçülme süresi
const BEAT_EARLY := 0.16             # halka varmadan bu kadar önce dokunmak da ritimde sayılır
const BEAT_LATE := 0.1               # halka vardıktan sonra bu kadar bekler, sonra yeniden büyür
const RING_RADIUS := 64.0            # hedef halka (sporcunun ortasında)
const RING_START := 2.4              # küçülen halka bu kat büyük başlar

# --- Yüzme ---
const SWIM_LENGTH := 4000.0          # başlangıçtan duvara; kamera yüzücüyü izler
const STROKE_DISTANCE := 74.0        # sırayla (sol-sağ) kulaç
const WEAK_DISTANCE := 26.0          # aynı taraf üst üste
const STROKE_TIME := 0.32
const STROKE_BUTTON := Vector2(190, 636)   # sol kulaç simgesi (sağdaki 640'a göre aynada)
const STROKE_BUTTON_RADIUS := 66.0

# --- Basket ---
const SHOOTER_X := 270.0             # atıcı sporcunun ayakları (GROUND_Y'de)
const BALL_HOME := Vector2(352, 452) # top sporcunun elinde
const BALL_RADIUS := 26.0
const GRAB_RADIUS := 110.0           # topa bu kadar yakın dokunmak topu tutar
const RIM := Vector2(1000, 300)      # çemberin ortası
const RIM_HALF := 52.0               # çemberin yarı genişliği
const SCORE_HALF := 44.0             # topun ortası çemberden bu kadar yakında aşağı geçerse basket
const BACKBOARD := Rect2(1066, 160, 16, 170)  # pano (top çarpınca geri seker)
const BALL_GRAVITY := 1500.0
const THROW_POWER := 4.2             # parmağın toptan uzaklığı x bu = atış hızı
const THROW_MAX := 1500.0
const THROW_MIN_DRAG := 40.0         # daha kısa çekiş atış sayılmaz
const PREVIEW_TIME := 0.42           # kesik noktalı yörünge bu kadar saniyelik yolu gösterir
const SHOT_TIME := 2.6               # bir atış en çok bu kadar sürer

# --- Bisiklet ---
const BIKE_LENGTH := 2600.0           # başlangıçtan bitiş çizgisine (kamera bisikleti izler)
const ROAD_Y := 540.0                 # düz yolun referans yüksekliği (tepe hesabı; şeritler kendi yüksekliğinde)
## Tepeler: (başlangıç x, bitiş x, yükseklik); yol iki uçta düz, aralarda yumuşak tümsek
const HILLS: Array[Vector3] = [Vector3(520, 800, 55), Vector3(1150, 1500, 70), Vector3(1850, 2150, 60)]
const WHEEL_RADIUS := 32.0
const WHEEL_BASE := 74.0              # iki teker arası
const PEDAL_GAIN := 13.5              # pedalın her radyanı bu kadar ilerletir (düz yolda)
const UPHILL_SLOW := 0.55             # en dik yokuşta pedal bu kadar etkili
const COAST_SPEED := 260.0            # inişte kendiliğinden kayma hızı (en dik inişte)
const CRANK := Vector2(1120, 600)     # büyük pedal düğmesi (parmak çevresinde daire çizer)
const CRANK_RADIUS := 70.0
const CRANK_REACH := Vector2(28, 260) # parmağın pedala uzaklığı bu aralıktaysa dönüş sayılır
const CRANK_STEP_MAX := 0.7           # bir dokunma olayında en çok bu kadar radyan

# --- Kayak ---
const SKI_TOP := 470.0                # kayakçının en yukarı / en aşağı ayak noktası (arka / ön şerit)
const SKI_BOTTOM := 650.0
const SKI_STEER := 9.0                # kayakçı parmağın yüksekliğine bu çabuklukla döner
const SKI_BOOST := 0.3                # hızlanma tamken pist hızı bu oranda artar (kapıdan geçince dolar)
const SKI_BOOST_GAIN := 0.5           # her geçilen kapıda hızlanma payı
const SKI_BOOST_DECAY := 0.25         # hızlanma saniyede bu kadar söner (0 a doğru)
const SKI_MISS := -0.4                # kaçırılan kapıda hızlanma bu değere düşer (hafif yavaşlama)
const GATES := 16                     # kapı sayısı
const GATE_GAP := 330.0               # kapılar arası
const GATE_FIRST := 700.0             # ilk kapının başlangıçtan uzaklığı
const GATE_HALF := 56.0               # kapının yarı açıklığı (iki bayrak arası)
## Kapıların olabileceği yükseklikler (ayak noktası); ardışık kapılar farklı yerde
const GATE_LANES: Array[float] = [490.0, 560.0, 630.0]

# --- Kürsü ve madalya ---
const PODIUM_X := 560.0               # kürsünün ortası
const PODIUM_TOP := 470.0             # kürsünün üstü (sporcunun ayakları)
const PODIUM_SIZE := Vector2(300.0, 120.0)
const MEDAL_STAND := Vector2(1000.0, 330.0)   # madalyanın asılı durduğu askının kancası
const MEDAL_RADIUS := 50.0
const MEDAL_REACH := 120.0            # madalya göğse bu kadar yakın bırakılınca takılır
const MEDAL_LIFT := 40.0              # tutulan madalya parmağın bu kadar üstünde
## Sıra (rank): 1 altın, 2 gümüş, 3 bronz, 4 katılım rozeti. Madalya renkleri: açık, ana, koyu
const RANK_PARTICIPATION := 4
const MEDAL_TIERS := {
	1: [Color("fff1a8"), Color("ffcc33"), Color("d99a1e")],
	2: [Color("f6f8ff"), Color("cfd6ea"), Color("8f9ab8")],
	3: [Color("ffddb8"), Color("e8995a"), Color("a8602e")],
	4: [Color("d8f6f2"), Color("4fcfc4"), Color("26998f")],
}
## Tek kişilik dallarda madalya eşikleri (altın, gümüş, bronz için en az): basket giren atış, okçuluk puan oranı
const TIER_BASKET: Array[float] = [4.0, 2.0, 1.0]
const TIER_ARCHERY: Array[float] = [0.6, 0.4, 0.2]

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


## Günün tanımı: tabloda (DAYS) ya da sonsuz şenlikte rastgele iki dal
static func day_info(day: int, endless: bool) -> Dictionary:
	if endless:
		var pool := EVENT_ORDER.duplicate()
		pool.shuffle()
		return {"events": [pool[0], pool[1]], "level": ENDLESS_LEVEL}
	return DAYS[clampi(day, 0, DAYS.size() - 1)]


## O güne kadar açılmış mekânlar (sonsuzda hepsi)
static func open_venues(day: int, endless: bool) -> Array[String]:
	var out: Array[String] = []
	if endless:
		out.assign(EVENT_ORDER)
		return out
	for i in clampi(day, 0, DAYS.size() - 1) + 1:
		for id: String in DAYS[i]["events"]:
			if not out.has(id) and VENUES.has(id):
				out.append(id)
	return out


## Bugün ilk kez açılan mekânlar (açılış kutlaması)
static func opened_today(day: int) -> Array[String]:
	var before := open_venues(day - 1, false) if day > 0 else ([] as Array[String])
	var out: Array[String] = []
	for id in open_venues(day, false):
		if not before.has(id):
			out.append(id)
	return out


## Değerin sırası: thresholds altın, gümüş, bronz için en az değerler; hiçbirine yetmezse katılım (4)
static func rank_for(value: float, thresholds: Array[float]) -> int:
	for i in thresholds.size():
		if value >= thresholds[i] - 0.0001:
			return i + 1
	return RANK_PARTICIPATION


## Madalya renkleri (rank 1..4; bilinmeyen sıra altın)
static func tier_colors(rank: int) -> Array:
	return MEDAL_TIERS.get(rank, MEDAL_TIERS[1])


## Albüm düğmesinin ortası (ekranda): sağ üst köşe, geri düğmesiyle aynı yükseklik
static func album_button(screen: Vector2, right_pad: float, back: Rect2) -> Vector2:
	return Vector2(screen.x - right_pad - ALBUM_BUTTON_RADIUS, back.get_center().y)


static func animal(id: String) -> SportAnimalData:
	return load("res://oyunlar/spor_senligi/hayvanlar/%s.tres" % id) as SportAnimalData


## Yarışın rakipleri: sporcu dışından RIVALS hayvan, her biri farklı renkte formalı. [{"id", "kit", "lane"}]
static func pick_rivals(athlete: String, athlete_kit: Dictionary) -> Array[Dictionary]:
	var ids: Array[String] = []
	for id in ANIMALS:
		if id != athlete:
			ids.append(id)
	ids.shuffle()
	var colors: Array = KIT_COLORS.keys()
	colors.erase(athlete_kit.get("color", ""))
	colors.shuffle()
	var lanes: Array[int] = []
	for i in LANES:
		if i != PLAYER_LANE:
			lanes.append(i)
	lanes.shuffle()
	var out: Array[Dictionary] = []
	for i in RIVALS:
		out.append({"id": ids[i], "lane": lanes[i], "kit": {"color": colors[i], "pattern": KIT_PATTERNS.pick_random(),
			"emblem": EMBLEMS.pick_random(), "accessory": ACCESSORIES.pick_random()}})
	return out


## Tribündeki arkadaşlar: sporcu (ve exclude'daki rakipler) dışındaki hayvanlardan SPECTATOR_SPOTS kadar (karışık sırayla)
static func spectators(athlete: String, exclude: Array[String] = []) -> Array[String]:
	var out: Array[String] = []
	for id in ANIMALS:
		if id != athlete and not exclude.has(id):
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
	for id: String in EVENTS:
		if not ResourceLoader.exists("res://ortak/sesler/muzik_%s.ogg" % EVENTS[id].get("music", "")):
			out.append("dalın müziği yok: %s" % id)
	if TARGET_RINGS.size() != 3 or TARGET_RINGS[2] != TARGET_RADIUS or TARGET_RINGS[0] >= TARGET_RINGS[1] or TARGET_RINGS[1] >= TARGET_RINGS[2]:
		out.append("hedef halkaları bozuk")
	if TARGET.x - TARGET_RADIUS <= ARCHER_X + 120.0 or TARGET.y + TARGET_RADIUS >= GROUND_Y:
		out.append("hedef okçuya çok yakın ya da yere değiyor")
	for tab in LOCKER_TABS:
		if tab_options(tab).size() > 10:
			out.append("soyunma odasında 10'dan fazla seçenek: %s" % tab)
	if not KIT_COLORS.has(DEFAULT_KIT["color"]) or not KIT_PATTERNS.has(DEFAULT_KIT["pattern"]) \
			or not EMBLEMS.has(DEFAULT_KIT["emblem"]) or not ACCESSORIES.has(DEFAULT_KIT["accessory"]):
		out.append("varsayılan forma listelerde yok")
	if not ANIMALS.has(DEFAULT_ATHLETE):
		out.append("varsayılan sporcu listede yok")
	for id: String in EVENTS:
		if EVENTS[id].has("attempts") and int(EVENTS[id]["attempts"]) < 1:
			out.append("deneme sayısı yok: %s" % id)
	for id in EVENT_ORDER:
		if not EVENTS.has(id):
			out.append("sırada bilinmeyen dal: %s" % id)
		if not VENUES.has(id):
			out.append("mekânı yok: %s" % id)
	for i in DAYS.size():
		var evs: Array = DAYS[i]["events"]
		if evs.is_empty() or evs.size() > 2 or (evs.size() == 2 and evs[0] == evs[1]) or evs.any(func(e: String) -> bool: return not EVENTS.has(e)):
			out.append("%d. gün bozuk" % (i + 1))
		if int(DAYS[i]["level"]) < 0 or int(DAYS[i]["level"]) >= LEVEL_BEAT_TIME.size():
			out.append("%d. günün düzeyi bozuk" % (i + 1))
	if open_venues(DAYS.size() - 1, false).size() != EVENT_ORDER.size():
		out.append("bütün mekânlar açılmıyor")
	for half in LEVEL_GATE_HALF:
		if half >= GATE_LANES[1] - GATE_LANES[0]:
			out.append("kayak kapısı şeritten geniş")
	if BEAT_EARLY >= BEAT_TIME or SUPER_DISTANCE <= HOP_DISTANCE:
		out.append("çuval ritmi bozuk")
	if WEAK_DISTANCE >= STROKE_DISTANCE:
		out.append("yüzme ayarları bozuk")
	if HILLS.any(func(h: Vector3) -> bool: return h.x <= 170.0 + 100.0 or h.y >= 170.0 + BIKE_LENGTH - 300.0):
		out.append("tepe yolun ucunda")
	if GATE_LANES.any(func(y: float) -> bool: return y < SKI_TOP or y > SKI_BOTTOM):
		out.append("kapı kayak şeridinin dışında")
	if SCORE_HALF >= RIM_HALF or BACKBOARD.position.x <= RIM.x + RIM_HALF:
		out.append("basket çemberi / panosu bozuk")
	return out
