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
	for id: String in EVENTS:
		if int(EVENTS[id]["attempts"]) < 1:
			out.append("deneme sayısı yok: %s" % id)
	return out
