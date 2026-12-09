extends RefCounted
# Görev üretici (Mission; sahneden bağımsız, testler de kullanır). make() bir görev sözlüğü döndürür:
#   mission: görev (ayarlar.gd MISSIONS), captain: günün kaptanı (Besle'nin hayvanı), creature: görevi veren deniz
#   canlısı, count: görevin sayısı (ağdaki düğüm / dipteki çöp / mağaradaki ışıltı), litter: çöplerin türleri (count
#   kadar; çöp görevinde), tool: gereken alet, options: raftaki aletler (doğru alet + başkaları, karışık; boşsa seçim
#   yok ve alet kendiliğinden takılır), mothers: yavru görevinde annelerin türleri (doğrusu = creature; karışık), hide:
#   yavrunun saklandığı yosun öbeği, dots: balondaki sayı noktaları (görevde sayı yoksa 0).
# steps(job) adımları verir: liman adımları (bin, alet seç, dal, sür) ve görevin adımları.

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")


## captain: kaptan (boşsa rastgele)
static func make(mission: String, level: Dictionary = Settings.LEVEL, captain: String = "") -> Dictionary:
	if captain == "":
		captain = Settings.ANIMALS[randi() % Settings.ANIMALS.size()]
	var range_: Vector2i = level["count"]
	var count := randi_range(range_.x, range_.y)
	var litter: Array[String] = []
	if mission == "cop":
		var kinds := Settings.LITTER.duplicate()
		kinds.shuffle()
		for i in count:
			litter.append(kinds[i % kinds.size()])
	var creature: String = Settings.MISSIONS[mission]["creature"]
	var mothers: Array[String] = []
	if creature == "":
		creature = Settings.BABIES[randi() % Settings.BABIES.size()]
		mothers.append(creature)
		var others := Settings.BABIES.filter(func(b: String) -> bool: return b != creature)
		others.shuffle()
		for b in others.slice(0, level.get("mothers", 2) - 1):
			mothers.append(b)
		mothers.shuffle()
	var tool: String = Settings.MISSIONS[mission]["tool"]
	var options: Array[String] = []
	if level.get("tools", 0) > 0 and tool != "":
		options.append(tool)
		var others := Settings.TOOLS.filter(func(t: String) -> bool: return t != tool)
		others.shuffle()
		for t in others.slice(0, level["tools"] - 1):
			options.append(t)
		options.shuffle()
	return {
		"mission": mission,
		"captain": captain,
		"creature": creature,
		"count": count,
		"dots": count if Settings.MISSIONS[mission].get("dots", true) else 0,
		"mothers": mothers,
		"hide": randi() % Settings.WEEDS,
		"litter": litter,
		"tool": tool,
		"options": options,
	}


static func steps(job: Dictionary) -> Array:
	var out: Array = Settings.DOCK_STEPS.filter(func(step: Dictionary) -> bool:
		return step["kind"] != Settings.Kind.CHOOSE or not job["options"].is_empty())
	out.append_array(Settings.MISSIONS[job["mission"]]["steps"])
	return out


static func problems(job: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not Settings.MISSIONS.has(job["mission"]):
		out.append("görev tanımsız")
		return out
	if not job["captain"] in Settings.ANIMALS:
		out.append("kaptan tanımsız: %s" % job["captain"])
	if not Settings.CREATURES.has(job["creature"]):
		out.append("canlı tanımsız: %s" % job["creature"])
	if job["count"] < 1 or job["count"] > Settings.MAX_COUNT:
		out.append("sayı geçersiz")
	if job["mission"] == "cop" and job["litter"].size() != job["count"]:
		out.append("çöp sayısı tutmuyor")
	if job["tool"] != Settings.MISSIONS[job["mission"]]["tool"]:
		out.append("alet yanlış")
	if not job["options"].is_empty() and not job["tool"] in job["options"]:
		out.append("raf doğru aleti içermiyor")
	if job["mission"] == "yavru":
		if not job["creature"] in Settings.BABIES or not job["creature"] in job["mothers"]:
			out.append("yavrunun annesi yok")
		if job["mothers"].size() < 2:
			out.append("anne az")
	for kind in job["litter"]:
		if not kind in Settings.LITTER:
			out.append("çöp tanımsız: %s" % kind)
	return out
