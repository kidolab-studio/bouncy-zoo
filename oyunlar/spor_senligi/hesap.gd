extends RefCounted
# Hayvan Spor Şenliği: sahneden bağımsız saf hesaplar (headless test edilir; testler/tablo_testi.gd).
# Uzun atlama: koşu hızı (basılı tut / bırak), atlayışın oranı ve uzunluğu, havadaki yay.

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
static func in_zone(x: float) -> bool:
	return x >= Settings.BOARD_X - Settings.ZONE_LENGTH and x <= Settings.BOARD_X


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
