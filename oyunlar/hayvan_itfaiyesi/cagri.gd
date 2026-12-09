extends RefCounted
# Çağrı üretici (Call; sahneden bağımsız, testler de kullanır). make() bir çağrı sözlüğü döndürür:
#   incident: olay (ayarlar.gd INCIDENTS), crew: itfaiyecinin hayvanı, caller: çağıran, pet: kurtarılan küçük hayvan,
#   flames: çöp kutusundaki alev sayısı, floor: yanan pencerenin katı (1-4), hydrant: doğru musluğun rengi,
#   hydrants: kaldırımdaki muslukların renkleri (sırasıyla), tool: istasyondan alınacak alet ("" yok),
#   tools: raftaki aletler (sırasıyla).
# Zorluk (level) ayarlar.gd LEVEL biçiminde: flames, floors, hydrants, tools. steps(job) adımları verir.

const Settings := preload("res://oyunlar/hayvan_itfaiyesi/ayarlar.gd")


## avoid: bu hayvanlar çağıran olmasın (aynı gün iki kez gelmesin)
static func make(incident: String, level: Dictionary = Settings.LEVEL, avoid: Array = []) -> Dictionary:
	var pet: String = Settings.PETS[randi() % Settings.PETS.size()]
	var others := Settings.ANIMALS.filter(func(a: String) -> bool: return a != pet)
	others.shuffle()
	var callers := others.filter(func(a: String) -> bool: return not a in avoid)
	var caller: String = callers[0] if not callers.is_empty() else others[0]
	others.erase(caller)
	var flames: Vector2i = level["flames"]
	var floors: Vector2i = level["floors"]
	var colors := Settings.HYDRANT_COLORS.keys()
	colors.shuffle()
	var hydrants := colors.slice(0, int(level["hydrants"]))
	var tool: String = Settings.INCIDENTS[incident].get("tool", "")
	var tools: Array = []
	if tool != "":
		var rest := Settings.TOOLS.filter(func(t: String) -> bool: return t != tool)
		rest.shuffle()
		tools = [tool] + rest.slice(0, int(level["tools"]) - 1)
		tools.shuffle()
	return {
		"incident": incident,
		"crew": others[0],
		"caller": caller,
		"pet": pet,
		"flames": randi_range(flames.x, flames.y),
		"floor": randi_range(floors.x, floors.y),
		"hydrant": hydrants[randi() % hydrants.size()],
		"hydrants": hydrants,
		"tool": tool,
		"tools": tools,
	}


## İstasyon adımları (giyinme, varsa alet seçimi, siren) ve olayın adımları
static func steps(job: Dictionary) -> Array:
	var out: Array = [Settings.STATION_STEPS[0]]
	if job["tool"] != "":
		out.append(Settings.CHOOSE_STEP)
	out.append(Settings.STATION_STEPS[1])
	out.append_array(Settings.INCIDENTS[job["incident"]]["steps"])
	return out


static func problems(job: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not Settings.INCIDENTS.has(job["incident"]):
		out.append("olay tanımsız")
		return out
	var names := [job["crew"], job["caller"], job["pet"]]
	for i in names.size():
		if not names[i] in Settings.ANIMALS:
			out.append("hayvan tanımsız: %s" % names[i])
		for j in range(i + 1, names.size()):
			if names[i] == names[j]:
				out.append("aynı hayvan iki rolde: %s" % names[i])
	if not job["pet"] in Settings.PETS:
		out.append("kurtarılan hayvan küçük değil")
	if job["flames"] < 1 or job["flames"] > Settings.MAX_FLAMES:
		out.append("alev sayısı geçersiz")
	if job["floor"] < 1 or job["floor"] > Settings.MAX_FLOORS:
		out.append("kat geçersiz")
	if not job["hydrant"] in job["hydrants"] or job["hydrants"].size() > Settings.MAX_HYDRANTS:
		out.append("musluklar geçersiz")
	if job["tool"] != "":
		if not job["tool"] in job["tools"] or job["tools"].size() < 1:
			out.append("raftaki aletler doğru aleti içermiyor")
	elif not job["tools"].is_empty():
		out.append("aletsiz olayda raf dolu")
	return out
