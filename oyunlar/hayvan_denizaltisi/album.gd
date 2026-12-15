extends Node2D
# Keşif albümü (Album): limanda sağ altta fotoğraf makinesi biçimli albüm düğmesi (yeni fotoğraf varsa nabız gibi
# atan pembe nokta). Açıkken ekran kararır, ortada kâğıt sayfa: 12 deniz canlısının fotoğraf çerçevesi (6 x 2;
# ayarlar.gd ALBUM sırası). Fotoğrafı çekilmemiş canlı soluk gölge. Çekilmiş fotoğrafa dokununca canlı zıplar
# (photo_tapped: oyun sesini çalar). Sayfanın dışına dokununca kapanır. Dokunmayı oyun yönetir: press / release.
# Fotoğraflar photos sözlüğünde (<canlı>: true; oyun kaydeder).

signal photo_tapped(id: String)

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")
const OUT := Color("3b2f6b")
const PAPER := Color("fff8e8")
const PAPER_EDGE := Color("f0dfb8")
const PHOTO_BG := Color("cdeefa")
const NEW := Color("ff5c8a")
const COLUMNS := 6

var shown: bool = false
var show_button: bool = false:
	set(value):
		show_button = value
		queue_redraw()
var has_new: bool = false
var photos: Dictionary = {}
var button_center := Vector2(1180, 630)
var button_radius: float = 56.0

var _screen := Vector2(1280, 720)
var _panel: Rect2
var _sprites: Array[Sprite2D] = []
var _press_point: Vector2
var _pressing: bool = false
var _time: float = 0.0
var _button_pop: float = 0.0


func _ready() -> void:
	for id in Settings.ALBUM:
		var sprite := Sprite2D.new()
		sprite.texture = Settings.texture("canli_" + id)
		sprite.visible = false
		add_child(sprite)
		_sprites.append(sprite)


func layout(screen: Vector2, area: Rect2, button: Vector2, radius: float) -> void:
	_screen = screen
	button_center = button
	button_radius = radius
	var size := Vector2(minf(area.size.x - 120.0, 1060.0), minf(area.size.y - 110.0, 560.0))
	_panel = Rect2(area.get_center() - size * 0.5, size)
	if shown:
		_place()
	queue_redraw()


func button_contains(point: Vector2) -> bool:
	return show_button and not shown and point.distance_to(button_center) <= button_radius * 1.15


## Fotoğraf eklenir; yeniyse true (düğmede nokta)
func add(id: String) -> bool:
	if photos.has(id):
		return false
	photos[id] = true
	has_new = true
	_button_pop = 1.0
	queue_redraw()
	return true


func open() -> void:
	shown = true
	has_new = false
	_place()
	for i in _sprites.size():
		var tween := _sprites[i].create_tween()
		var base := _sprites[i].scale
		_sprites[i].scale = Vector2.ZERO
		tween.tween_interval(i * 0.03)
		tween.tween_property(_sprites[i], "scale", base, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func close() -> void:
	shown = false
	_pressing = false
	for sprite in _sprites:
		sprite.visible = false
	queue_redraw()


func press(point: Vector2) -> void:
	_press_point = point
	_pressing = true


## Bırakınca: sayfanın dışıysa kapanır (true döner), çekilmiş fotoğrafsa canlı zıplar
func release(point: Vector2) -> bool:
	if not _pressing:
		return false
	_pressing = false
	if point.distance_to(_press_point) > 40.0:
		return false
	if not _panel.has_point(point):
		close()
		return true
	for i in Settings.ALBUM.size():
		var id: String = Settings.ALBUM[i]
		if photos.has(id) and _cell(i).has_point(point):
			_hop(i)
			photo_tapped.emit(id)
	return false


## i. çerçevenin ortası (ekranda)
func cell_center(i: int) -> Vector2:
	return _cell(i).get_center()


func _cell(i: int) -> Rect2:
	var rows := ceili(Settings.ALBUM.size() / float(COLUMNS))
	var inner := _panel.grow(-36.0)
	var w := inner.size.x / COLUMNS
	var h := inner.size.y / rows
	return Rect2(inner.position + Vector2((i % COLUMNS) * w, (i / COLUMNS) * h), Vector2(w, h)).grow(-10.0)


func _place() -> void:
	for i in _sprites.size():
		var cell := _cell(i)
		var sprite := _sprites[i]
		sprite.visible = true
		sprite.position = cell.get_center()
		sprite.scale = Vector2.ONE * minf(cell.size.x * 0.86, cell.size.y * 1.1) / sprite.texture.get_width()
		sprite.modulate = Color.WHITE if photos.has(Settings.ALBUM[i]) else Color(0.25, 0.22, 0.45, 0.28)


func _hop(i: int) -> void:
	var sprite := _sprites[i]
	var base := Vector2.ONE * minf(_cell(i).size.x * 0.86, _cell(i).size.y * 1.1) / sprite.texture.get_width()
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "scale", base * 1.2, 0.12).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(sprite, "rotation", 0.15, 0.12)
	tween.tween_property(sprite, "scale", base, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "rotation", 0.0, 0.3)


func _process(delta: float) -> void:
	_time += delta
	_button_pop = maxf(0.0, _button_pop - delta * 1.5)
	if show_button or shown:
		queue_redraw()


func _draw() -> void:
	if shown:
		draw_rect(Rect2(Vector2(-20.0, -20.0), _screen + Vector2(40.0, 40.0)), Color(0.1, 0.08, 0.25, 0.6))
		_rounded(_panel.grow(6.0), PAPER_EDGE, 34, OUT, 6)
		_rounded(_panel, PAPER, 30, Color.TRANSPARENT, 0)
		for i in Settings.ALBUM.size():
			var cell := _cell(i)
			var done := photos.has(Settings.ALBUM[i])
			_rounded(cell, Color.WHITE if done else Color(1, 1, 1, 0.5), 16, OUT if done else Color(OUT, 0.3), 4)
			_rounded(cell.grow(-9.0), PHOTO_BG if done else Color(PHOTO_BG, 0.35), 10, Color.TRANSPARENT, 0)
	elif show_button:
		# Fotoğraf makinesi biçimli düğme
		var c := button_center
		var r := button_radius * (1.0 + 0.12 * _button_pop)
		Cizim.daire(self, c + Vector2(0, 5), r, Color(0, 0, 0, 0.18))
		Cizim.daire(self, c, r, OUT)
		Cizim.daire(self, c, r - 5.0, Color.WHITE)
		var body := Rect2(c + Vector2(-r * 0.55, -r * 0.3), Vector2(r * 1.1, r * 0.72))
		_rounded(Rect2(c + Vector2(-r * 0.22, -r * 0.44), Vector2(r * 0.44, r * 0.2)), Color("8a6cf0"), 4, OUT, 3)
		_rounded(body, Color("8a6cf0"), 10, OUT, 4)
		Cizim.daire(self, c + Vector2(0.0, r * 0.06), r * 0.26, OUT)
		Cizim.daire(self, c + Vector2(0.0, r * 0.06), r * 0.19, Color("cdeefa"))
		Cizim.daire(self, c + Vector2(-r * 0.06, 0.0), r * 0.06, Color.WHITE)
		Cizim.daire(self, c + Vector2(r * 0.38, -r * 0.18), r * 0.06, Color("ffd23f"))
		if has_new:
			var p := c + Vector2(r * 0.7, -r * 0.7)
			Cizim.daire(self, p, 13.0 + sin(_time * 6.0) * 2.5, OUT)
			Cizim.daire(self, p, 10.0 + sin(_time * 6.0) * 2.5, NEW)


func _rounded(rect: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	if border_width > 0:
		style.border_color = border
		style.set_border_width_all(border_width)
	draw_style_box(style, rect)
