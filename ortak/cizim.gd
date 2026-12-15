class_name Cizim
extends RefCounted
# Kodla çizim yardımcıları (statik; her script'ten Cizim.daire(self, ...) diye çağrılır).
#
# daire(): CanvasItem.draw_circle yerine kullanılır (draw_circle'ı kullanma). Godot'nun draw_circle'ı daireyi merkezden
# yayılan üçgenlerle çizer; 2D MSAA açıkken (project.godot) ilk ve son üçgenin ek yerinde, merkezden sağ kenara uzanan
# ince bir çizgi görünebilir (daire merkezinin piksel içindeki yerine bağlı; alttaki renk sızar). Bu sürüm aynı 64
# kenarlı daireyi merkez noktası olmadan, bir kez hesaplanıp saklanan üçgenlemeyle çizer, çizgi çıkmaz.
# Yalnızca _draw() içinde çağrılır (draw_set_transform gibi ayarlar geçerlidir).

const SEGMENTS := 64

static var _unit := PackedVector2Array()      # kenar noktaları (yarıçap 1)
static var _indices := PackedInt32Array()


## Dolu daire: ci üzerine, center ortalı, radius yarıçaplı
static func daire(ci: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if _unit.is_empty():
		_prepare()
	var points: PackedVector2Array = Transform2D(0.0, Vector2(radius, radius), 0.0, center) * _unit
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _indices, points, PackedColorArray([color]))


static func _prepare() -> void:
	for k in SEGMENTS:
		_unit.append(Vector2.from_angle(TAU * k / SEGMENTS))
	_indices = Geometry2D.triangulate_polygon(_unit)
