extends RefCounted
# Sipariş üreticisi (sahneden bağımsız; oyun ve testler kullanır). Hayvanın istediği evin bitmiş hali balonda görünür;
# seçim adımlarında doğru alet siparişten gelir.

const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")


## Yeni sipariş: {"animal", "building", "pattern" (tuğla sıralarının renkleri, alttan üste), "window", "windows",
## "door" (hayvanın boyuna göre), "roof", "color" (çatının boyası)}
static func make(building: String, animal: String) -> Dictionary:
	var brick: String = Settings.BRICK_ORDER.pick_random()
	var pattern: Array[String] = []
	for k in Settings.WALL_ROWS:
		pattern.append(brick)
	return {
		"animal": animal,
		"building": building,
		"pattern": pattern,
		"window": Settings.WINDOWS.pick_random(),
		"windows": Settings.WINDOW_COUNT,
		"door": Settings.DOOR_SIZES[animal],
		"roof": Settings.ROOFS.pick_random(),
		"color": Settings.PAINT_ORDER.pick_random(),
	}


static func steps(order: Dictionary) -> Array:
	return Settings.BUILDINGS[order["building"]]["steps"]


## Adımın doğru aleti (tuğlada placed: konmuş sıra sayısı)
static func choice_tool(s: Dictionary, order: Dictionary, placed: int = 0) -> String:
	if s.has("tool"):
		return s["tool"]
	if s["choice"] == "pattern":
		var pattern: Array = order["pattern"]
		return s["prefix"] + pattern[mini(placed, pattern.size() - 1)]
	return s["prefix"] + str(order[s["choice"]])


## Raftaki seçenekler: doğrusu ve count - 1 çeldirici, karışık sırada
static func choice_tools(s: Dictionary, order: Dictionary, count: int, placed: int = 0) -> Array[String]:
	var right := choice_tool(s, order, placed)
	var others: Array[String] = []
	for value: String in Settings.CHOICES[s["choice"]]:
		var id: String = s["prefix"] + value
		if id != right:
			others.append(id)
	others.shuffle()
	var out: Array[String] = [right]
	out.append_array(others.slice(0, maxi(count - 1, 0)))
	out.shuffle()
	return out


## Siparişteki hatalar (testler)
static func problems(order: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if not order["animal"] in Settings.BUILDING_ANIMALS[order["building"]]:
		out.append("%s %s yapısında oturmaz" % [order["animal"], order["building"]])
	if order["door"] != Settings.DOOR_SIZES[order["animal"]]:
		out.append("kapı boyu hayvana uymuyor")
	if (order["pattern"] as Array).size() != Settings.WALL_ROWS:
		out.append("tuğla sırası sayısı yanlış")
	for color: String in order["pattern"]:
		if not color in Settings.BRICK_ORDER:
			out.append("bilinmeyen tuğla rengi: %s" % color)
	if not order["window"] in Settings.WINDOWS or not order["roof"] in Settings.ROOFS or not order["color"] in Settings.PAINT_ORDER:
		out.append("bilinmeyen pencere / çatı / boya")
	return out
