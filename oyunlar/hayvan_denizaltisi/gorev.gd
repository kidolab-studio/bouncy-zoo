extends RefCounted
# Görev üretici (Mission; sahneden bağımsız, testler de kullanır). make() bir görev sözlüğü döndürür:
#   mission: görev (ayarlar.gd MISSIONS), captain: günün kaptanı (Besle'nin hayvanı), creature: görevi veren deniz
#   canlısı, count: görevin sayısı (ağdaki düğüm / dipteki çöp / mağaradaki ışıltı), litter: çöplerin türleri (count
#   kadar; çöp görevinde), tool: gereken alet, options: raftaki aletler (doğru alet + başkaları, karışık; boşsa seçim
#   yok ve alet kendiliğinden takılır), mothers: yavru görevinde annelerin türleri (doğrusu = creature; karışık), hide:
#   yavrunun saklandığı yosun öbeği, dots: balondaki sayı noktaları (görevde sayı yoksa 0), side: görev yeri sağda (1)
#   ya da solda (-1), rope: yolu gösteren ipin rengi, decoy: ikinci ipin rengi ("" yok), second: aynı yerdeki ikinci görev
#   ("" yok; ör. ağ + çöp), tools: gereken bütün aletler (tool ilki), corals: mercan görevinde yavru mercanların
#   renkleri (count kadar, hepsi ayrı), beds: yuvaların renkleri (aynı renkler, başka sırada), current: akıntının yönü
#   (1 sağa, -1 sola, 0 yok), realm: deniz dibinin teması (ayarlar.gd REALMS; bir günün dalışlarında tekrarlanmaz), seed:
#   dipteki süslerin yerleşimi (ekran boyutu değişince aynı kalsın), surprise: ikinci ipin götürdüğü sürpriz.
# make_day(gün) günün dalışlarını verir (DAY_DIVES tane; kaptan bütün gün aynı, yeni görev ilk dalış).
# steps(job) adımları verir: liman adımları (bin, alet seç, dal, sür) ve görevin adımları.

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")


## captain: kaptan (boşsa rastgele)
## mission "ag+cop" gibi yazılırsa iki görevli dalış olur; yoksa level double olasılığıyla çift görev seçilebilir
static func make(mission: String, level: Dictionary = Settings.LEVEL, captain: String = "") -> Dictionary:
	var second := ""
	if "+" in mission:
		second = mission.get_slice("+", 1)
		mission = mission.get_slice("+", 0)
	elif randf() < level.get("double", 0.0):
		var pairs := Settings.DOUBLE_PAIRS.filter(func(pair: Array) -> bool: return pair[0] == mission)
		if not pairs.is_empty():
			second = pairs[randi() % pairs.size()][1]
	if captain == "":
		captain = Settings.ANIMALS[randi() % Settings.ANIMALS.size()]
	var range_: Vector2i = level["count"]
	var count := randi_range(range_.x, range_.y)
	var litter: Array[String] = []
	if mission == "cop" or second == "cop":
		var kinds := Settings.LITTER.duplicate()
		kinds.shuffle()
		var amount := count if mission == "cop" else randi_range(range_.x, range_.y)
		for i in amount:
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
	var corals: Array[String] = []
	var beds: Array[String] = []
	if mission == "mercan":
		var colors := Settings.CORAL_COLORS.keys()
		colors.shuffle()
		corals.assign(colors.slice(0, count))
		beds.assign(corals.duplicate())
		beds.shuffle()
	var tool: String = Settings.MISSIONS[mission]["tool"]
	var tools: Array[String] = []
	for m in [mission, second]:
		if m != "" and Settings.MISSIONS[m]["tool"] != "" and not Settings.MISSIONS[m]["tool"] in tools:
			tools.append(Settings.MISSIONS[m]["tool"])
	var options: Array[String] = []
	if level.get("tools", 0) > 0 and not tools.is_empty():
		options.append_array(tools)
		var others := Settings.TOOLS.filter(func(t: String) -> bool: return not t in tools)
		others.shuffle()
		for t in others.slice(0, maxi(0, maxi(level["tools"], tools.size() + 1) - tools.size())):
			options.append(t)
		options.shuffle()
	var colors := Settings.BUOY_COLORS.keys()
	colors.shuffle()
	return {
		"mission": mission,
		"captain": captain,
		"creature": creature,
		"count": count,
		"dots": count if Settings.MISSIONS[mission].get("dots", true) else 0,
		"mothers": mothers,
		"hide": randi() % Settings.WEEDS,
		"side": 1.0 if randf() < 0.5 else -1.0,
		"rope": colors[0],
		"decoy": colors[1] if level.get("ropes", 1) >= 2 else "",
		"second": second,
		"second_dots": job_dots(second, litter.size()),
		"tools": tools,
		"litter": litter,
		"corals": corals,
		"beds": beds,
		"tool": tool,
		"options": options,
		"current": (1.0 if randf() < 0.5 else -1.0) if level.get("current", false) else 0.0,
		"realm": Settings.REALMS.keys().pick_random(),
		"seed": randi(),
		"surprise": Settings.SURPRISES.pick_random(),
	}


## Günün dalışları (index: 0'dan; endless: sonsuz dalış)
static func make_day(index: int, endless: bool = false) -> Array:
	var info := Settings.day_info(index, endless)
	var level: Dictionary = (info["level"] as Dictionary).duplicate()
	var double := float(level["double"])
	level["double"] = 0.0                   # çifti burada seçeriz (günün görevlerinden)
	var pairs := Settings.day_pairs(info)
	var captain: String = Settings.ANIMALS[randi() % Settings.ANIMALS.size()]
	var out: Array = []
	var last := ""
	var realms := Settings.REALMS.keys()
	realms.shuffle()
	var surprises := Settings.SURPRISES.duplicate()
	surprises.shuffle()
	for k in Settings.DAY_DIVES:
		var job: Dictionary
		if k == 0 and info["new"] != "":
			job = make(info["new"], level, captain)
		elif not pairs.is_empty() and randf() < double:
			var options := pairs.filter(func(pair: Array) -> bool: return pair[0] != last)
			var pair: Array = (options if not options.is_empty() else pairs)[randi() % (options if not options.is_empty() else pairs).size()]
			job = make(pair[0] + "+" + pair[1], level, captain)
		else:
			var pool: Array = info["missions"].filter(func(id: String) -> bool: return id != last)
			job = make(pool[randi() % pool.size()], level, captain)
		job["realm"] = realms[k % realms.size()]
		job["surprise"] = surprises[k % surprises.size()]
		last = job["mission"]
		out.append(job)
	return out


## İkinci görevin balondaki sayısı (çöp görevi: çöp sayısı)
static func job_dots(second: String, litter_count: int) -> int:
	return litter_count if second == "cop" else 0


## Adımlar: bin, her alet için bir seçim (raf varsa), dal, sür, görevin (ve ikinci görevin) adımları
static func steps(job: Dictionary) -> Array:
	var out: Array = []
	for step in Settings.DOCK_STEPS:
		if step["kind"] == Settings.Kind.CHOOSE:
			if not job["options"].is_empty():
				for t in job["tools"]:
					out.append(step)
		else:
			out.append(step)
	out.append_array(Settings.MISSIONS[job["mission"]]["steps"])
	if job["second"] != "":
		out.append_array(Settings.MISSIONS[job["second"]]["steps"])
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
	if (job["mission"] == "cop" or job["second"] == "cop") and job["litter"].is_empty():
		out.append("çöp yok")
	if job["mission"] == "mercan":
		var sorted_corals: Array = job["corals"].duplicate()
		var sorted_beds: Array = job["beds"].duplicate()
		sorted_corals.sort()
		sorted_beds.sort()
		if job["corals"].size() != job["count"] or sorted_corals != sorted_beds:
			out.append("mercanlar yuvalarla tutmuyor")
		for c in job["corals"]:
			if job["corals"].count(c) > 1:
				out.append("aynı renkte iki mercan")
	if job["mission"] == "cop" and job["litter"].size() != job["count"]:
		out.append("çöp sayısı tutmuyor")
	if job["tool"] != Settings.MISSIONS[job["mission"]]["tool"]:
		out.append("alet yanlış")
	for t in job["tools"]:
		if not job["options"].is_empty() and not t in job["options"]:
			out.append("raf gereken aleti içermiyor: %s" % t)
	if job["second"] != "" and not job["second"] in Settings.MISSIONS:
		out.append("ikinci görev tanımsız")
	if not job["rope"] in Settings.BUOY_COLORS or job["rope"] == job["decoy"]:
		out.append("ip rengi yanlış")
	if not Settings.REALMS.has(job["realm"]) or not job["surprise"] in Settings.SURPRISES:
		out.append("tema / sürpriz tanımsız")
	if job["options"].size() > 3:
		out.append("rafa sığmıyor")
	if job["mission"] == "yavru":
		if not job["creature"] in Settings.BABIES or not job["creature"] in job["mothers"]:
			out.append("yavrunun annesi yok")
		if job["mothers"].size() < 2:
			out.append("anne az")
	for kind in job["litter"]:
		if not kind in Settings.LITTER:
			out.append("çöp tanımsız: %s" % kind)
	return out
