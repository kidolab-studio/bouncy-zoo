extends RefCounted
# Hayvan Spor Şenliği: sahneden bağımsız saf hesaplar (headless test edilir; testler/tablo_testi.gd).
# Uzun atlama: koşu hızı (basılı tut / bırak), atlayışın oranı ve uzunluğu, havadaki yay. Çuval: ritim halkası.
# Yüzme: kulacın uzunluğu. Basket: atış hızı, topun bir adımı (pano, çember, basket), atış sonucu, bulunabilir atış.

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")


## Bir kare sonra koşu hızı: basılı tutarken MAX_SPEED'e doğru hızlanır, bırakınca JOG_SPEED'e yavaşlar
static func run_speed(speed: float, holding: bool, delta: float) -> float:
	if holding:
		return minf(speed + Settings.RUN_ACCEL * delta, Settings.MAX_SPEED)
	return maxf(speed - Settings.RUN_DECEL * delta, Settings.JOG_SPEED) if speed > Settings.JOG_SPEED else Settings.JOG_SPEED


## Hız 0..1 (JOG_SPEED → 0, MAX_SPEED → 1)
static func speed_ratio(speed: float) -> float:
	return clampf((speed - Settings.JOG_SPEED) / (Settings.MAX_SPEED - Settings.JOG_SPEED), 0.0, 1.0)


## Parmak bu x'te kalktı: tam zamanında mı (tahtadan önceki parlak şeritte)
static func in_zone(x: float, zone: float = Settings.ZONE_LENGTH) -> bool:
	return x >= Settings.BOARD_X - zone and x <= Settings.BOARD_X


## Atlayışın oranı 0..1: hiç hızlanmadan JUMP_BASE, hız ve tam zamanında bırakmak ekler. Hızla tekdüze artar.
static func jump_ratio(speed: float, perfect: bool) -> float:
	var r := Settings.JUMP_BASE + Settings.JUMP_SPEED_SHARE * speed_ratio(speed)
	if perfect:
		r += Settings.JUMP_PERFECT_BONUS
	return clampf(r, 0.0, 1.0)


## Atlayışın uzunluğu (tahtadan iniş yerine, tasarım birimi)
static func jump_length(ratio: float) -> float:
	return lerpf(Settings.JUMP_MIN, Settings.JUMP_MAX, ratio)


static func flight_time(ratio: float) -> float:
	return lerpf(Settings.FLIGHT_TIME.x, Settings.FLIGHT_TIME.y, ratio)


## Havadaki yer: t 0..1 (tahtadan inişe); y yukarı eksi
static func flight_point(ratio: float, t: float) -> Vector2:
	var height := lerpf(Settings.FLIGHT_HEIGHT.x, Settings.FLIGHT_HEIGHT.y, ratio)
	return Vector2(Settings.BOARD_X + jump_length(ratio) * t, Settings.GROUND_Y - 4.0 * height * t * (1.0 - t))


# --- Çuval yarışı ---

# Halkanın döngüdeki zamanı: inişten sonra BEAT_TIME'da sporcuya küçülür, BEAT_LATE bekler, yeniden başlar
static func _beat_phase(t: float, beat: float = Settings.BEAT_TIME) -> float:
	return fmod(maxf(t, 0.0), beat + Settings.BEAT_LATE)


## Halkanın boyu (1 = hedef halka)
static func ring_scale(t: float, beat: float = Settings.BEAT_TIME) -> float:
	return lerpf(Settings.RING_START, 1.0, clampf(_beat_phase(t, beat) / beat, 0.0, 1.0))


## İnişten t saniye sonra dokunmak ritimde mi (süper hop)
static func on_beat(t: float, beat: float = Settings.BEAT_TIME) -> bool:
	return _beat_phase(t, beat) >= beat - Settings.BEAT_EARLY


# --- Yüzme ---

## Kulacın uzunluğu: sırayla (sol-sağ) güçlü, aynı taraf üst üste zayıf; ilk kulaç her zaman güçlü
static func stroke_distance(side: int, last_side: int) -> float:
	return Settings.WEAK_DISTANCE if side == last_side else Settings.STROKE_DISTANCE


# --- Basket ---

## Atış hızı: parmağın toptan uzaklığı (drag = parmak - top) x güç, en çok THROW_MAX
static func throw_velocity(drag: Vector2) -> Vector2:
	return (drag * Settings.THROW_POWER).limit_length(Settings.THROW_MAX)


static func ball_point(start: Vector2, velocity: Vector2, t: float) -> Vector2:
	return start + velocity * t + Vector2(0.0, 0.5 * Settings.BALL_GRAVITY * t * t)


## Yeni atışın durumu (ball_step günceller)
static func new_shot(velocity: Vector2) -> Dictionary:
	return {"pos": Settings.BALL_HOME, "vel": velocity, "time": 0.0, "scored": false, "rim": false, "board": false,
		"bounces": 0, "done": false}


## Topun bir adımı (oyun ve testler aynısını kullanır): yerçekimi; panoya çarpınca geri seker; çember düzlemini aşağı
## geçerken ortası çembere yakınsa basket (top filenin içinden düşer), çemberin kenarına değerse seker; yerde seker,
## iki sekmeden sonra, ekrandan çıkınca ya da SHOT_TIME dolunca atış biter.
static func ball_step(shot: Dictionary, delta: float) -> void:
	if shot["done"]:
		return
	var pos: Vector2 = shot["pos"]
	var vel: Vector2 = shot["vel"]
	vel.y += Settings.BALL_GRAVITY * delta
	var next := pos + vel * delta
	var r := Settings.BALL_RADIUS
	var board := Settings.BACKBOARD
	if vel.x > 0.0 and next.x + r >= board.position.x and pos.x + r < board.position.x + 4.0 \
			and next.y > board.position.y - r * 0.5 and next.y < board.end.y + r * 0.5:
		vel.x = -absf(vel.x) * 0.55
		next.x = board.position.x - r
		shot["board"] = true
	var rim := Settings.RIM
	if vel.y > 0.0 and pos.y < rim.y and next.y >= rim.y and not shot["scored"]:
		var k := (rim.y - pos.y) / (next.y - pos.y)
		var x := lerpf(pos.x, next.x, k)
		var off := absf(x - rim.x)
		if off <= Settings.SCORE_HALF:
			shot["scored"] = true
			vel = Vector2(vel.x * 0.25, minf(vel.y, 420.0))
			next.x = lerpf(next.x, rim.x, 0.4)
		elif off <= Settings.RIM_HALF + r:
			# Çemberin kenarı: dışa doğru seker
			shot["rim"] = true
			vel.y = -absf(vel.y) * 0.45
			vel.x = signf(x - rim.x) * maxf(absf(vel.x) * 0.5, 120.0)
			next.y = rim.y - 1.0
	var floor_y := Settings.GROUND_Y - r
	if next.y >= floor_y and vel.y > 0.0:
		next.y = floor_y
		vel.y = -vel.y * 0.5
		vel.x *= 0.7
		shot["bounces"] += 1
	shot["pos"] = next
	shot["vel"] = vel
	shot["time"] += delta
	if shot["bounces"] >= 2 or next.x < -300.0 or next.x > 1600.0 or shot["time"] >= Settings.SHOT_TIME:
		shot["done"] = true


## Atışı baştan sona dener (sabit adımla); sonuç durumu döner
static func simulate_shot(velocity: Vector2) -> Dictionary:
	var shot := new_shot(velocity)
	while not shot["done"]:
		ball_step(shot, 1.0 / 120.0)
	return shot


## Basket olan bir parmak yeri (drag = parmak - top) arar: tasarım alanında, toptan uzanılabilecek yerlerde
static func find_throw() -> Vector2:
	for y in range(-40, -420, -10):
		for x in range(40, 520, 10):
			var drag := Vector2(x, y)
			if simulate_shot(throw_velocity(drag))["scored"]:
				return drag
	return Vector2.ZERO


## İpucu için basket olan parmak yeri (drag = parmak - top): top çemberin ortasına FLIGHT süre sonra varır
static func ideal_drag(flight: float = 1.0) -> Vector2:
	var to := Settings.RIM - Settings.BALL_HOME
	var v := Vector2(to.x / flight, (to.y - 0.5 * Settings.BALL_GRAVITY * flight * flight) / flight)
	return v / Settings.THROW_POWER


# --- Bisiklet ---

## Yolun yüzeyi (y) x'te: düz yol + tepeler (sin² tümsek)
static func road_y(x: float) -> float:
	var y := Settings.ROAD_Y
	for h in Settings.HILLS:
		if x > h.x and x < h.y:
			var s := sin(PI * (x - h.x) / (h.y - h.x))
			y -= h.z * s * s
	return y


## Yolun eğimi: dy/dx (eksi = yokuş yukarı, artı = iniş)
static func road_slope(x: float) -> float:
	return (road_y(x + 2.0) - road_y(x - 2.0)) / 4.0


## Pedalın angle radyan dönmesiyle x'te ne kadar ilerlenir: yokuşta az (UPHILL_SLOW'a kadar), inişte ve düzde tam
static func pedal_distance(angle: float, x: float) -> float:
	var up := clampf(-road_slope(x) * 2.0, 0.0, 1.0)
	return absf(angle) * Settings.PEDAL_GAIN * lerpf(1.0, Settings.UPHILL_SLOW, up)


## İnişte kendiliğinden kayma hızı (düzde ve yokuşta 0; geri kayma yok)
static func coast_speed(x: float) -> float:
	return Settings.COAST_SPEED * clampf(road_slope(x) * 2.0, 0.0, 1.0)


## Parmak pedalın çevresinde önceki açıdan yeni açıya döndü: dönüş (radyan, işaretsiz; çok yakın / uzak parmak ve ani
## sıçrama sayılmaz). from / to parmak noktaları, center pedalın ortası
static func crank_turn(from: Vector2, to: Vector2, center: Vector2 = Settings.CRANK) -> float:
	var a := from - center
	var b := to - center
	for p in [a, b]:
		if p.length() < Settings.CRANK_REACH.x or p.length() > Settings.CRANK_REACH.y:
			return 0.0
	return minf(absf(wrapf(b.angle() - a.angle(), -PI, PI)), Settings.CRANK_STEP_MAX)


## Pedal düğmesinin yeri: CRANK, ama sağ kenar payı (çentik) büyükse içeri alınır. screen_right: ekranın sağ kenarı
## tasarım alanının solundan
static func crank_center(screen_right: float, right_pad: float) -> Vector2:
	var reach := Settings.CRANK_RADIUS + 40.0
	return Vector2(minf(Settings.CRANK.x, screen_right - right_pad - reach), Settings.CRANK.y)


# --- Kayak ---

## Kapıların yükseklikleri: GATES tane, ardışık ikisi aynı şeritte değil (rng ile)
static func ski_gates(rng: RandomNumberGenerator) -> Array[float]:
	var out: Array[float] = []
	var last := -1
	for i in Settings.GATES:
		var lane := rng.randi_range(0, Settings.GATE_LANES.size() - 1)
		if lane == last:
			lane = (lane + 1 + rng.randi_range(0, Settings.GATE_LANES.size() - 2)) % Settings.GATE_LANES.size()
		last = lane
		out.append(Settings.GATE_LANES[lane])
	return out


## Kayakçı kapının içinden mi geçiyor (ayak noktaları)
static func through_gate(skier_y: float, gate_y: float, half: float = Settings.GATE_HALF) -> bool:
	return absf(skier_y - gate_y) <= half


## Kapının pistteki yeri (başlangıçtan uzaklık)
static func gate_distance(i: int) -> float:
	return Settings.GATE_FIRST + i * Settings.GATE_GAP


## Pistin uzunluğu: son kapıdan sonra biraz daha
static func ski_length() -> float:
	return gate_distance(Settings.GATES - 1) + Settings.GATE_GAP
