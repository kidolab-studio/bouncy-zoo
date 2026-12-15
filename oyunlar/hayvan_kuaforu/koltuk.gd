extends Node2D
# Kuaför koltuğu (kodla çizilir): yerde yuvarlak ayak, krom direk, mor oturak ve arkalık; ayağın solunda pedal.
# Müşteri gelince koltuk aşağıdadır; çocuk pedala bastıkça (press) koltuk kademe kademe yükselir (lift 0..1). Pedal,
# kullanılacağı adımda sarı halkayla parlar (active). Düğümün konumu ayağın yere değdiği orta nokta; müşteri
# seat_global() noktasına oturur (oyun yerleştirir).

const OUT := Color("3b2f6b")
const SEAT := Color("a070f0")
const SEAT_DARK := Color("7448c8")
const SEAT_LIGHT := Color("dcc8ff")
const CHROME := Color("d3e2f2")
const CHROME_DARK := Color("8ea8cc")
const GLOW := Color("ffd23f")

## Müşterinin boyu (koltuk buna göre çizilir), oturağın tam yukarıdayken yerden yüksekliği, aşağıdayken farkı
var size: float = 380.0
var seat_height: float = 160.0
var drop: float = 60.0
## 0: aşağıda, 1: yukarıda
var lift: float = 1.0:
	set(value):
		lift = value
		queue_redraw()
var active: bool = false

var _time: float = 0.0
var _press: float = 0.0


func layout(floor_point: Vector2, customer_size: float, seat_y: float, lift_px: float) -> void:
	position = floor_point
	size = customer_size
	seat_height = floor_point.y - seat_y
	drop = lift_px
	queue_redraw()


## Müşterinin oturduğu nokta (ekranda; ayaklarının yeri)
func seat_global() -> Vector2:
	return to_global(Vector2(0.0, -seat_height + drop * (1.0 - lift)))


func pedal_global() -> Vector2:
	return to_global(_pedal())


func _pedal() -> Vector2:
	return Vector2(-size * 0.3, -size * 0.05)


## Pedala dokunuldu mu (cömert; dokunma alanı en az ~120 px)
func pedal_contains(point: Vector2) -> bool:
	return point.distance_to(pedal_global()) <= maxf(size * 0.17, 64.0)


## Pedal basıldı (kısa çökme)
func press() -> void:
	_press = 1.0


func _process(delta: float) -> void:
	_time += delta
	_press = move_toward(_press, 0.0, delta * 4.0)
	queue_redraw()


func _draw() -> void:
	var s := size
	var seat_y := -seat_height + drop * (1.0 - lift)
	# Ayak: yerde yuvarlak taban ve gölge
	draw_set_transform(Vector2(0, -s * 0.02), 0.0, Vector2(1.0, 0.28))
	Cizim.daire(self, Vector2(0, s * 0.03), s * 0.3, Color(OUT, 0.15))
	Cizim.daire(self, Vector2.ZERO, s * 0.26 + 5.0, OUT)
	Cizim.daire(self, Vector2.ZERO, s * 0.26, CHROME_DARK)
	Cizim.daire(self, Vector2(0, -s * 0.04), s * 0.22, CHROME)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Direk
	var pole := Rect2(-s * 0.035, seat_y, s * 0.07, -seat_y - s * 0.03)
	draw_rect(pole.grow(5.0), OUT)
	draw_rect(pole, CHROME)
	draw_rect(Rect2(pole.position.x + s * 0.012, pole.position.y, s * 0.015, pole.size.y), Color(1, 1, 1, 0.7))
	# Arkalık (müşterinin arkasında kalır)
	var back := Rect2(-s * 0.25, seat_y - s * 0.4, s * 0.5, s * 0.42)
	_round_rect(back.grow(5.0), s * 0.12, OUT)
	_round_rect(back, s * 0.11, SEAT)
	_round_rect(Rect2(back.position + Vector2(s * 0.05, s * 0.04), Vector2(back.size.x - s * 0.1, back.size.y * 0.5)), s * 0.07, SEAT_LIGHT.lerp(SEAT, 0.5))
	# Oturak
	var cushion := Rect2(-s * 0.33, seat_y - s * 0.02, s * 0.66, s * 0.1)
	_round_rect(cushion.grow(5.0), s * 0.05, OUT)
	_round_rect(cushion, s * 0.045, SEAT_DARK)
	_round_rect(Rect2(cushion.position, Vector2(cushion.size.x, cushion.size.y * 0.5)), s * 0.04, SEAT)
	_draw_pedal()


func _draw_pedal() -> void:
	var at := _pedal()
	var s := size
	if active:
		Cizim.daire(self, at, s * 0.13 + 4.0 * sin(_time * 5.0), Color(GLOW, 0.4))
	var press := _press * s * 0.02
	# Kol: ayağa bağlı, ucu yassı basamak
	draw_line(Vector2(-s * 0.05, -s * 0.03), at + Vector2(s * 0.04, press), OUT, 14.0, true)
	draw_line(Vector2(-s * 0.05, -s * 0.03), at + Vector2(s * 0.04, press), CHROME_DARK, 6.0, true)
	var step := Rect2(at + Vector2(-s * 0.07, -s * 0.025 + press), Vector2(s * 0.14, s * 0.05))
	_round_rect(step.grow(4.0), s * 0.02, OUT)
	_round_rect(step, s * 0.018, GLOW if active else CHROME)
	draw_line(step.position + Vector2(s * 0.02, s * 0.015), step.position + Vector2(s * 0.12, s * 0.015), Color(1, 1, 1, 0.7), 3.0, true)


func _round_rect(rect: Rect2, radius: float, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(radius))
	style.anti_aliasing = true
	draw_style_box(style, rect)
