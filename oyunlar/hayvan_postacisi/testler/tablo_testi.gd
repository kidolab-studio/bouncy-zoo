extends SceneTree
# Hayvan Postacısı tablo testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/hayvan_postacisi/testler/tablo_testi.gd
# Denetler: ayarlar.gd problems() boş; yol ağı bağlı (her düğüm postaneden ulaşılabilir); her evin durma noktası bir
# yolun üstünde; rastgele yol noktaları arasındaki rota bitişik parçalardan oluşur, her parça kendi yolunun üstündedir
# ve rota boyunca ilerleyen araba hedefe varır; evlerin dokunma alanları üst üste binmez; her gün için 200 kez üretilen
# posta (posta.gd) günün tanımına uyar: ev ve mektup sayısı, evler günün anahtarlarında ayırt edilir, her eve mektup,
# her anahtar kullanılır; her gün açık yollardaki evler postaneden ulaşılabilir ve günün postası yalnızca onlara gider;
# trafik ışığı yaklaşan arabayı kavşağın önünde durdurur, sonra geçirir; ördekler geçerken araba geçide giremez.

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const Post := preload("res://oyunlar/hayvan_postacisi/posta.gd")
const RoadNet := preload("res://oyunlar/hayvan_postacisi/yol_agi.gd")
const MailMap := preload("res://oyunlar/hayvan_postacisi/harita.gd")
const Traffic := preload("res://oyunlar/hayvan_postacisi/trafik.gd")

var _fails := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	var net := RoadNet.new()
	net.setup(Settings.ROAD_NODES, Settings.ROAD_EDGES)
	_check(net.reachable(Settings.OFFICE_NODE).size() == Settings.ROAD_NODES.size(), "yol ağı bağlı değil")
	for id in Settings.ANIMALS:
		var stop := Settings.house_stop(id)
		_check(net.nearest(stop)["point"].distance_to(stop) < 0.5, "%s: durma noktası yolda değil" % id)
	seed(7)
	for k in 300:
		var a := net.nearest(Vector2(randf_range(0, 1280), randf_range(0, 720)))
		var b := net.nearest(Vector2(randf_range(0, 1280), randf_range(0, 720)))
		_check_route(net, a, b)
	var map := MailMap.new()
	for i in Settings.ANIMALS.size():
		for j in range(i + 1, Settings.ANIMALS.size()):
			var x := Settings.ANIMALS[i]
			var y := Settings.ANIMALS[j]
			_check(not map.house_rect(x).intersects(map.house_rect(y)), "%s ve %s evleri üst üste" % [x, y])
	map.free()
	for i in Settings.DAYS.size():
		var info: Dictionary = Settings.DAYS[i]
		var day_net := RoadNet.new()
		day_net.setup(Settings.ROAD_NODES, Settings.ROAD_EDGES, Settings.open_edges(i))
		var pool := Settings.open_houses(i)
		var seen := day_net.reachable(Settings.OFFICE_NODE)
		for id in pool:
			var at := day_net.nearest(Settings.house_stop(id))
			var e: Vector2i = Settings.ROAD_EDGES[at["edge"]]
			_check(at["point"].distance_to(Settings.house_stop(id)) < 0.5 and seen.has(e.x) and seen.has(e.y),
				"%d. gün: %s evine açık yoldan gidilemiyor" % [i + 1, id])
		var reported := false
		for k in 200:
			var made := Post.make_day(info, pool)
			for id: String in made["houses"]:
				if not id in pool and not reported:
					reported = true
					_check(false, "%d. gün: kapalı yoldaki eve posta: %s" % [i + 1, id])
			var problems := Post.problems(made, info)
			if not problems.is_empty() and not reported:
				reported = true
				_check(false, "%d. gün postası: %s" % [i + 1, ", ".join(problems)])
	_check_traffic()
	if _fails == 0:
		print("Tablo testi: hepsi tamam")
	else:
		print("Tablo testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


# Işık: kavşağa batıdan yaklaşan araba sarıda / kırmızıda bölgenin önünde durur, yeşilde geçer. Ördekler: geçerken
# araba geçide giremez.
func _check_traffic() -> void:
	var traffic := Traffic.new()
	traffic.setup(Settings.LIGHT_DAY, false)
	var node := Settings.ROAD_NODES[Settings.LIGHT_NODE]
	var van := node + Vector2(-260.0, 0.0)
	var stopped := false
	var passed := false
	for k in 600:
		traffic.update(1.0 / 60.0, van)
		var next := van + Vector2(7.0, 0.0)
		if traffic.blocked(van, next):
			stopped = true
			_check(van.distance_to(node) > Settings.LIGHT_ZONE, "araba ışıkta bölgenin içinde durdu")
		else:
			van = next
		if van.x > node.x + 100.0:
			passed = true
			break
	_check(stopped and passed, "ışık arabayı durdurup geçirmedi (durdu: %s, geçti: %s)" % [stopped, passed])
	traffic.setup(Settings.CROSSING_DAY, false)
	var at := Settings.CROSSING + Vector2(-120.0, 0.0)
	traffic.update(1.0 / 60.0, at)
	_check(traffic.ducks >= 0.0, "araba yaklaşınca ördekler geçmeye başlamadı")
	var walk := at
	var waited := false
	for k in 400:
		traffic.update(1.0 / 60.0, walk)
		var next := walk + Vector2(7.0, 0.0)
		if traffic.blocked(walk, next):
			waited = true
		else:
			walk = next
		if walk.x > Settings.CROSSING.x + 80.0:
			break
	_check(waited and walk.x > Settings.CROSSING.x + 80.0, "ördekler geçerken araba beklemedi ya da sonra geçemedi")


func _check_route(net: RoadNet, a: Dictionary, b: Dictionary) -> void:
	var path := net.route(a, b)
	_check(path.size() >= 2, "rota bulunamadı: %s → %s" % [a["point"], b["point"]])
	if path.size() < 2:
		return
	for k in range(1, path.size()):
		var edge: int = path[k]["edge"]
		_check(edge >= 0, "rotada yol yok")
		if edge < 0:
			return
		for p: Vector2 in [path[k - 1]["point"], path[k]["point"]]:
			_check(net.locate(p, edge)["point"].distance_to(p) < 0.01 and net.point_on(edge, net.locate(p, edge)["t"]).distance_to(p) < 0.5,
				"rota parçası yolunun üstünde değil")
	# Araba rota boyunca adım adım ilerleyip hedefe varır
	var at := a
	for step in 400:
		var p := net.route(at, b)
		if RoadNet.length_of(p) < 0.5:
			return
		at = net.advance(p, 7.0)
	_check(false, "araba hedefe varmadı: %s → %s" % [a["point"], b["point"]])
