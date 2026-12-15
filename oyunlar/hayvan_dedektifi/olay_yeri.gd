extends Node2D
# Olay yeri (CrimeScene): sabit, kaydırmasız sahne (yerler.gd çizer: park, mutfak, bahçe, plaj, oyuncak odası, kamp
# gecesi). İpuçlarının bulunma yolları (vaka.gd find):
#   scan: açıkta saklı, yalnızca büyüteç camının içinde görünür (mercek.gdshader); cam ipucunun üstünde FIND_TIME
#         kalınca bulunur. Büyüteç parmağın LENS_LIFT üstünde onu yumuşakça izler (alt kenarda kayma azalır).
#   lift: bir örtünün altında (çalı, yaprak, kum, kutu, havlu...); dokununca örtü kalkar, ipucu bulunur. İpucu olmayan
#         örtünün altından sürpriz çıkar.
#   dust: yüzeyde (buzdolabı kapağı, pencere, kaya); parmakla sürtünce fırça toz sürer, ayak izi yavaş yavaş belirir.
#   pieces: yırtık fotoğrafın parçaları yerde dağınık; çocuk onları çerçeveye dizer, fotoğrafta aksesuar görünür.
# Gece (kamp) ekran loştur (karanlik.gdshader); büyüteç yerine fener, ışık halkasının içi aydınlık.
# Bulunan ipucu clue_found ile bildirilir (oyun kartı şeride uçurur); hepsi bulununca all_found. Dokunmayı oyun iletir.
# Katmanlar: arka plan (_draw), gizli ipuçları (_hidden), örtüler ve bulunanlar (_front), fotoğraf parçaları
# (_pieces_layer), gece loşluğu (_dark), büyüteç / fener (_lens_node).

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const Clue := preload("res://oyunlar/hayvan_dedektifi/ipucu.gd")
const Places := preload("res://oyunlar/hayvan_dedektifi/yerler.gd")
const Acc := preload("res://oyunlar/hayvan_dedektifi/aksesuar.gd")
const LENS_SHADER: Shader = preload("res://oyunlar/hayvan_dedektifi/mercek.gdshader")
const DARK_SHADER: Shader = preload("res://oyunlar/hayvan_dedektifi/karanlik.gdshader")
const OUT := Color("3b2f6b")
const DUST_PRINT := 96.0               # yüzeyde beliren ayak izinin boyu

signal clue_found(index: int, at: Vector2)
signal all_found

var sounds: Node
var effects: Node2D

var case: Dictionary = {}
## Vakanın ilerlemesi (oyun tutar; büroya dönülüp gelinince kaldığı yerden): ipucu bulundu mu, örtü kalktı mı
var found: Array = []
var lifted: Array = []
var lens: Vector2 = Settings.LENS_REST

var _info: Dictionary = {}
var _view := Rect2(0, 0, 1280, 720)
var _lens_target: Vector2 = Settings.LENS_REST
var _dragging: bool = false
var _dwell: Array[float] = []
var _rub: Array[float] = []             # toz ipucunun belirme oranı 0..1
var _powder: Array[float] = []          # yüzeylerdeki toz (görünen pudra) 0..1
var _brush_surface: int = -1            # fırçalanan yüzey (dust dizisindeki sıra)
var _brush_pos: Vector2
var _brush_trail: float = 0.0
var _pieces: Array[Dictionary] = []     # fotoğraf parçaları: {clue, node, slot, size, placed}
var _drag_piece: int = -1
var _drag_offset: Vector2
var _lift_anim: Array[float] = []
var _wiggle: Array[float] = []
var _surprises: Array[Dictionary] = []
var _found_glow: Array[float] = []
var _idle: float = 0.0
var _time: float = 0.0

var _hidden := Node2D.new()
var _front := Node2D.new()
var _pieces_layer := Node2D.new()
var _dark := Node2D.new()
var _lens_node := Node2D.new()


func _ready() -> void:
	var lens_material := ShaderMaterial.new()
	lens_material.shader = LENS_SHADER
	_hidden.material = lens_material
	var dark_material := ShaderMaterial.new()
	dark_material.shader = DARK_SHADER
	_dark.material = dark_material
	_hidden.draw.connect(_draw_hidden)
	_front.draw.connect(_draw_front)
	_dark.draw.connect(func() -> void: _dark.draw_rect(_view, Color(0.05, 0.07, 0.22, Settings.DARK_ALPHA)))
	_lens_node.draw.connect(_draw_lens)
	for node in [_hidden, _front, _pieces_layer, _dark, _lens_node]:
		add_child(node)


func layout(view: Rect2) -> void:
	_view = view
	_clamp_lens()
	lens = _lens_target
	queue_redraw()
	_dark.queue_redraw()


## Vakanın olay yerini açar; found / lifted oyunun dizileri (paylaşılır, kaldığı yerden sürer)
func setup(new_case: Dictionary, found_list: Array, lifted_list: Array) -> void:
	case = new_case
	found = found_list
	lifted = lifted_list
	_info = Settings.PLACES[case["place"]]
	_dark.visible = _info.get("dark", false)
	var count: int = case["clues"].size()
	_dwell.resize(count)
	_dwell.fill(0.0)
	_found_glow.resize(count)
	_found_glow.fill(0.0)
	_rub.clear()
	for k in count:
		_rub.append(1.0 if found[k] else 0.0)
	_powder.resize(_info["dust"].size())
	_powder.fill(0.0)
	for k in count:
		var clue: Dictionary = case["clues"][k]
		if clue["find"] == "dust" and found[k]:
			_powder[_info["dust"].find(clue["at"])] = 1.0
	_lift_anim.clear()
	_wiggle.clear()
	for k in _info["covers"].size():
		_lift_anim.append(1.0 if lifted[k] else 0.0)
		_wiggle.append(0.0)
	_surprises.clear()
	_dragging = false
	_brush_surface = -1
	_drag_piece = -1
	_idle = 0.0
	_build_pieces()
	_lens_target = rest_point()
	_clamp_lens()
	lens = _lens_target
	queue_redraw()
	_dark.queue_redraw()


func done() -> bool:
	return not found.has(false)


# --- Fotoğraf parçaları ---

# Parça düğümü kendi dikdörtgenini maske olarak çizer (clip_children); içindeki fotoğraf düğümü fotoğrafın tamamını
# çizer, yalnızca parçanın kısmı görünür
func _build_pieces() -> void:
	for piece: Dictionary in _pieces:
		piece["node"].queue_free()
	_pieces.clear()
	for k in case["clues"].size():
		var clue: Dictionary = case["clues"][k]
		if clue["find"] != "pieces":
			continue
		var s := Settings.PHOTO_SIZE
		var cells: Array[Rect2] = []
		if int(clue["pieces"]) <= 2:
			cells = [Rect2(-s / 2.0, -s / 2.0, s / 2.0, s), Rect2(0, -s / 2.0, s / 2.0, s)]
		else:
			for row in 2:
				for col in 2:
					cells.append(Rect2(-s / 2.0 + col * s / 2.0, -s / 2.0 + row * s / 2.0, s / 2.0, s / 2.0))
		for i in cells.size():
			var cell := cells[i]
			var node := Node2D.new()
			node.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
			node.draw.connect(func() -> void: node.draw_rect(Rect2(-cell.size / 2.0, cell.size), Color.WHITE))
			var photo := Node2D.new()
			photo.position = -cell.get_center()
			photo.draw.connect(_draw_photo.bind(photo, clue))
			node.add_child(photo)
			var edge := Node2D.new()
			edge.draw.connect(func() -> void: edge.draw_rect(Rect2(-cell.size / 2.0, cell.size).grow(-2.0), OUT, false, 4.0))
			node.add_child(edge)
			_pieces_layer.add_child(node)
			var slot: Vector2 = clue["at"] + cell.get_center()
			var placed: bool = found[k]
			node.position = slot if placed else clue["at"] + Settings.PIECE_STARTS[i]
			node.rotation = 0.0 if placed else (0.16 if i % 2 == 0 else -0.12)
			_pieces.append({"clue": k, "node": node, "slot": slot, "size": cell.size, "placed": placed})


func _draw_photo(photo: Node2D, clue: Dictionary) -> void:
	var s := Settings.PHOTO_SIZE
	photo.draw_rect(Rect2(-s / 2.0, -s / 2.0, s, s), Color("fffaf0"))
	photo.draw_rect(Rect2(-s / 2.0 + 10.0, -s / 2.0 + 10.0, s - 20.0, s - 20.0), Color("cfeeff"))
	photo.draw_rect(Rect2(-s / 2.0 + 10.0, s * 0.18, s - 20.0, s * 0.32 - 10.0), Color("bfe8a8"))
	Acc.draw_piece(photo, Settings.accessory_from_key(clue["value"]), Vector2(0, 4), s * 0.72)


func _pieces_done(clue_index: int) -> bool:
	for piece: Dictionary in _pieces:
		if piece["clue"] == clue_index and not piece["placed"]:
			return false
	return true


func _drop_piece() -> void:
	var piece: Dictionary = _pieces[_drag_piece]
	var node: Node2D = piece["node"]
	node.scale = Vector2.ONE
	_drag_piece = -1
	if node.position.distance_to(piece["slot"]) < Settings.PIECE_SNAP:
		piece["placed"] = true
		node.create_tween().tween_property(node, "position", piece["slot"], 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sounds.play("adim", 1.1)
		effects.sparkle(to_global(piece["slot"]), 90.0)
		if _pieces_done(piece["clue"]):
			_find(piece["clue"])
	else:
		node.position.x = clampf(node.position.x, _view.position.x + 60.0, _view.end.x - 60.0)
		node.position.y = clampf(node.position.y, _info["floor"], _view.end.y - 50.0)


# --- Dokunma ---

func touch_down(point: Vector2) -> bool:
	_idle = 0.0
	var p := to_local(point)
	for i in range(_pieces.size() - 1, -1, -1):
		var piece: Dictionary = _pieces[i]
		var size: Vector2 = piece["size"]
		if not piece["placed"] and p.distance_to(piece["node"].position) < maxf(size.x, size.y) * 0.75:
			_drag_piece = i
			var node: Node2D = piece["node"]
			_pieces_layer.move_child(node, -1)
			node.rotation = 0.0
			node.scale = Vector2.ONE * 1.1
			_drag_offset = node.position - p
			sounds.play("pop", 1.2)
			return true
	var cover := _cover_at(p)
	if cover != -1:
		_lift(cover)
		return false
	var surface := _surface_at(p)
	if surface != -1:
		_brush_surface = surface
		_brush_pos = p
		return true
	_dragging = true
	_lens_target = Settings.lens_for(p, _view.end.y)
	_clamp_lens()
	return true


func touch_move(point: Vector2) -> void:
	_idle = 0.0
	var p := to_local(point)
	if _drag_piece != -1:
		_pieces[_drag_piece]["node"].position = p + _drag_offset
		return
	if _brush_surface != -1:
		_rub_at(p)
		return
	if _dragging:
		_lens_target = Settings.lens_for(p, _view.end.y)
		_clamp_lens()


func touch_up(_point: Vector2) -> void:
	cancel()


func cancel() -> void:
	if _drag_piece != -1:
		_drop_piece()
	_brush_surface = -1
	_dragging = false


## Büyütecin ilk yeri: LENS_REST, sağ kenar payı (çentik) büyükse içeri alınır
func rest_point() -> Vector2:
	var pad := EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0)
	return Vector2(minf(Settings.LENS_REST.x, _view.end.x - pad - Settings.LENS_RADIUS - 10.0), Settings.LENS_REST.y)


func _clamp_lens() -> void:
	var r := Settings.LENS_RADIUS
	_lens_target.x = clampf(_lens_target.x, _view.position.x + r, _view.end.x - r)
	_lens_target.y = clampf(_lens_target.y, _view.position.y + r, _view.end.y - r)


func _cover_at(p: Vector2) -> int:
	var covers: Array = _info["covers"]
	for k in covers.size():
		if not lifted[k] and p.distance_to(covers[k]["at"]) < Settings.COVER_RADIUS:
			return k
	return -1


func _surface_at(p: Vector2) -> int:
	var surfaces: Array = _info["dust"]
	for k in surfaces.size():
		if Rect2(surfaces[k] - Settings.DUST_SIZE / 2.0, Settings.DUST_SIZE).has_point(p):
			return k
	return -1


# Fırça yüzeyde gezdikçe toz sürülür; yüzeydeki ayak izi yavaş yavaş belirir
func _rub_at(p: Vector2) -> void:
	var at: Vector2 = _info["dust"][_brush_surface]
	var distance := p.distance_to(_brush_pos)
	_brush_pos = p
	if not Rect2(at - Settings.DUST_SIZE / 2.0, Settings.DUST_SIZE).grow(30.0).has_point(p):
		return
	_powder[_brush_surface] = minf(_powder[_brush_surface] + distance / Settings.DUST_RUB * 1.3, 1.0)
	_brush_trail += distance
	if _brush_trail > 90.0:
		_brush_trail = 0.0
		effects.puff(to_global(p), 70.0, 4)
		sounds.play("hisirti", randf_range(1.35, 1.6))
	for k in case["clues"].size():
		var clue: Dictionary = case["clues"][k]
		if clue["find"] == "dust" and clue["at"] == at and not found[k]:
			_rub[k] += distance / Settings.DUST_RUB
			if _rub[k] >= 1.0:
				_rub[k] = 1.0
				_find(k)


# Örtü kalkar: altındaki ipucu bulunur ya da sürpriz çıkar
func _lift(cover: int) -> void:
	lifted[cover] = true
	sounds.play("hisirti", randf_range(0.95, 1.08))
	var info: Dictionary = _info["covers"][cover]
	var at: Vector2 = info["at"]
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: _lift_anim[cover] = t, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var bits_color := {"cali": Color("6fc25a"), "yaprak": Color("e8913a"), "kum": Color("efc77a")}
	if bits_color.has(info["kind"]):
		effects.bits(to_global(at), 160.0, bits_color[info["kind"]], 8)
	for k in case["clues"].size():
		if case["clues"][k]["cover"] == cover and not found[k]:
			_find(k)
			return
	var kind: String = case["surprises"].get(cover, _info["surprises"][0])
	_surprises.append({"kind": kind, "at": at, "t": 0.0})
	sounds.play("kikir", randf_range(1.0, 1.15))


func _find(index: int) -> void:
	found[index] = true
	_dwell[index] = 0.0
	_found_glow[index] = 1.0
	var at: Vector2 = case["clues"][index]["at"]
	sounds.play("bulundu")
	effects.sparkle(to_global(at), 160.0)
	clue_found.emit(index, to_global(at))
	if done():
		all_found.emit()


# --- Her kare ---

func _process(delta: float) -> void:
	if case.is_empty():
		return
	_time += delta
	lens = lens.lerp(_lens_target, 1.0 - exp(-Settings.LENS_FOLLOW * delta))
	_lens_node.position = lens
	var lens_global := to_global(lens)
	(_hidden.material as ShaderMaterial).set_shader_parameter("lens_center", lens_global)
	(_hidden.material as ShaderMaterial).set_shader_parameter("lens_radius", Settings.LENS_RADIUS * global_scale.x)
	if _dark.visible:
		(_dark.material as ShaderMaterial).set_shader_parameter("light_center", lens_global)
		(_dark.material as ShaderMaterial).set_shader_parameter("light_radius", Settings.LENS_RADIUS * 1.25 * global_scale.x)
		(_dark.material as ShaderMaterial).set_shader_parameter("lamp_center", to_global(_info.get("lamp", Vector2(-1000, -1000))))
		(_dark.material as ShaderMaterial).set_shader_parameter("lamp_radius", 70.0 * global_scale.x)
	# Cam açıktaki bir ipucunun üstünde kalırsa ipucu bulunur
	for k in case["clues"].size():
		var clue: Dictionary = case["clues"][k]
		if found[k] or clue["find"] != "scan":
			continue
		if lens.distance_to(clue["at"]) < Settings.FIND_RADIUS:
			_dwell[k] += delta
			if _dwell[k] >= Settings.FIND_TIME:
				_find(k)
		else:
			_dwell[k] = maxf(_dwell[k] - delta * 2.0, 0.0)
	for k in _found_glow.size():
		_found_glow[k] = maxf(_found_glow[k] - delta * 0.6, 0.0)
	for k in _wiggle.size():
		_wiggle[k] = maxf(_wiggle[k] - delta * 1.6, 0.0)
	for s: Dictionary in _surprises:
		s["t"] += delta
	_surprises = _surprises.filter(func(s: Dictionary) -> bool: return s["t"] < 3.0)
	# Uzun süre dokunulmazsa sıradaki ipucunun yeri ışıldar ya da üstündeki örtü sallanır
	if not _dragging and _brush_surface == -1 and _drag_piece == -1 and not done():
		_idle += delta
		if _idle >= Settings.IDLE_HINT_TIME:
			_idle = Settings.IDLE_HINT_TIME - 3.5
			_idle_hint()
	_hidden.queue_redraw()
	_front.queue_redraw()
	_lens_node.queue_redraw()


func _idle_hint() -> void:
	for k in case["clues"].size():
		if found[k]:
			continue
		var clue: Dictionary = case["clues"][k]
		match clue["find"]:
			"lift":
				_wiggle[clue["cover"]] = 1.0
			"pieces":
				for piece: Dictionary in _pieces:
					if piece["clue"] == k and not piece["placed"]:
						effects.sparkle(to_global(piece["node"].position), 90.0)
						break
			_:
				effects.sparkle(to_global(clue["at"]), 90.0)
		return


## Başlangıç ipucu eli: sıradaki bulunmamış ipucuna göre örtüye dokun, yüzeyi fırçala, parçayı çerçeveye sürükle ya da
## büyüteci ipucuna sürükle
func hint() -> Dictionary:
	if case.is_empty() or done():
		return {}
	for k in case["clues"].size():
		if found[k]:
			continue
		var clue: Dictionary = case["clues"][k]
		match clue["find"]:
			"lift":
				return IpucuEli.dokun(to_global(clue["at"]))
			"dust":
				return IpucuEli.kaydir_yatay(to_global(clue["at"]), 110.0)
			"pieces":
				for piece: Dictionary in _pieces:
					if piece["clue"] == k and not piece["placed"]:
						return IpucuEli.surukle(to_global(piece["node"].position), to_global(piece["slot"]))
				return {}
		return IpucuEli.surukle(to_global(Settings.finger_for_lens(lens, _view.end.y)), to_global(Settings.finger_for_lens(clue["at"], _view.end.y)))
	return {}


## Testler için: açıktaki ipucunun parmağın ineceği yer (cam ipucunun üstüne gelsin)
func finger_for(index: int) -> Vector2:
	return to_global(Settings.finger_for_lens(case["clues"][index]["at"], _view.end.y))


func cover_point(cover: int) -> Vector2:
	return to_global(_info["covers"][cover]["at"])


## Testler için: bir ipucunun fotoğraf parçaları (ekran konumu ve yeri)
func pieces_of(index: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for piece: Dictionary in _pieces:
		if piece["clue"] == index:
			out.append({"at": to_global(piece["node"].position), "slot": to_global(piece["slot"]), "placed": piece["placed"]})
	return out


# --- Çizim ---

func _draw() -> void:
	Places.draw_place(self, case.get("place", "park"), _view)


# Açıktaki bulunmamış ipuçları (yalnızca cam içinde görünür)
func _draw_hidden() -> void:
	if case.is_empty():
		return
	for k in case["clues"].size():
		var clue: Dictionary = case["clues"][k]
		if not found[k] and clue["find"] == "scan":
			Clue.draw_scene_clue(_hidden, clue, clue["at"])


func _draw_front() -> void:
	if case.is_empty():
		return
	# Yüzeylerdeki toz (pudra) ve beliren izler
	var surfaces: Array = _info["dust"]
	for i in surfaces.size():
		if _powder[i] <= 0.01:
			continue
		var at: Vector2 = surfaces[i]
		for j in 22:
			var h := absf(sin(j * 12.9898 + i * 3.1) * 43758.5453)
			h -= floorf(h)
			var p := at + Vector2((h - 0.5) * Settings.DUST_SIZE.x * 0.8, (fmod(h * 7.0, 1.0) - 0.5) * Settings.DUST_SIZE.y * 0.8)
			Cizim.daire(_front, p, 5.0 + h * 5.0, Color(1, 1, 1, 0.45 * _powder[i]))
	for k in case["clues"].size():
		var clue: Dictionary = case["clues"][k]
		if clue["find"] == "dust" and _rub[k] > 0.0:
			Clue.draw_footprint(_front, clue["value"], clue["at"], DUST_PRINT, Color(OUT, 0.85 * minf(_rub[k], 1.0)))
		elif clue["find"] == "pieces":
			_draw_frame(clue)
	# Bulunan ipuçları: tam renkli, bulununca altın halka
	for k in case["clues"].size():
		var clue: Dictionary = case["clues"][k]
		if not found[k]:
			continue
		if _found_glow[k] > 0.0:
			Cizim.daire(_front, clue["at"], 90.0 + 30.0 * (1.0 - _found_glow[k]), Color(1.0, 0.85, 0.3, 0.35 * _found_glow[k]))
		if clue["find"] == "scan" or clue["find"] == "lift":
			Clue.draw_scene_clue(_front, clue, clue["at"])
	var covers: Array = _info["covers"]
	for k in covers.size():
		var at: Vector2 = covers[k]["at"] + Vector2(sin(_time * 40.0) * 6.0 * _wiggle[k], 0)
		Places.draw_cover(_front, covers[k]["kind"], at, _lift_anim[k])
	for s: Dictionary in _surprises:
		Places.draw_surprise(_front, s["kind"], s["at"], s["t"])
	if _brush_surface != -1:
		_draw_brush(_brush_pos)


# Fotoğraf çerçevesi: ahşap kenar, içinde parçaların yerleri kesik çizgiyle
func _draw_frame(clue: Dictionary) -> void:
	var s := Settings.PHOTO_SIZE
	var r := Rect2(clue["at"] - Vector2(s, s) / 2.0, Vector2(s, s))
	_front.draw_rect(r.grow(18.0), OUT)
	_front.draw_rect(r.grow(14.0), Color("d99a5b"))
	_front.draw_rect(r.grow(2.0), OUT)
	_front.draw_rect(r, Color(1, 1, 1, 0.7))
	var dash := Color(OUT, 0.35)
	_front.draw_dashed_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), dash, 3.0, 8.0)
	if int(clue["pieces"]) > 2:
		_front.draw_dashed_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), dash, 3.0, 8.0)


# Toz fırçası: parmağın altında, kılları aşağıda
func _draw_brush(at: Vector2) -> void:
	var handle := at + Vector2(26, -60)
	_front.draw_line(at + Vector2(6, -18), handle, OUT, 16.0, true)
	_front.draw_line(at + Vector2(6, -18), handle, Color("b0703a"), 10.0, true)
	var head := Rect2(at - Vector2(24, 18), Vector2(48, 20))
	_front.draw_rect(head.grow(3.0), OUT)
	_front.draw_rect(head, Color("3fae9c"))
	for k in 7:
		var x := -21.0 + k * 7.0
		_front.draw_line(at + Vector2(x, 2), at + Vector2(x + sin(_time * 30.0 + k) * 2.0, 14), Color("fff1b0"), 4.0, true)


# Büyüteç (gece fener): yeşil çerçeveli cam, aşağıda tahta sap; ipucunun üstünde kalınca çerçevede altın dolum
func _draw_lens() -> void:
	var r := Settings.LENS_RADIUS
	if _dark.visible:
		_draw_lamp(r)
		return
	var handle_dir := Vector2(0.35, 1.0).normalized()
	var a := handle_dir * (r + 4.0)
	var b := handle_dir * (r + 70.0)
	_lens_node.draw_line(a, b, OUT, 30.0, true)
	_lens_node.draw_line(a, b, Color("b0703a"), 20.0, true)
	Cizim.daire(_lens_node, b, 15.0, OUT)
	Cizim.daire(_lens_node, b, 10.0, Color("b0703a"))
	Cizim.daire(_lens_node, Vector2.ZERO, r, Color(0.85, 0.95, 1.0, 0.16))
	_lens_node.draw_arc(Vector2.ZERO, r + 6.0, 0.0, TAU, 48, OUT, 20.0, true)
	_lens_node.draw_arc(Vector2.ZERO, r + 6.0, 0.0, TAU, 48, Color("3fae9c"), 11.0, true)
	_lens_node.draw_arc(Vector2.ZERO, r - 16.0, -2.6, -1.7, 10, Color(1, 1, 1, 0.75), 7.0, true)
	_draw_progress(r + 6.0)


# Fener: ışık halkasının altında el feneri gövdesi (ışık yukarı, halkaya bakar)
func _draw_lamp(r: float) -> void:
	_lens_node.draw_arc(Vector2.ZERO, r * 1.15, 0.0, TAU, 48, Color(1.0, 0.92, 0.55, 0.35), 6.0, true)
	var top := Vector2(0, r * 1.2)
	var body := PackedVector2Array([top + Vector2(-34, 0), top + Vector2(34, 0), top + Vector2(18, 34), top + Vector2(18, 90), top + Vector2(-18, 90), top + Vector2(-18, 34)])
	_lens_node.draw_colored_polygon(body, Color("ffcc4d"))
	var outline := body.duplicate()
	outline.append(body[0])
	_lens_node.draw_polyline(outline, OUT, 5.0, true)
	_lens_node.draw_line(top + Vector2(-30, 4), top + Vector2(30, 4), Color("fff6c8"), 6.0)
	Cizim.daire(_lens_node, top + Vector2(0, 60), 7.0, Color("f05a5a"))
	_draw_progress(r * 1.15)


func _draw_progress(radius: float) -> void:
	var progress := 0.0
	for k in _dwell.size():
		progress = maxf(progress, _dwell[k] / Settings.FIND_TIME)
	if progress > 0.02:
		_lens_node.draw_arc(Vector2.ZERO, radius, -PI / 2.0, -PI / 2.0 + TAU * minf(progress, 1.0), 40, Color("ffcf4d"), 11.0, true)
