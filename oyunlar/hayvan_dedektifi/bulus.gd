extends Node2D
# Buluş (Reveal): solda eşyasını kaybeden sahibi (üzgün), sağda eşyayı ödünç alan. Ödünç alan zıplar, eşyayı
# arkasından çıkarır ve onunla oynar (masum neden: eşya elinde sallanır). Sonra eşya parlar; çocuk eşyayı sahibine
# sürükler (RETURN). Sahibine yakın bırakılırsa sahibi eşyayı alır ve sevinir, ikisi birlikte dans eder (returned);
# uzağa bırakılırsa eşya ödünç alanın eline döner. Arka plan vakanın olay yeri (yerler.gd).

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const Places := preload("res://oyunlar/hayvan_dedektifi/yerler.gd")
const Animal := preload("res://oyunlar/hayvan_dedektifi/hayvan.gd")

signal returned

var sounds: Node
var effects: Node2D

var case: Dictionary = {}
var owner_animal: Node2D
var borrower_animal: Node2D
var item: Node2D
var given: bool = false

var _ready_to_give: bool = false
var _dragging: bool = false
var _view := Rect2(0, 0, 1280, 720)
var _time: float = 0.0
var _run: int = 0
var _glow := Node2D.new()


func _ready() -> void:
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


func layout(view: Rect2) -> void:
	_view = view
	queue_redraw()


func start(new_case: Dictionary) -> void:
	stop()
	case = new_case
	queue_redraw()
	given = false
	owner_animal = _make_animal(case["owner"], Settings.REVEAL_OWNER)
	owner_animal.sad = true
	borrower_animal = _make_animal(case["borrower"], Settings.REVEAL_BORROWER)
	borrower_animal.set_accessory(case["accessories"][case["borrower"]])
	item = Node2D.new()
	var sprite := Sprite2D.new()
	sprite.texture = Settings.item_texture(case["item"])
	sprite.scale = Vector2.ONE * Settings.ITEM_SIZE / sprite.texture.get_width()
	item.add_child(sprite)
	item.scale = Vector2.ZERO
	borrower_animal.hold(item)
	var my_run := _run
	await get_tree().create_timer(0.6).timeout
	if _run != my_run:
		return
	# Ödünç alan eşyayı arkasından çıkarır ve onunla oynar
	borrower_animal.cheer()
	sounds.play("pop")
	var tween := item.create_tween()
	tween.tween_property(item, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 3:
		tween.tween_property(item, "position:y", item.position.y - 40.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(item, "rotation", 0.25 * (1.0 if k % 2 == 0 else -1.0), 0.18)
		tween.tween_property(item, "position:y", item.position.y, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(item, "rotation", 0.0, 0.15)
	await tween.finished
	if _run != my_run:
		return
	_ready_to_give = true
	owner_animal.watch(item.global_position)


func stop() -> void:
	_run += 1
	_ready_to_give = false
	_dragging = false
	for node in [owner_animal, borrower_animal]:
		if is_instance_valid(node):
			node.queue_free()
	if is_instance_valid(item):
		item.queue_free()
	owner_animal = null
	borrower_animal = null
	item = null


func _make_animal(id: String, at: Vector2) -> Node2D:
	var animal := Animal.new()
	animal.setup(Settings.animal(id), Settings.REVEAL_SIZE)
	animal.position = at
	add_child(animal)
	animal.come_out(0.4)
	return animal


# --- Dokunma ---

func touch_down(point: Vector2) -> bool:
	if not _ready_to_give or given or point.distance_to(item.global_position) > Settings.GRAB_RADIUS:
		return false
	_dragging = true
	var at := item.global_position
	item.get_parent().remove_child(item)
	add_child(item)
	item.z_index = 3
	item.global_position = at
	item.create_tween().tween_property(item, "scale", Vector2.ONE * 1.15, 0.12)
	sounds.play("pop", 1.2)
	touch_move(point)
	return true


func touch_move(point: Vector2) -> void:
	if not _dragging:
		return
	item.position = to_local(point) - Vector2(0, Settings.DRAG_LIFT)
	owner_animal.watch(item.global_position)
	borrower_animal.watch(item.global_position)


func touch_up(_point: Vector2) -> void:
	if not _dragging:
		return
	_dragging = false
	if item.global_position.distance_to(owner_animal.chest_global()) < Settings.RETURN_REACH:
		_give()
	else:
		_back_to_borrower()


func cancel() -> void:
	if _dragging:
		_dragging = false
		_back_to_borrower()


# Eşya sahibine geçer: sahibi sevinir, ikisi dans eder
func _give() -> void:
	given = true
	_ready_to_give = false
	item.scale = Vector2.ONE
	owner_animal.hold(item)
	owner_animal.set_happy()
	owner_animal.unwatch()
	borrower_animal.unwatch()
	owner_animal.dance(0.0, 4)
	borrower_animal.dance(0.15, 4)
	sounds.play("temiz")
	sounds.set_voice(owner_animal.data)
	sounds.play("ses")
	effects.hearts(owner_animal.center_global(), Settings.REVEAL_SIZE, 9)
	effects.hearts(borrower_animal.center_global(), Settings.REVEAL_SIZE, 6)
	effects.stars(owner_animal.chest_global(), Settings.REVEAL_SIZE * 0.6)
	returned.emit()


func _back_to_borrower() -> void:
	var target: Vector2 = borrower_animal.chest_global()
	var tween := item.create_tween()
	tween.tween_property(item, "global_position", target, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(item, "scale", Vector2.ONE, 0.3)
	tween.tween_callback(func() -> void:
		if is_instance_valid(borrower_animal) and not given:
			borrower_animal.hold(item))
	owner_animal.unwatch()


## Başlangıç ipucu eli: eşyayı sahibine sürükle
func hint() -> Dictionary:
	if not _ready_to_give or given or _dragging:
		return {}
	return IpucuEli.surukle(item.global_position, owner_animal.chest_global())


# --- Çizim ---

func _process(delta: float) -> void:
	_time += delta
	_glow.queue_redraw()


func _draw() -> void:
	Places.draw_place(self, case.get("place", "park"), _view)


# Verilmeyi bekleyen eşyanın çevresinde nabız gibi atan altın halka
func _draw_glow() -> void:
	if not _ready_to_give or given or _dragging or not is_instance_valid(item):
		return
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	var at := to_local(item.global_position)
	_glow.draw_circle(at, Settings.ITEM_SIZE * (0.62 + 0.08 * pulse), Color(1.0, 0.85, 0.3, 0.25 + 0.2 * pulse))
