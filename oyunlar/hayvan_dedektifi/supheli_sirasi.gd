extends Node2D
# Şüpheli sırası (Lineup): şüpheliler önden görünür, yan yana durur. İpucu kartları sırayla gelir (şeritte parlar);
# çocuk ipucuna uyan her hayvana dokunur (PICK), dokunulan öne adım atar. Uyanların hepsi seçilince uymayanlar
# gülümseyip el sallar ve arkadaki banka oturur; sonraki ipucu kalanlar arasında uygulanır. Son ipucundan sonra tek
# hayvan kalır: eşyayı ödünç alan (solved). Uymayana dokunulursa hayvan nazikçe başını sallar (wrong; oyun kartı
# sallar). Dokunulan hayvanın başının üstünde ipucunun hayvandaki karşılığı balonla görünür (ayak izinde tabanının
# izi, tüyde tüyünden tutam, yiyecekte en sevdiği yiyecek, aksesuarda aksesuarı; aksesuar ayrıca parlar).
# Her şüpheli vakadaki aksesuarını takar.
# Arka plan vakanın olay yeri (yerler.gd) ve bank.

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const Clue := preload("res://oyunlar/hayvan_dedektifi/ipucu.gd")
const Case := preload("res://oyunlar/hayvan_dedektifi/vaka.gd")
const Places := preload("res://oyunlar/hayvan_dedektifi/yerler.gd")
const Animal := preload("res://oyunlar/hayvan_dedektifi/hayvan.gd")
const OUT := Color("3b2f6b")

signal clue_done(index: int)
signal wrong(index: int)
signal solved(borrower: String)

var sounds: Node
var effects: Node2D

var case: Dictionary = {}
var clue_index: int = 0
var animals: Dictionary = {}            # hayvan → düğümü
var active: Array[String] = []          # hâlâ sırada duranlar
var chosen: Array[String] = []          # bu ipucu için seçilenler (öne adım attı)
var seated: Array[String] = []          # elenip banka oturanlar

var _home: Dictionary = {}              # hayvan → sıradaki yeri
var _bubbles: Dictionary = {}           # hayvan → balonun kapanacağı an
var _busy: bool = false
var _run: int = 0                      # start / stop değişince eski beklemeler sürmesin
var _view := Rect2(0, 0, 1280, 720)
var _time: float = 0.0
var _bubble_layer := Node2D.new()


func _ready() -> void:
	_bubble_layer.z_index = 5
	_bubble_layer.draw.connect(_draw_bubbles)
	add_child(_bubble_layer)


func layout(view: Rect2) -> void:
	_view = view
	queue_redraw()


func start(new_case: Dictionary) -> void:
	stop()
	case = new_case
	queue_redraw()
	clue_index = 0
	active.assign(case["suspects"])
	chosen.clear()
	seated.clear()
	_bubbles.clear()
	_busy = false
	var spots := Settings.lineup_positions(active.size())
	for k in active.size():
		var id := active[k]
		var animal := Animal.new()
		animal.setup(Settings.animal(id), Settings.LINEUP_SIZE)
		animal.set_accessory(case["accessories"][id])
		animal.position = spots[k]
		animal.z_index = 1
		add_child(animal)
		animals[id] = animal
		_home[id] = spots[k]
		animal.come_out(0.35 + 0.08 * k)


func stop() -> void:
	_run += 1
	for animal: Node2D in animals.values():
		animal.queue_free()
	animals.clear()
	_home.clear()
	_busy = true


func current_clue() -> Dictionary:
	if case.is_empty() or clue_index >= case["clues"].size():
		return {}
	return case["clues"][clue_index]


## Bu ipucuna uyan ama henüz seçilmemiş hayvanlar (ipucu eli ve testler)
func remaining() -> Array[String]:
	var clue := current_clue()
	if clue.is_empty():
		return []
	var out: Array[String] = []
	for id in Case.filter(case, active, clue):
		if not chosen.has(id):
			out.append(id)
	return out


# --- Dokunma ---

func touch_down(point: Vector2) -> bool:
	if _busy or case.is_empty():
		return false
	for id in active:
		if not chosen.has(id) and animals[id].contains(point):
			_pick(id)
			return false
	return false


func touch_move(_point: Vector2) -> void:
	pass


func touch_up(_point: Vector2) -> void:
	pass


func cancel() -> void:
	pass


func _pick(id: String) -> void:
	var animal: Node2D = animals[id]
	var clue := current_clue()
	_bubbles[id] = _time + Settings.TRAIT_BUBBLE_TIME
	if clue["kind"] == "accessory":
		animal.glow_accessory()
	if not Case.matches(case, id, clue):
		animal.shake_head()
		sounds.play("hayir")
		wrong.emit(clue_index)
		return
	chosen.append(id)
	animal.walk_to(_home[id] + Vector2(0, Settings.LINEUP_STEP), 0.3, 1.08)
	sounds.play("adim", randf_range(0.95, 1.1))
	sounds.set_voice(animal.data)
	sounds.play("ses", randf_range(0.98, 1.06))
	effects.sparkle(animal.center_global(), Settings.LINEUP_SIZE)
	if remaining().is_empty():
		_finish_clue()


# Bu ipucunda uyanların hepsi seçildi: uymayanlar el sallayıp banka oturur, seçilenler sıraya döner
func _finish_clue() -> void:
	_busy = true
	var my_run := _run
	await get_tree().create_timer(0.7).timeout
	if _run != my_run:
		return
	var out := active.filter(func(id: String) -> bool: return not chosen.has(id))
	for id: String in out:
		animals[id].wave()
	if not out.is_empty():
		await get_tree().create_timer(0.6).timeout
		if _run != my_run:
			return
	seated.append_array(out)
	var bench := Settings.bench_positions(seated.size())
	for k in seated.size():
		var animal: Node2D = animals[seated[k]]
		animal.z_index = 0
		animal.walk_to(bench[k], 0.7, Settings.BENCH_SCALE)
	# Kalanlar sırada ortaya toplanır (soldan sağa sıraları korunur)
	chosen.sort_custom(func(a: String, b: String) -> bool: return _home[a].x < _home[b].x)
	var spots := Settings.lineup_positions(chosen.size())
	for k in chosen.size():
		_home[chosen[k]] = spots[k]
		animals[chosen[k]].walk_to(spots[k], 0.5, 1.0)
	active.assign(chosen)
	chosen.clear()
	clue_done.emit(clue_index)
	clue_index += 1
	await get_tree().create_timer(0.9).timeout
	if _run != my_run:
		return
	if clue_index >= case["clues"].size():
		# Yakalanan hayvan utanır
		var borrower: Node2D = animals[active[0]]
		borrower.ashamed = true
		sounds.set_voice(borrower.data)
		sounds.play("ses", 0.8)
		solved.emit(active[0])
		return
	_busy = false


## Başlangıç ipucu eli: ipucuna uyan bir hayvana dokun
func hint() -> Dictionary:
	if _busy:
		return {}
	var left := remaining()
	if left.is_empty():
		return {}
	return IpucuEli.dokun(animals[left[0]].center_global())


# --- Çizim ---

func _process(delta: float) -> void:
	_time += delta
	_bubble_layer.queue_redraw()


func _draw() -> void:
	Places.draw_place(self, case.get("place", "park"), _view)
	_draw_bench()


# Uzun tahta bank (elenenler oturur)
func _draw_bench() -> void:
	var y := Settings.BENCH_Y
	var left := 230.0
	var right := 1050.0
	for x in [left + 40.0, right - 40.0]:
		draw_rect(Rect2(x - 10.0, y, 20.0, 70.0), OUT)
		draw_rect(Rect2(x - 6.0, y, 12.0, 66.0), Color("8a5a36"))
	for k in 3:
		var rect := Rect2(left, y - 120.0 + k * 30.0, right - left, 22.0)
		draw_rect(rect.grow(4.0), OUT)
		draw_rect(rect, Color("d99a5b"))
	var seat := Rect2(left - 20.0, y - 14.0, right - left + 40.0, 24.0)
	draw_rect(seat.grow(4.0), OUT)
	draw_rect(seat, Color("e8ad6e"))


# Dokunulan hayvanın başının üstünde, ipucunun hayvandaki karşılığı (ayak izi) beyaz balonda
func _draw_bubbles() -> void:
	var clue := current_clue()
	if clue.is_empty() and not case.is_empty():
		clue = case["clues"][case["clues"].size() - 1]
	for id: String in _bubbles:
		var left: float = _bubbles[id] - _time
		if left <= 0.0 or not animals.has(id):
			continue
		var animal: Node2D = animals[id]
		var alpha := clampf(left / 0.3, 0.0, 1.0)
		var s: float = animal.scale.x
		var head := to_local(animal.head_top_global())
		var center := head + Vector2(0, -62.0 * s)
		var r := 54.0 * s
		Cizim.daire(_bubble_layer, head + Vector2(0, -6.0 * s), 9.0 * s, Color(OUT, alpha))
		Cizim.daire(_bubble_layer, head + Vector2(0, -6.0 * s), 6.0 * s, Color(1, 1, 1, alpha))
		Cizim.daire(_bubble_layer, center, r + 5.0, Color(OUT, alpha))
		var good := Case.matches(case, id, clue)
		Cizim.daire(_bubble_layer, center, r, Color(Color("eaffdf") if good else Color.WHITE, alpha))
		Clue.draw_clue(_bubble_layer, clue["kind"], Case.trait_value(case, id, clue["kind"]), center, r * 1.3, alpha)
