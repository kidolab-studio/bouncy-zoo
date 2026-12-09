extends Node2D
# Görev balonu (MissionBubble): limanda canlı sudan başını çıkarınca üstte açılan konuşma balonu (Hayvan İtfaiyesi
# cagri_balonu.gd uyarlaması). Solda görevi veren canlı, ortada ok, sağda görevin simgesi (ör. ağa dolanmış
# kaplumbağa); simgenin altında sayı kadar nokta (düğüm sayısı). Kaybolan yavru görevinde simge yerine yavru (canlının
# küçüğü) ve üstünde kalp: anne yavrusunu arıyor. Kuyruk sağ alta, canlıya doğru. Yazı yok.
# show_mission / pop_out; pulse ipucu zıplaması.

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")

const OUT := Color("3b2f6b")
const FILL := Color("fffdf6")
const SHADE := Color("e9e3f5")

var size: float = 200.0                 # balonun boyu (yükseklik); genişliği 1.75 katı
var shown: bool = false
var dots: int = 0
var heart: bool = false                 # simgenin üstünde kalp (yavru görevi)

var _creature: Sprite2D
var _icon: Sprite2D
var _tween: Tween


func show_mission(creature: String, mission: String, bubble_size: float, count: int = 0) -> void:
	size = bubble_size
	dots = count
	if _creature == null:
		_creature = Sprite2D.new()
		add_child(_creature)
		_icon = Sprite2D.new()
		add_child(_icon)
	_creature.texture = Settings.texture("canli_" + creature)
	_creature.scale = Vector2.ONE * size * 0.72 / _creature.texture.get_width()
	_creature.position = Vector2(-size * 0.43, 0.0)
	heart = mission == "yavru"
	if heart:
		_icon.texture = Settings.texture("canli_" + creature)
		_icon.scale = Vector2.ONE * size * 0.42 / _icon.texture.get_width()
		_icon.position = Vector2(size * 0.43, size * 0.12)
	else:
		_icon.texture = Settings.texture("gorev_" + mission)
		_icon.scale = Vector2.ONE * size * 0.68 / _icon.texture.get_width()
		_icon.position = Vector2(size * 0.43, -size * 0.06 if dots > 0 else 0.0)
	shown = true
	visible = true
	scale = Vector2.ZERO
	_new_tween().tween_property(self, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func pop_out() -> void:
	if not shown:
		return
	shown = false
	_new_tween().tween_property(self, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)


func pulse() -> void:
	if not shown:
		return
	_new_tween().tween_property(self, "scale", Vector2.ONE * 1.1, 0.15).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Balonun kapladığı yer (yerel; kuyruk hariç)
func body_rect() -> Rect2:
	return Rect2(-size * 0.875, -size * 0.5, size * 1.75, size)


func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	return _tween


func _draw() -> void:
	var h := size
	var wd := size * 1.75
	var w := maxf(3.0, h * 0.025)
	var rect := body_rect()
	# Kuyruk (sağ alta, sudaki canlıya doğru)
	var tail := PackedVector2Array([Vector2(wd * 0.3, h * 0.42), Vector2(wd * 0.5, h * 0.74), Vector2(wd * 0.14, h * 0.45)])
	draw_colored_polygon(tail, OUT)
	var style := StyleBoxFlat.new()
	style.bg_color = FILL
	style.set_corner_radius_all(int(h * 0.3))
	style.border_color = OUT
	style.set_border_width_all(int(w))
	style.anti_aliasing = true
	style.shadow_color = Color(0.23, 0.18, 0.42, 0.15)
	style.shadow_size = int(h * 0.04)
	style.shadow_offset = Vector2(0.0, h * 0.03)
	draw_style_box(style, rect)
	var inner := PackedVector2Array([Vector2(wd * 0.3 - w, h * 0.42), Vector2(wd * 0.47, h * 0.68), Vector2(wd * 0.14 + w, h * 0.45)])
	draw_colored_polygon(inner, FILL)
	draw_rect(Rect2(wd * 0.14 + w, h * 0.5 - w * 1.2, wd * 0.16 - 2.0 * w, w * 1.2), FILL)
	# Kalp (yavrunun üstünde)
	if heart:
		var c := Vector2(h * 0.43, -h * 0.2)
		var r := h * 0.075
		var pts := PackedVector2Array()
		for k in 33:
			var t := TAU * k / 32.0
			pts.append(c + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * r / 16.0)
		draw_colored_polygon(pts, OUT)
		var fill := PackedVector2Array()
		for p in pts:
			fill.append(c + (p - c) * 0.8)
		draw_colored_polygon(fill, Color("ff6f8a"))
	# Sayı noktaları (simgenin altında)
	for k in dots:
		var x := h * 0.43 + (k - (dots - 1) * 0.5) * h * 0.12
		draw_circle(Vector2(x, h * 0.36), h * 0.048, OUT)
		draw_circle(Vector2(x, h * 0.36), h * 0.034, Color("ff8fa3"))
	# Ortadaki ok: canlı → görev
	draw_circle(Vector2.ZERO, h * 0.09, SHADE)
	draw_line(Vector2(-h * 0.04, -h * 0.045), Vector2(h * 0.03, 0.0), OUT, w, true)
	draw_line(Vector2(-h * 0.04, h * 0.045), Vector2(h * 0.03, 0.0), OUT, w, true)
