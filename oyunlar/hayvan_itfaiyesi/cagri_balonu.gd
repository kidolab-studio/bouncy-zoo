extends Node2D
# Çağrı balonu (CallBubble): istasyonda alarm çalınca üstte açılan büyük konuşma balonu. Solda yardım isteyen hayvan
# (endişeli ama gülümser), sağda olayın simgesi (ör. ağaçta kedi; iki olaylı çağrıda iki küçük simge). Yanan
# pencerede simgenin altında kat kadar nokta, alet gereken olayda sağ üst köşede aletin rozeti, kavşaklı çağrıda sol
# üst köşede çağıranın evi (tabeladaki renk). Yazı yok. show_call / pop_out; pulse ipucu zıplaması.

const Animal := preload("res://oyunlar/hayvan_itfaiyesi/hayvan.gd")
const Settings := preload("res://oyunlar/hayvan_itfaiyesi/ayarlar.gd")

const OUT := Color("3b2f6b")
const FILL := Color("fffdf6")
const SHADE := Color("e9e3f5")

var size: float = 210.0                 # balonun boyu (yükseklik); genişliği 1.75 katı
var shown: bool = false

var dots: int = 0                       # kat noktaları (0: yok)
var dots_x: float = 0.43                # noktaların ortası (balonun boyunun katı)
var tool: String = ""                   # alet rozeti ("" yok)
var house: Color = Color.TRANSPARENT    # çağıranın evi (saydam: kavşak yok)

var _caller: Animal
var _icons: Array[Sprite2D] = []
var _badge: Sprite2D
var _tween: Tween


## incidents: bir ya da iki olay; floor_dots: pencere olayının katı (0 yok)
func show_call(caller: String, incidents: Array, bubble_size: float, floor_dots: int = 0, tool_id: String = "",
		house_color: Color = Color.TRANSPARENT) -> void:
	size = bubble_size
	dots = floor_dots
	tool = tool_id
	house = house_color
	if _badge == null:
		_badge = Sprite2D.new()
		_badge.z_index = 1
		add_child(_badge)
	_badge.visible = tool != ""
	if tool != "":
		_badge.texture = Settings.texture("alet_" + tool)
		_badge.position = Vector2(size * 0.875 * 0.98, -size * 0.5)
		_badge.scale = Vector2.ONE * size * 0.42 / _badge.texture.get_width()
	if is_instance_valid(_caller):
		_caller.queue_free()
	_caller = Animal.new()
	_caller.setup(Settings.animal(caller), size * 0.78)
	_caller.position = Vector2(-size * 0.42, size * 0.4)
	_caller.worried = true
	add_child(_caller)
	while _icons.size() < 2:
		var icon := Sprite2D.new()
		add_child(icon)
		_icons.append(icon)
	var two := incidents.size() > 1
	for i in 2:
		var icon := _icons[i]
		icon.visible = i < incidents.size()
		if not icon.visible:
			continue
		var x := (0.28 + 0.38 * i) if two else 0.43
		var lift := -size * 0.06 if dots > 0 and incidents[i] == "pencere" else 0.0
		if incidents[i] == "pencere":
			dots_x = x
		icon.texture = Settings.texture("olay_" + String(incidents[i]))
		icon.position = Vector2(size * x, lift)
		icon.scale = Vector2.ONE * size * (0.36 if two else 0.78) / icon.texture.get_width()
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
	if is_instance_valid(_caller):
		_caller.hop()


func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	return _tween


func _draw() -> void:
	var h := size
	var wd := size * 1.75
	var w := maxf(3.0, h * 0.025)
	var rect := Rect2(-wd * 0.5, -h * 0.5, wd, h)
	# Kuyruk (sol alta, alarm lambasına doğru)
	var tail := PackedVector2Array([Vector2(-wd * 0.3, h * 0.42), Vector2(-wd * 0.48, h * 0.72), Vector2(-wd * 0.14, h * 0.45)])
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
	var inner := PackedVector2Array([Vector2(-wd * 0.3 + w, h * 0.42), Vector2(-wd * 0.45, h * 0.66), Vector2(-wd * 0.14 - w, h * 0.45)])
	draw_colored_polygon(inner, FILL)
	draw_rect(Rect2(-wd * 0.3 + w, h * 0.5 - w * 1.2, wd * 0.16 - 2.0 * w, w * 1.2), FILL)
	# Kat noktaları (simgenin altında) ve alet rozetinin zemini
	for k in dots:
		var x := h * dots_x + (k - (dots - 1) * 0.5) * h * 0.11
		Cizim.daire(self, Vector2(x, h * 0.36), h * 0.045, OUT)
		Cizim.daire(self, Vector2(x, h * 0.36), h * 0.032, Color("ffd23f"))
	if tool != "":
		var at := Vector2(wd * 0.49, -h * 0.5)
		Cizim.daire(self, at, h * 0.27, OUT)
		Cizim.daire(self, at, h * 0.27 - w, Color("fff6b0"))
	# Çağıranın evi (kavşak tabelasındaki renk)
	if house.a > 0.0:
		var at := Vector2(-wd * 0.49, -h * 0.5)
		Cizim.daire(self, at, h * 0.25, OUT)
		Cizim.daire(self, at, h * 0.25 - w, Color("e6f6ff"))
		var s := h * 0.26
		var base := at + Vector2(0.0, s * 0.5)
		var body := Rect2(base.x - s * 0.4, base.y - s * 0.62, s * 0.8, s * 0.62)
		draw_rect(body.grow(w * 0.6), OUT)
		draw_rect(body, house)
		var roof := PackedVector2Array([Vector2(base.x - s * 0.55, body.position.y + 1.0), Vector2(base.x, base.y - s * 1.05),
			Vector2(base.x + s * 0.55, body.position.y + 1.0)])
		draw_colored_polygon(roof, house.darkened(0.25))
		roof.append(roof[0])
		draw_polyline(roof, OUT, w * 0.6, true)
		draw_rect(Rect2(base.x - s * 0.1, base.y - s * 0.32, s * 0.2, s * 0.32), OUT)
	# İki olay arasında küçük artı
	if _icons.size() > 1 and _icons[1].visible:
		var plus := Vector2(h * 0.47, 0.0)
		draw_line(plus + Vector2(-h * 0.04, 0.0), plus + Vector2(h * 0.04, 0.0), OUT, w * 1.2, true)
		draw_line(plus + Vector2(0.0, -h * 0.04), plus + Vector2(0.0, h * 0.04), OUT, w * 1.2, true)
	# Ortadaki ok: hayvan → olay
	Cizim.daire(self, Vector2(0.0, 0.0), h * 0.09, SHADE)
	draw_line(Vector2(-h * 0.04, -h * 0.045), Vector2(h * 0.03, 0.0), OUT, w, true)
	draw_line(Vector2(-h * 0.04, h * 0.045), Vector2(h * 0.03, 0.0), OUT, w, true)
