extends Node2D
# Müşterinin başının yanındaki sipariş balonu: istenen ürünün bitmiş hali (urun.gd show_finished: kurabiyenin şekli
# ve sırı, cupcake kreması, pastanın kat sayısı, kreması ve mumları) yuvarlak beyaz balonun içinde durur; balon hazırlık boyunca açık kalır, böylece çocuk siparişi aklında
# tutmak zorunda kalmaz. Yanlış seçimde ve boşta kalınca nabız gibi büyüyüp küçülür (pulse). Kodla çizilir.
# Düğümün konumu kafanın üstü; balon sağ üste doğru açılır.

const Pastry := preload("res://oyunlar/hayvan_pastanesi/urun.gd")
const OUT := Color("3b2f6b")

var size: float = 190.0
var shown: bool = false

var _pastry: Pastry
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
	if _pastry:
		_pastry.queue_free()
	_pastry = Pastry.new()
	add_child(_pastry)
	_pastry.setup(size * 0.62)
	_pastry.show_finished(order)
	_pastry.position = center()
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


## Balonun ortası (yerel)
func center() -> Vector2:
	return Vector2(size * 0.5, -size * 0.55)


func center_global() -> Vector2:
	return to_global(center())


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _pastry:
		_pastry.rotation = sin(_time * 2.5) * 0.05
		_pastry.scale = Vector2.ONE * _bounce
	queue_redraw()


func _draw() -> void:
	var c := center()
	var r := size * 0.5 * _bounce
	# Kafaya doğru kuyruk ve yuvarlak balon
	var tail := PackedVector2Array([Vector2(size * 0.02, -size * 0.02), c + Vector2(-r * 0.55, r * 0.55), c + Vector2(-r * 0.05, r * 0.85)])
	draw_colored_polygon(tail, OUT)
	Cizim.daire(self, c, r + 6.0, OUT)
	var inner := PackedVector2Array([tail[0] + Vector2(6, -6), tail[1] + Vector2(4, -2), tail[2] + Vector2(2, -6)])
	Cizim.daire(self, c, r, Color.WHITE)
	draw_colored_polygon(inner, Color.WHITE)
	Cizim.daire(self, c + Vector2(-r * 0.5, -r * 0.55), r * 0.1, Color("eef4ff"))
