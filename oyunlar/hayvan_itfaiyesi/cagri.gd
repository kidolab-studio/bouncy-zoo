extends RefCounted
# Çağrı üretici (Call; sahneden bağımsız, testler de kullanır). make() bir çağrı sözlüğü döndürür:
#   incident: olay (ayarlar.gd INCIDENTS), crew: itfaiyecinin hayvanı, caller: çağıran, pet: kurtarılan küçük hayvan,
#   flames: çöp kutusundaki alev sayısı, floor: yanan pencerenin katı (1-4), hydrant: doğru musluğun rengi,
#   hydrants: kaldırımdaki muslukların renkleri (sırasıyla), tool: istasyondan alınacak alet ("" yok),
#   tools: raftaki aletler (sırasıyla), route: kavşakta gidilecek evin rengi ("" kavşak yok), routes: tabeladaki iki
#   rengin sırası [yokuş, düz], next: iki olaylı çağrıda ikinci olayın çağrısı (yoksa anahtar yok).
# Zorluk (level) ayarlar.gd LEVEL biçiminde. steps(job) adımları verir.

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
	var need: Variant = Settings.INCIDENTS[incident].get("tool", "")
	var tool: String = need[randi() % need.size()] if need is Array else need
	var tools: Array = []
	if tool != "":
		var rest := Settings.TOOLS.filter(func(t: String) -> bool: return t != tool)
		rest.shuffle()
		tools = [tool] + rest.slice(0, int(level["tools"]) - 1)
		tools.shuffle()
	var houses := Settings.ROUTE_COLORS.keys()
	houses.shuffle()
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
		"route": houses[0] if level["route"] else "",
		"routes": [houses[0], houses[1]] if randi() % 2 == 0 else [houses[1], houses[0]],
	}


## İki olaylı çağrı: ilk olayın çağrısı, ikincisi "next" içinde. İtfaiyeci aynı; istasyonda alınacak alet (varsa)
## ilk çağrıya taşınır; kavşak yalnızca ilk olaya giderken.
static func make_double(pair: Array, level: Dictionary = Settings.LEVEL, avoid: Array = []) -> Dictionary:
	var first := make(pair[0], level, avoid)
	var second := {}
	for k in 20:                            # kurtarılan hayvan itfaiyeciyle aynı olmasın
		second = make(pair[1], level, avoid + [first["caller"], first["crew"]])
		if second["pet"] != first["crew"]:
			break
	second["crew"] = first["crew"]
	second["route"] = ""
	if second["tool"] != "":
		first["tool"] = second["tool"]
		first["tools"] = second["tools"]
	first["next"] = second
	return first


## İstasyon adımları (giyinme, varsa alet seçimi, siren, varsa kavşak) ve olayın adımları
static func steps(job: Dictionary) -> Array:
	var out: Array = [Settings.STATION_STEPS[0]]
	if job["tool"] != "":
		out.append(Settings.CHOOSE_STEP)
	out.append(Settings.STATION_STEPS[1])
	if job["route"] != "":
		out.append(Settings.ROUTE_STEP)
	out.append_array(Settings.INCIDENTS[job["incident"]]["steps"])
	return out


## Çağrıdaki olaylar (balon için; iki olaylıda iki tane)
static func incidents(job: Dictionary) -> Array:
	return [job["incident"], job["next"]["incident"]] if job.has("next") else [job["incident"]]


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
	var need: Variant = Settings.INCIDENTS[job["incident"]].get("tool", "")
	if job["tool"] != "":
		if not job["tool"] in job["tools"] or job["tools"].size() < 1:
			out.append("raftaki aletler doğru aleti içermiyor")
	elif not job["tools"].is_empty():
		out.append("aletsiz olayda raf dolu")
	if (need is Array and not job["tool"] in need) or (need is String and need != "" and job["tool"] != need):
		out.append("olayın istediği alet seçilmemiş")
	if job["route"] != "" and (not job["route"] in job["routes"] or job["routes"].size() != 2 or job["routes"][0] == job["routes"][1]):
		out.append("kavşak renkleri geçersiz")
	if job.has("next"):
		var second: Dictionary = job["next"]
		for problem in problems(second):
			out.append("ikinci olay: " + problem)
		if second["crew"] != job["crew"] or second["caller"] == job["caller"] or second["incident"] == job["incident"]:
			out.append("iki olaylı çağrıda roller karışık")
		if second["route"] != "" or second.has("next"):
			out.append("ikinci olayda kavşak / üçüncü olay")
		if second["tool"] != "" and second["tool"] != job["tool"]:
			out.append("ikinci olayın aleti istasyonda alınmıyor")
	return out
