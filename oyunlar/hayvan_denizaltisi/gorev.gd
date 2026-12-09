extends RefCounted
# Görev üretici (Mission; sahneden bağımsız, testler de kullanır). make() bir görev sözlüğü döndürür:
#   mission: görev (ayarlar.gd MISSIONS), captain: günün kaptanı (Besle'nin hayvanı), creature: görevi veren deniz
#   canlısı, knots: ağdaki düğüm sayısı.
# steps(job) adımları verir: liman adımları (bin, dal, sür) ve görevin adımları.

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")


## captain: kaptan (boşsa rastgele)
static func make(mission: String, level: Dictionary = Settings.LEVEL, captain: String = "") -> Dictionary:
	if captain == "":
		captain = Settings.ANIMALS[randi() % Settings.ANIMALS.size()]
	var knots: Vector2i = level["knots"]
	return {
		"mission": mission,
		"captain": captain,
		"creature": Settings.MISSIONS[mission]["creature"],
		"knots": randi_range(knots.x, knots.y),
	}


static func steps(job: Dictionary) -> Array:
	var out: Array = Settings.DOCK_STEPS.duplicate()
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
	if job["knots"] < 1 or job["knots"] > Settings.MAX_KNOTS:
		out.append("düğüm sayısı geçersiz")
	return out
