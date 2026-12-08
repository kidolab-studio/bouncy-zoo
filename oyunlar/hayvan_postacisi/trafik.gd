extends RefCounted
# Trafik (Traffic; sahneden bağımsız, her karede oyun günceller, harita.gd çizer): trafik ışığı ve ördekli yaya geçidi.
# Işık normalde yeşildir; araba kavşağa yaklaşınca (LIGHT_APPROACH) sarı, sonra kırmızı yanar, kırmızı bitince yeşile
# döner ve bir süre (LIGHT_COOLDOWN) yeniden kızarmaz. Yaya geçidinde araba yaklaşınca ördek ailesi karşıya geçer
# (ducks 0..1; geçmiyorsa -1). Sarı / kırmızı ışıkta ve ördekler geçerken araba bölgenin (ZONE) önünde durur: blocked
# (oyun arabanın ortasının eski ve yeni yerini verir; bölgeler arabanın burnunu da kapsayacak büyüklükte).
# İkisi de ceza değildir, araba yalnızca bekler.

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")

var light_on: bool = false
var crossing_on: bool = false
var light: String = "green"           # green / yellow / red
var ducks: float = -1.0               # ördeklerin geçişi (0..1); geçmiyorsa -1
var duck_side: float = 1.0            # 1: ördekler DUCK_FROM'da bekler (DUCK_TO'ya geçer), -1: tersi
var _light_time: float = 0.0
var _light_cool: float = 0.0
var _duck_cool: float = 0.0


func setup(day_index: int, endless: bool) -> void:
	light_on = endless or day_index >= Settings.LIGHT_DAY
	crossing_on = endless or day_index >= Settings.CROSSING_DAY
	reset()


func reset() -> void:
	light = "green"
	ducks = -1.0
	_light_time = 0.0
	_light_cool = 0.0
	_duck_cool = 0.0


func light_center() -> Vector2:
	return Settings.ROAD_NODES[Settings.LIGHT_NODE]


## van: arabanın yeri (harita biriminde)
func update(delta: float, van: Vector2) -> void:
	if light_on:
		var d := van.distance_to(light_center())
		match light:
			"green":
				_light_cool -= delta
				if _light_cool <= 0.0 and d < Settings.LIGHT_APPROACH and d > Settings.LIGHT_ZONE:
					light = "yellow"
					_light_time = Settings.LIGHT_YELLOW
			"yellow":
				_light_time -= delta
				if _light_time <= 0.0:
					light = "red"
					_light_time = Settings.LIGHT_RED
			"red":
				_light_time -= delta
				if _light_time <= 0.0:
					light = "green"
					_light_cool = Settings.LIGHT_COOLDOWN
	if crossing_on:
		if ducks < 0.0:
			_duck_cool -= delta
			var d := van.distance_to(Settings.CROSSING)
			if _duck_cool <= 0.0 and d < Settings.CROSSING_APPROACH and d > Settings.CROSSING_ZONE:
				ducks = 0.0
		else:
			ducks += delta / Settings.DUCK_TIME
			if ducks >= 1.0:
				ducks = -1.0
				duck_side = -duck_side
				_duck_cool = Settings.CROSSING_COOLDOWN


## Araba from'dan to'ya gidebilir mi: kırmızı / sarı ışıkta ya da ördekler geçerken bölgeye giremez (içindeyse çıkabilir)
func blocked(from: Vector2, to: Vector2) -> bool:
	if light_on and light != "green" and _enters(from, to, light_center(), Settings.LIGHT_ZONE):
		return true
	if crossing_on and ducks >= 0.0 and _enters(from, to, Settings.CROSSING, Settings.CROSSING_ZONE):
		return true
	return false


static func _enters(from: Vector2, to: Vector2, center: Vector2, radius: float) -> bool:
	return from.distance_to(center) > radius and to.distance_to(center) <= radius
