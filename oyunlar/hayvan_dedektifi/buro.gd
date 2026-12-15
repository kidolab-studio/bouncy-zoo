extends Node2D
# Dedektif bürosu (Office): solda kapı, duvarda vaka panosu ve pencere, sağda masanın üstünde dedektif baykuş.
# Yeni vakada kapı çalar, eşyasını kaybeden hayvan üzgün yüzle girer; başının üstündeki düşünce balonunda kaybolan
# eşya görünür. Çocuk büyük yazısız "yola çık" düğmesine (büyüteç) dokunur (go_pressed). Vaka yarıdaysa (geri ile
# dönülmüşse) sahibi zaten içeride bekler, düğme vakayı kaldığı yerden açar.
# Üstte gün yıldızları (yildizlar.gd; sağdaki noktalar günün vakaları). Gün sonunda baykuş dans eder (celebrate).
# Duvardaki vaka panosu (pano.gd draw_small): çözülen vakaların fotoğrafları; boşken renkli notlar. Panoya dokununca
# board_pressed (oyun büyük panoyu açar).

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const Clue := preload("res://oyunlar/hayvan_dedektifi/ipucu.gd")
const Animal := preload("res://oyunlar/hayvan_dedektifi/hayvan.gd")
const Stars := preload("res://oyunlar/hayvan_dedektifi/yildizlar.gd")
const TEX_OWL: Texture2D = preload("res://oyunlar/hayvan_dedektifi/gorseller/kart_dedektif.svg")
const OUT := Color("3b2f6b")

signal go_pressed
signal board_pressed

var sounds: Node
var effects: Node2D

var case: Dictionary = {}
var owner_animal: Node2D
var ready_to_go: bool = false
var stars := Stars.new()
## Vaka panosu (oyun verir; pano.gd)
var board: Node2D

var _item_texture: Texture2D

var _owl := Sprite2D.new()
var _view := Rect2(0, 0, 1280, 720)
var _door_open: float = 0.0
var _balloon: float = 0.0              # düşünce balonunun büyüklüğü 0..1
var _press: float = 0.0                # düğmeye basılınca büyüme
var _time: float = 0.0
var _run: int = 0
var _front := Node2D.new()


func _ready() -> void:
	_owl.texture = TEX_OWL
	_owl.scale = Vector2.ONE * Settings.OWL_SIZE / TEX_OWL.get_width()
	_owl.position = Settings.OWL_AT - Vector2(0, Settings.OWL_SIZE * (246.0 - 128.0) / 256.0)
	add_child(_owl)
	_front.z_index = 2
	_front.draw.connect(_draw_front)
	add_child(_front)
	stars.z_index = 3
	add_child(stars)
	stars.setup(Settings.DAYS.size())
	stars.layout(Settings.STARS_CENTER, Settings.STARS_WIDTH)


func layout(view: Rect2) -> void:
	_view = view
	# Gün yıldızları ekranın üstüne yapışır (tablette tasarım alanıyla aşağı kaymaz)
	stars.layout(Vector2(Settings.STARS_CENTER.x, view.position.y + Settings.STARS_CENTER.y), Settings.STARS_WIDTH)
	queue_redraw()


## Vakayı açar. fresh: yeni vaka (kapı çalar, sahibi girer); değilse sahibi içeride bekler
func start(new_case: Dictionary, fresh: bool) -> void:
	stop()
	case = new_case
	_item_texture = Settings.item_texture(case["item"])
	owner_animal = Animal.new()
	owner_animal.setup(Settings.animal(case["owner"]), Settings.OWNER_SIZE)
	owner_animal.sad = true
	add_child(owner_animal)
	move_child(owner_animal, _front.get_index())
	if not fresh:
		owner_animal.position = Settings.OWNER_AT
		_balloon = 1.0
		ready_to_go = true
		return
	var my_run := _run
	owner_animal.position = Vector2(Settings.DOOR_RECT.get_center().x, Settings.OWNER_AT.y)
	owner_animal.modulate.a = 0.0
	_balloon = 0.0
	await get_tree().create_timer(0.35).timeout
	if _run != my_run:
		return
	sounds.play("kapi")
	var door := create_tween()
	door.tween_property(self, "_door_open", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	await door.finished
	if _run != my_run:
		return
	owner_animal.create_tween().tween_property(owner_animal, "modulate:a", 1.0, 0.25)
	await owner_animal.walk_to(Settings.OWNER_AT, Settings.ENTER_TIME).finished
	if _run != my_run:
		return
	create_tween().tween_property(self, "_door_open", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	sounds.set_voice(owner_animal.data)
	sounds.play("ses", 0.92)
	var bubble := create_tween()
	bubble.tween_property(self, "_balloon", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await bubble.finished
	if _run != my_run:
		return
	ready_to_go = true


func stop() -> void:
	_run += 1
	ready_to_go = false
	_door_open = 0.0
	_balloon = 0.0
	if is_instance_valid(owner_animal):
		owner_animal.queue_free()
	owner_animal = null


## Gün sonu ya da final: baykuş zıplayarak dans eder
func celebrate(times: int = 4) -> void:
	var base := _owl.position
	var tween := create_tween()
	for k in times:
		tween.tween_property(_owl, "position", base + Vector2(0, -36), 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(_owl, "rotation", 0.15 * (1.0 if k % 2 == 0 else -1.0), 0.2)
		tween.tween_property(_owl, "position", base, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_owl, "rotation", 0.0, 0.1)


func go_center() -> Vector2:
	var r := Settings.GO_RADIUS
	return Vector2(minf(Settings.GO_BUTTON.x, _view.end.x - EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0) - r), Settings.GO_BUTTON.y)


# --- Dokunma ---

func touch_down(point: Vector2) -> bool:
	if Settings.BOARD_RECT.grow(16.0).has_point(to_local(point)):
		board_pressed.emit()
		return false
	if ready_to_go and to_local(point).distance_to(go_center()) < Settings.GO_RADIUS * 1.15:
		ready_to_go = false
		_press = 1.0
		sounds.play("pop", 1.1)
		var tween := create_tween()
		tween.tween_property(_owl, "scale", _owl.scale * 1.08, 0.12)
		tween.tween_property(_owl, "scale", _owl.scale, 0.18)
		go_pressed.emit()
	return false


func touch_move(_point: Vector2) -> void:
	pass


func touch_up(_point: Vector2) -> void:
	pass


func cancel() -> void:
	pass


## Başlangıç ipucu eli: yola çık düğmesine dokun
func hint() -> Dictionary:
	if not ready_to_go:
		return {}
	return IpucuEli.dokun(to_global(go_center()))


# Baykuş dans ederken nefes sallanması durur
func _owl_busy() -> bool:
	return _owl.position != Settings.OWL_AT - Vector2(0, Settings.OWL_SIZE * (246.0 - 128.0) / 256.0)


# --- Çizim ---

func _process(delta: float) -> void:
	_time += delta
	_press = maxf(_press - delta * 3.0, 0.0)
	if not _owl_busy():
		_owl.rotation = sin(_time * 1.6) * 0.03
	queue_redraw()
	_front.queue_redraw()


func _draw() -> void:
	var v := _view
	var floor_y := Settings.FLOOR_Y
	# Duvar: krem, alt kısmı ahşap lambri
	draw_rect(Rect2(v.position.x, v.position.y, v.size.x, floor_y - v.position.y), Color("fbe9cf"))
	var x := floorf(v.position.x / 80.0) * 80.0
	while x < v.end.x:
		draw_rect(Rect2(x, v.position.y, 40.0, floor_y - v.position.y), Color(1, 1, 1, 0.18))
		x += 80.0
	draw_rect(Rect2(v.position.x, floor_y - 120.0, v.size.x, 120.0), Color("d7a675"))
	draw_rect(Rect2(v.position.x, floor_y - 124.0, v.size.x, 10.0), Color("b9824f"))
	# Zemin: tahta döşeme
	draw_rect(Rect2(v.position.x, floor_y, v.size.x, v.end.y - floor_y), Color("c48a55"))
	var y := floor_y
	var row := 0
	while y < v.end.y:
		draw_line(Vector2(v.position.x, y), Vector2(v.end.x, y), Color("a8703f"), 3.0)
		x = floorf(v.position.x / 160.0) * 160.0 + (80.0 if row % 2 == 1 else 0.0)
		while x < v.end.x:
			draw_line(Vector2(x, y), Vector2(x, y + 44.0), Color("a8703f"), 3.0)
			x += 160.0
		y += 44.0
		row += 1
	draw_rect(Rect2(v.position.x, floor_y, v.size.x, 8.0), Color(0, 0, 0, 0.08))
	_draw_door()
	_draw_board(Settings.BOARD_RECT)
	_draw_window(Rect2(720, 120, 230, 200))
	_draw_desk()


func _draw_door() -> void:
	var r := Settings.DOOR_RECT
	draw_rect(r.grow(14.0), OUT)
	draw_rect(r.grow(9.0), Color("a0663a"))
	draw_rect(r, Color("5a4a7a"))                 # kapı açılınca görünen koridor
	var w := r.size.x * (1.0 - 0.75 * _door_open)
	var leaf := Rect2(r.position, Vector2(w, r.size.y))
	draw_rect(leaf, Color("e08a4f"))
	draw_rect(leaf, OUT, false, 5.0)
	for k in 2:
		var panel := Rect2(leaf.position + Vector2(leaf.size.x * 0.18, 30.0 + k * 160.0), Vector2(leaf.size.x * 0.64, 130.0))
		draw_rect(panel, Color("c8703a"), false, 6.0)
	Cizim.daire(self, leaf.position + Vector2(leaf.size.x * 0.84, r.size.y * 0.55), 10.0, OUT)
	Cizim.daire(self, leaf.position + Vector2(leaf.size.x * 0.84, r.size.y * 0.55), 7.0, Color("ffcc4d"))


# Vaka panosu: mantar pano; çözülen vakaların fotoğrafları (pano.gd), yoksa renkli notlar ve iplerle bağlı raptiyeler
func _draw_board(r: Rect2) -> void:
	draw_rect(r.grow(14.0), OUT)
	draw_rect(r.grow(10.0), Color("a0663a"))
	draw_rect(r, Color("e2b67a"))
	for k in 30:
		var h := absf(sin(k * 12.9898) * 43758.5453)
		h -= floorf(h)
		Cizim.daire(self, r.position + Vector2(fmod(h * 997.0, r.size.x), fmod(h * 613.0, r.size.y)), 3.0, Color("c99a5e"))
	if board != null and board.draw_small(self, r):
		return
	var notes := [[Vector2(30, 26), Color("fff1b0"), -0.08], [Vector2(170, 40), Color("c8f4f0"), 0.06], [Vector2(96, 112), Color("ffd6e8"), 0.04]]
	var pins: Array[Vector2] = []
	for note: Array in notes:
		var at: Vector2 = r.position + note[0]
		var pts := PackedVector2Array()
		for corner: Vector2 in [Vector2(0, 0), Vector2(90, 0), Vector2(90, 70), Vector2(0, 70)]:
			pts.append(at + corner.rotated(note[2]))
		draw_colored_polygon(pts, note[1])
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color(OUT, 0.5), 3.0, true)
		pins.append(at + Vector2(45, 6).rotated(note[2]))
	draw_polyline(PackedVector2Array([pins[0], pins[2], pins[1]]), Color("f05a5a"), 3.0, true)
	for pin in pins:
		Cizim.daire(self, pin, 8.0, OUT)
		Cizim.daire(self, pin, 5.5, Color("f05a5a"))


func _draw_window(r: Rect2) -> void:
	draw_rect(r.grow(14.0), OUT)
	draw_rect(r.grow(10.0), Color("ffffff"))
	draw_rect(r, Color("9fd8ff"))
	Cizim.daire(self, r.position + Vector2(170, 50), 26.0, Color("ffe066"))
	for puff: Array in [[Vector2(60, 70), 22.0], [Vector2(90, 62), 28.0], [Vector2(120, 72), 20.0]]:
		Cizim.daire(self, r.position + puff[0], puff[1], Color.WHITE)
	draw_rect(Rect2(r.position.x, r.end.y - 50.0, r.size.x, 50.0), Color("8fd46a"))
	draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color.WHITE, 8.0)
	draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), Color.WHITE, 8.0)


func _draw_desk() -> void:
	var r := Settings.DESK_RECT
	for lx in [r.position.x + 24.0, r.end.x - 44.0]:
		draw_rect(Rect2(lx - 4.0, r.position.y, 28.0, r.size.y + 4.0), OUT)
		draw_rect(Rect2(lx, r.position.y, 20.0, r.size.y), Color("8a5a36"))
	var top := Rect2(r.position - Vector2(16, 0), Vector2(r.size.x + 32.0, 34.0))
	draw_rect(top.grow(4.0), OUT)
	draw_rect(top, Color("b9824f"))
	draw_rect(Rect2(top.position, Vector2(top.size.x, 8.0)), Color(1, 1, 1, 0.2))
	# Masada defter ve kalemlik
	var book := Rect2(r.position + Vector2(20, -26), Vector2(90, 26))
	draw_rect(book.grow(3.0), OUT)
	draw_rect(book, Color("4f9df0"))
	draw_rect(Rect2(book.position + Vector2(0, 8), Vector2(book.size.x, 6)), Color.WHITE)
	var cup := Rect2(r.end - Vector2(80, r.size.y + 50), Vector2(40, 50))
	draw_rect(cup.grow(3.0), OUT)
	draw_rect(cup, Color("ff8fc0"))
	for k in 3:
		draw_line(cup.position + Vector2(10 + k * 10, 0), cup.position + Vector2(6 + k * 14, -26), [Color("ffcc4d"), Color("5cc24a"), Color("f05a5a")][k], 6.0, true)


# Ön katman: sahibinin düşünce balonu (kaybolan eşya) ve yola çık düğmesi
func _draw_front() -> void:
	if is_instance_valid(owner_animal) and _balloon > 0.01:
		var head := to_local(owner_animal.head_top_global())
		var center := head + Vector2(120, -70)
		var r := 78.0 * _balloon
		for k in 2:
			var dot := head.lerp(center, 0.35 + k * 0.25) + Vector2(10, 18)
			Cizim.daire(_front, dot, (9.0 + k * 6.0) * _balloon + 3.0, OUT)
			Cizim.daire(_front, dot, (9.0 + k * 6.0) * _balloon, Color.WHITE)
		Cizim.daire(_front, center, r + 5.0, OUT)
		Cizim.daire(_front, center, r, Color.WHITE)
		var size := 112.0 * _balloon
		_front.draw_texture_rect(_item_texture, Rect2(center - Vector2(size, size) / 2.0, Vector2(size, size)), false)
	if ready_to_go or _press > 0.0:
		var c := go_center()
		var pulse := 0.5 + 0.5 * sin(_time * 4.0)
		var r := Settings.GO_RADIUS * (1.0 + 0.05 * pulse + 0.12 * _press)
		Cizim.daire(_front, c, r + 14.0 * pulse, Color(1.0, 0.85, 0.3, 0.3 * pulse))
		Cizim.daire(_front, c, r + 6.0, OUT)
		Cizim.daire(_front, c, r, Color("3fae9c"))
		Cizim.daire(_front, c + Vector2(-r * 0.25, -r * 0.3), r * 0.35, Color(1, 1, 1, 0.18))
		Clue.draw_lens_icon(_front, c + Vector2(-r * 0.12, -r * 0.12), r * 0.36, Color.WHITE)
