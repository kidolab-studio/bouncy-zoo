extends RefCounted
# Sipariş üreticisi (sahneden bağımsız; oyun ve testler kullanır). Hayvanın istediği evin bitmiş hali balonda görünür;
# seçim adımlarında doğru alet siparişten gelir, raftaki çeldiriciler buradan seçilir.

const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")


## Yeni sipariş (lot: arsa; hayvanın evi ya da okul / kule). level: zorluk ({"choices", "pattern": "AB" / "mixed", "windows": en çok pencere}; ayarlar.gd
## DAYS / day_info). Dönen: {"animal" (şantiyede bekleyen), "lot", "building", "pattern" (tuğla sıralarının renkleri, alttan üste), "prefill" (hazır gelen
## sıra sayısı: desenin ilk birimi), "window", "windows", "door" (hayvanın boyuna göre), "roof", "color" (çatının ya da
## ahır duvarının boyası), "logs" (kütük ev kat sayısı), "choices"}. Yapının kullanmadığı alanlar da doludur.
static func make(lot: String, level: Dictionary) -> Dictionary:
	var animal := Settings.owner_of(lot)
	var keys: Array = ["AB"] if level.get("pattern", "AB") == "AB" else Settings.PATTERNS.keys()
	var unit: Array = Settings.PATTERNS[keys.pick_random()]
	var colors := Settings.BRICK_ORDER.duplicate()
	colors.shuffle()
	var pattern: Array[String] = []
	for k in Settings.WALL_ROWS:
		pattern.append(colors[unit[k % unit.size()]])
	var building := Settings.building_of(lot)
	return {
		"animal": animal,
		"lot": lot,
		"building": building,
		"pattern": pattern,
		"prefill": unit.size(),
		"window": Settings.WINDOWS.pick_random(),
		"windows": Settings.WINDOW_RANGE.y if building == "okul" else randi_range(Settings.WINDOW_RANGE.x, mini(int(level.get("windows", 2)), Settings.WINDOW_RANGE.y)),
		"door": Settings.DOOR_SIZES[lot],
		"rungs": randi_range(Settings.RUNG_RANGE.x, Settings.RUNG_RANGE.y),
		"hole": Settings.HOLE_SHAPES.pick_random(),
		"roof": Settings.ROOFS.pick_random(),
		"color": Settings.PAINT_ORDER.pick_random(),
		"logs": randi_range(Settings.LOG_RANGE.x, Settings.LOG_RANGE.y),
		"choices": int(level.get("choices", 2)),
	}


## Kasaba işi siparişi: {"animal": "kunduz" (şantiyede bekleyen usta), "job", "color" (yol çizgisi / çit / korkuluk
## boyası), "tree", "bulb", "basin", "choices"}
static func make_job(job: String, level: Dictionary) -> Dictionary:
	return {
		"animal": "kunduz",
		"job": job,
		"color": Settings.PAINT_ORDER.pick_random(),
		"tree": Settings.TREES.pick_random(),
		"bulb": Settings.BULBS.pick_random(),
		"basin": Settings.BASINS.pick_random(),
		"choices": int(level.get("choices", 2)),
	}


static func steps(order: Dictionary) -> Array:
	return Settings.steps_of(order)


## Adımın doğru aleti (tuğlada placed: duvardaki sıra sayısı; sıradaki sıranın rengi)
static func choice_tool(s: Dictionary, order: Dictionary, placed: int = 0) -> String:
	if s.has("tool"):
		return s["tool"]
	if s.has("free"):
		return ""
	if s["choice"] == "pattern":
		var pattern: Array = order["pattern"]
		return s["prefix"] + pattern[mini(placed, pattern.size() - 1)]
	return s["prefix"] + str(order[s["choice"]])


## Raftaki seçenekler: doğrusu ve çeldiriciler (toplam count; tuğla deseninde desenin bütün renkleri ve çeldiriciler),
## karışık sırada
static func choice_tools(s: Dictionary, order: Dictionary, count: int, placed: int = 0) -> Array[String]:
	var out: Array[String] = []
	if s.has("free"):
		# Serbest adım: bütün seçenekler, sırasıyla
		for value: String in Settings.FREE[s["free"]]:
			out.append(s["prefix"] + value)
		return out
	if s["choice"] == "pattern":
		for color: String in order["pattern"]:
			if not s["prefix"] + color in out:
				out.append(s["prefix"] + color)
	else:
		out.append(choice_tool(s, order, placed))
	var others: Array[String] = []
	for value in Settings.CHOICES[s["choice"]]:
		var id: String = s["prefix"] + str(value)
		if not id in out:
			others.append(id)
	others.shuffle()
	out.append_array(others.slice(0, maxi(count - out.size(), 0)))
	out.shuffle()
	return out


## Siparişteki hatalar (testler)
static func problems(order: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if order.has("job"):
		if not Settings.JOBS.has(order["job"]):
			out.append("tanımsız kasaba işi: %s" % order["job"])
		if not order["color"] in Settings.PAINT_ORDER or not order["tree"] in Settings.TREES or not order["bulb"] in Settings.BULBS or not order["basin"] in Settings.BASINS:
			out.append("bilinmeyen boya / ağaç / ampul / havuz")
		return out
	if not order["lot"] in Settings.BUILDING_ANIMALS.get(order["building"], []):
		out.append("%s arsasında %s yapılmaz" % [order["lot"], order["building"]])
	if order["animal"] != Settings.owner_of(order["lot"]):
		out.append("şantiyede bekleyen yanlış: %s" % order["animal"])
	if order["door"] != Settings.DOOR_SIZES[order["lot"]]:
		out.append("kapı boyu hayvana uymuyor")
	var pattern: Array = order["pattern"]
	if pattern.size() != Settings.WALL_ROWS:
		out.append("tuğla sırası sayısı yanlış")
	for color: String in pattern:
		if not color in Settings.BRICK_ORDER:
			out.append("bilinmeyen tuğla rengi: %s" % color)
	var prefill := int(order["prefill"])
	if prefill < 2 or prefill >= Settings.WALL_ROWS:
		out.append("hazır sıra sayısı yanlış: %d" % prefill)
	else:
		for k in range(prefill, pattern.size()):
			if pattern[k] != pattern[k - prefill]:
				out.append("desen tekrar etmiyor")
				break
		if pattern.slice(0, prefill).count(pattern[0]) == prefill:
			out.append("desende tek renk var")
	if int(order["windows"]) < Settings.WINDOW_RANGE.x or int(order["windows"]) > Settings.WINDOW_RANGE.y:
		out.append("pencere sayısı aralığın dışında")
	if int(order["logs"]) < Settings.LOG_RANGE.x or int(order["logs"]) > Settings.LOG_RANGE.y:
		out.append("kütük sayısı aralığın dışında")
	if not order["window"] in Settings.WINDOWS or not order["roof"] in Settings.ROOFS or not order["color"] in Settings.PAINT_ORDER:
		out.append("bilinmeyen pencere / çatı / boya")
	return out
