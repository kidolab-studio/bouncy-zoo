extends Node2D
# Müşterinin başının yanındaki arıza balonu: aracın arızalarının simgeleri (gorseller/ariza_<arıza>.svg) beyaz
# balonun içinde yan yana durur; balon tamir boyunca açık kalır, böylece çocuk neyin bozuk olduğunu aklında tutmak
# zorunda kalmaz. Sıradaki arıza tam renkli ve hafifçe sallanır, sırası gelmeyen soluk; biten arızanın üstünde yeşil
# tik. Yanlış seçimde ve boşta kalınca nabız gibi büyüyüp küçülür (pulse). Kodla çizilir. Düğümün konumu kafanın
# üstü; balon sağ üste doğru açılır (iki arızada yatay kapsül).

const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")
const OUT := Color("3b2f6b")
const CHECK := Color("5cc95c")

var size: float = 170.0
var shown: bool = false
var faults: Array[String] = []
## Biten arıza sayısı (baştan)
var done: int = 0

var _icons: Array[Texture2D] = []
var _tween: Tween
var _pulse: Tween
var _time: float = 0.0
var _bounce: float = 1.0


func _ready() -> void:
	scale = Vector2.ZERO
	visible = false


func show_order(order: Dictionary, head_top: Vector2, bubble_size: float) -> void:
	size = bubble_size
	position = head_top
	faults.assign(order["faults"])
	done = 0
	_icons.clear()
	for fault in faults:
		_icons.append(Settings.texture("ariza_" + fault))
	shown = true
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func hide_bubble() -> void:
	if not shown:
		return
	shown = false
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(hide)


## Bir arıza bitti: tiki çıkar, balon zıplar
func set_done(count: int) -> void:
	done = count
	pulse()


## Dikkat çek: balon iki kez büyüyüp küçülür
func pulse() -> void:
	if not shown:
		return
	if _pulse:
		_pulse.kill()
	_pulse = create_tween()
	for k in 2:
		_pulse.tween_property(self, "_bounce", 1.15, 0.14).set_trans(Tween.TRANS_SINE)
		_pulse.tween_property(self, "_bounce", 1.0, 0.18).set_trans(Tween.TRANS_SINE)


## Balonun ortası (yerel): tek arızada daire, ikide yatay kapsül
func center() -> Vector2:
	return Vector2(size * (0.5 + 0.38 * (faults.size() - 1)), -size * 0.55)


func center_global() -> Vector2:
	return to_global(center())


## Balonun kapladığı alan (ekranda; testler)
func rect_global() -> Rect2:
	var half := Vector2(size * (0.5 + 0.38 * (faults.size() - 1)), size * 0.5) + Vector2.ONE * 6.0
	return Rect2(to_global(center() - half), half * 2.0 * global_scale.x)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var c := center()
	var r := size * 0.5 * _bounce
	var half := size * 0.38 * (faults.size() - 1) * _bounce
	# Kafaya doğru kuyruk ve balon (yatay kapsül: iki daire + dikdörtgen)
	var tail := PackedVector2Array([Vector2(size * 0.02, -size * 0.02), c + Vector2(-half - r * 0.55, r * 0.55), c + Vector2(-half - r * 0.05, r * 0.85)])
	draw_colored_polygon(tail, OUT)
	for side in [-1.0, 1.0]:
		Cizim.daire(self, c + Vector2(side * half, 0.0), r + 6.0, OUT)
	draw_rect(Rect2(c.x - half, c.y - r - 6.0, half * 2.0, (r + 6.0) * 2.0), OUT)
	for side in [-1.0, 1.0]:
		Cizim.daire(self, c + Vector2(side * half, 0.0), r, Color.WHITE)
	draw_rect(Rect2(c.x - half, c.y - r, half * 2.0, r * 2.0), Color.WHITE)
	var inner := PackedVector2Array([tail[0] + Vector2(6, -6), tail[1] + Vector2(4, -2), tail[2] + Vector2(2, -6)])
	draw_colored_polygon(inner, Color.WHITE)
	Cizim.daire(self, c + Vector2(-half - r * 0.5, -r * 0.55), r * 0.1, Color("eef4ff"))
	# Arıza simgeleri: sıradaki sallanır, bitenlerde tik
	for i in _icons.size():
		var at := c + Vector2((i - (_icons.size() - 1) / 2.0) * size * 0.76 * _bounce, 0.0)
		var icon := size * 0.74 * _bounce
		var current := i == done
		var tilt := sin(_time * 4.0) * 0.08 if current else 0.0
		draw_set_transform(at, tilt, Vector2.ONE)
		var tint := Color.WHITE if i >= done else Color(1, 1, 1, 0.45)
		if i > done:
			tint = Color(1, 1, 1, 0.6)
		draw_texture_rect(_icons[i], Rect2(-Vector2.ONE * icon / 2.0, Vector2.ONE * icon), false, tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if i < done:
			_draw_check(at + Vector2(icon * 0.28, icon * 0.26), icon * 0.22)


func _draw_check(at: Vector2, r: float) -> void:
	Cizim.daire(self, at, r + 4.0, OUT)
	Cizim.daire(self, at, r, CHECK)
	var points := PackedVector2Array([at + Vector2(-r * 0.5, 0.0), at + Vector2(-r * 0.12, r * 0.42), at + Vector2(r * 0.52, -r * 0.4)])
	draw_polyline(points, Color.WHITE, r * 0.3, true)
