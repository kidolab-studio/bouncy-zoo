extends SceneTree
# Hayvan Postacısı tablo testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/hayvan_postacisi/testler/tablo_testi.gd
# Denetler: ayarlar.gd problems() boş; yol ağı bağlı (her düğüm postaneden ulaşılabilir); her evin durma noktası bir
# yolun üstünde; rastgele yol noktaları arasındaki rota bitişik parçalardan oluşur, her parça kendi yolunun üstündedir
# ve rota boyunca ilerleyen araba hedefe varır; evlerin dokunma alanları üst üste binmez; her gün için 200 kez üretilen
# posta (posta.gd) günün tanımına uyar: ev ve mektup sayısı, evler günün anahtarlarında ayırt edilir, her eve mektup,
# her anahtar kullanılır.

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const Post := preload("res://oyunlar/hayvan_postacisi/posta.gd")
const RoadNet := preload("res://oyunlar/hayvan_postacisi/yol_agi.gd")
const MailMap := preload("res://oyunlar/hayvan_postacisi/harita.gd")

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
		var reported := false
		for k in 200:
			var problems := Post.problems(Post.make_day(info), info)
			if not problems.is_empty() and not reported:
				reported = true
				_check(false, "%d. gün postası: %s" % [i + 1, ", ".join(problems)])
	if _fails == 0:
		print("Tablo testi: hepsi tamam")
	else:
		print("Tablo testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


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
