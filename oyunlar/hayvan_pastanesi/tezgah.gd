extends Node2D
# Tezgah: ekranın altında boydan boya; üstte yukarıdan görünen açık tahta tezgah yüzeyi, ön kenarında kalın pervaz,
# altında pembe dilimli ön panel (ekranın sonuna kadar). Ürünün altında yuvarlak köşeli tahta kesme tahtası.
# Müşteri bunun arkasında durur (alt yarısı tezgahın arkasında kalır). Kodla çizilir.

const OUT := Color("3b2f6b")
const TOP := Color("f7d9a8")
const TOP_LIGHT := Color("fde9c8")
const EDGE := Color("e3b877")
const FRONT := Color("ff9fc0")
const FRONT_DARK := Color("f07aa5")
const BOARD := Color("e8b57a")
const BOARD_DARK := Color("c98b4e")

var screen := Vector2(1280, 720)
var counter_y: float = 530.0
var depth: float = 150.0
var board_center := Vector2(580, 560)
var board_size := Vector2(300, 240)


## counter_y: tezgahın arka kenarı; product_at / product: ürünün ortası ve boyu (kesme tahtası onun altında)
func layout(screen_size: Vector2, counter: float, product_at: Vector2, product: float) -> void:
	screen = screen_size
	counter_y = counter
	depth = product * 0.55
	board_center = product_at + Vector2(0.0, product * 0.06)
	board_size = Vector2(product * 1.2, product * 0.82)
	queue_redraw()


func _draw() -> void:
	var front_y := counter_y + depth
	# Üst yüzey ve tahta damarları
	draw_rect(Rect2(0, counter_y, screen.x, depth), TOP)
	draw_line(Vector2(0, counter_y), Vector2(screen.x, counter_y), OUT, 5.0)
	var k := 0
	var y := counter_y + depth * 0.25
	while y < front_y - 8.0:
		var offset := 90.0 * k
		var x := fmod(screen.x / 2.0 + offset, 260.0) - 260.0
		while x < screen.x:
			draw_line(Vector2(x, y), Vector2(x + 150.0, y), TOP_LIGHT, 5.0)
			x += 260.0
		y += depth * 0.25
		k += 1
	# Ön pervaz
	draw_rect(Rect2(0, front_y, screen.x, 26.0), EDGE)
	draw_line(Vector2(0, front_y), Vector2(screen.x, front_y), OUT, 5.0)
	draw_line(Vector2(0, front_y + 26.0), Vector2(screen.x, front_y + 26.0), OUT, 5.0)
	draw_line(Vector2(0, front_y + 7.0), Vector2(screen.x, front_y + 7.0), Color(1, 1, 1, 0.5), 4.0)
	# Ön panel: pembe, dikey dilimler, ekranın sonuna kadar
	var panel_y := front_y + 26.0
	if panel_y < screen.y:
		draw_rect(Rect2(0, panel_y, screen.x, screen.y - panel_y), FRONT)
		var w := 110.0
		var px := fmod(screen.x / 2.0, w) - w
		while px < screen.x:
			_rounded(Rect2(px + 10.0, panel_y + 14.0, w - 20.0, maxf(screen.y - panel_y - 4.0, 8.0) + 30.0), FRONT_DARK, 18, Color(OUT, 0.25), 3)
			px += w
	_draw_board()


func _draw_board() -> void:
	var r := Rect2(board_center - board_size / 2.0, board_size)
	_rounded(Rect2(r.position + Vector2(0, 12), r.size), BOARD_DARK, int(board_size.y * 0.3), OUT, 5)
	_rounded(r, BOARD, int(board_size.y * 0.3), OUT, 5)
	for i in 3:
		var yy := r.position.y + r.size.y * (0.3 + 0.2 * i)
		draw_line(Vector2(r.position.x + r.size.x * 0.18, yy), Vector2(r.end.x - r.size.x * (0.3 - 0.06 * i), yy), Color(BOARD_DARK, 0.5), 4.0)
	Cizim.daire(self, Vector2(r.end.x - board_size.y * 0.16, r.get_center().y), board_size.y * 0.06, Color(OUT, 0.5))


func _rounded(rect: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	draw_style_box(box, rect)
