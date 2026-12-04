extends Node2D
# Hayvan Kuaförü efektleri (Tamirhane efektler.gd uyarlaması): kalpler, ışıltı, yıldız patlaması, konfeti, final, su
# damlaları, şampuan köpüğü, fön havası, boya sisi; kesilen saç parçası (hair_piece) yere düşer. Hepsi tek seferlik;
# bitince kendini siler.

const TEX_HEART: Texture2D = preload("res://oyunlar/hayvan_kuaforu/gorseller/kalp.svg")
const TEX_STAR: Texture2D = preload("res://oyunlar/hayvan_kuaforu/gorseller/yildiz.svg")
const TEX_SPARKLE: Texture2D = preload("res://oyunlar/hayvan_kuaforu/gorseller/isilti.svg")
const RAINBOW := [Color("ff5a6e"), Color("ff9f40"), Color("ffd23f"), Color("5cc95c"), Color("4fa8ff"), Color("a66bff")]

var _rainbow := Gradient.new()
var _shrink := Curve.new()
var _confetti_texture: Texture2D
var _dot_texture: Texture2D           # 16 px yumuşak beyaz daire (su, köpük, hava, duman)


func _ready() -> void:
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in RAINBOW.size():
		offsets.append(float(i) / RAINBOW.size())
		colors.append(RAINBOW[i])
	_rainbow.offsets = offsets
	_rainbow.colors = colors
	_rainbow.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	_shrink.add_point(Vector2(0.0, 1.0))
	_shrink.add_point(Vector2(1.0, 0.2))
	var image := Image.create(14, 22, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	for corner in [Vector2i(0, 0), Vector2i(13, 0), Vector2i(0, 21), Vector2i(13, 21)]:
		image.set_pixelv(corner, Color(1, 1, 1, 0))
	_confetti_texture = ImageTexture.create_from_image(image)
	var dot := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 8.0
			dot.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 3.0, 0.0, 1.0)))
	_dot_texture = ImageTexture.create_from_image(dot)


func _emitter(texture: Texture2D, amount: int, lifetime: float, pos: Vector2) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.texture = texture
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.position = pos
	particles.finished.connect(particles.queue_free)
	add_child(particles)
	return particles


func _fade(color: Color = Color.WHITE) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	gradient.colors = PackedColorArray([color, color, Color(color, 0.0)])
	return gradient


# İyileşen hastanın başından yukarı süzülen küçük kalpler
func hearts(pos: Vector2, size: float, amount: int = 7) -> void:
	var hearts_fx := _emitter(TEX_HEART, amount, 1.6, pos)
	hearts_fx.explosiveness = 0.7
	hearts_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	hearts_fx.emission_sphere_radius = size * 0.18
	hearts_fx.direction = Vector2(0, -1)
	hearts_fx.spread = 40.0
	hearts_fx.gravity = Vector2(0, -60)
	hearts_fx.initial_velocity_min = size * 0.4
	hearts_fx.initial_velocity_max = size * 0.8
	hearts_fx.damping_min = 10.0
	hearts_fx.damping_max = 30.0
	hearts_fx.angle_min = -20.0
	hearts_fx.angle_max = 20.0
	hearts_fx.scale_amount_min = size * 0.12 / TEX_HEART.get_width()
	hearts_fx.scale_amount_max = size * 0.2 / TEX_HEART.get_width()
	hearts_fx.color_ramp = _fade()
	hearts_fx.emitting = true


# Bir nokta bitince küçük ışıltı
func sparkle(pos: Vector2, size: float) -> void:
	var glints := _emitter(TEX_SPARKLE, 8, 0.6, pos)
	glints.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	glints.emission_sphere_radius = size * 0.3
	glints.spread = 180.0
	glints.gravity = Vector2.ZERO
	glints.initial_velocity_min = 20.0
	glints.initial_velocity_max = 70.0
	glints.scale_amount_min = size * 0.1 / TEX_SPARKLE.get_width()
	glints.scale_amount_max = size * 0.22 / TEX_SPARKLE.get_width()
	glints.scale_amount_curve = _shrink
	glints.color_ramp = _fade()
	glints.emitting = true


func stars(pos: Vector2, size: float) -> void:
	var burst := _emitter(TEX_STAR, 12, 0.8, pos)
	burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = size * 0.2
	burst.spread = 180.0
	burst.gravity = Vector2(0, 250)
	burst.initial_velocity_min = size * 1.4
	burst.initial_velocity_max = size * 2.4
	burst.damping_min = size * 1.5
	burst.damping_max = size * 2.5
	burst.angular_velocity_min = -300.0
	burst.angular_velocity_max = 300.0
	burst.scale_amount_min = size * 0.16 / TEX_STAR.get_width()
	burst.scale_amount_max = size * 0.28 / TEX_STAR.get_width()
	burst.scale_amount_curve = _shrink
	burst.color_ramp = _fade()
	burst.emitting = true


# Bölüm sonu: ekranın üstünden yağan konfeti
func confetti(amount: int) -> void:
	var screen := get_viewport_rect().size
	var rain := _emitter(_confetti_texture, amount, 3.2, Vector2(screen.x / 2.0, -40.0))
	rain.explosiveness = 0.75
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(screen.x / 2.0, 20.0)
	rain.direction = Vector2(0, 1)
	rain.spread = 25.0
	rain.gravity = Vector2(0, 260)
	rain.initial_velocity_min = 120.0
	rain.initial_velocity_max = 300.0
	rain.angular_velocity_min = -360.0
	rain.angular_velocity_max = 360.0
	rain.angle_max = 360.0
	rain.scale_amount_min = 0.8
	rain.scale_amount_max = 1.3
	rain.color_initial_ramp = _rainbow
	rain.emitting = true


# Son bölüm: bol konfeti, alt köşelerden konfeti topları, sırayla yıldız patlamaları ve uçuşan kalpler
func finale(size: float) -> void:
	confetti(180)
	var screen := get_viewport_rect().size
	for left in [true, false]:
		var cannon := _emitter(_confetti_texture, 70, 3.0, Vector2(0.0 if left else screen.x, screen.y + 20.0))
		cannon.direction = Vector2(0.45 if left else -0.45, -1.0)
		cannon.spread = 18.0
		cannon.gravity = Vector2(0, 700)
		cannon.initial_velocity_min = screen.y * 0.9
		cannon.initial_velocity_max = screen.y * 1.35
		cannon.damping_min = 40.0
		cannon.damping_max = 90.0
		cannon.angular_velocity_min = -540.0
		cannon.angular_velocity_max = 540.0
		cannon.angle_max = 360.0
		cannon.scale_amount_min = 0.8
		cannon.scale_amount_max = 1.4
		cannon.color_initial_ramp = _rainbow
		cannon.emitting = true
	var tween := create_tween()
	for k in 6:
		var point := Vector2(randf_range(0.15, 0.85) * screen.x, randf_range(0.25, 0.65) * screen.y)
		tween.tween_callback(stars.bind(point, size))
		tween.tween_callback(hearts.bind(point, size, 5))
		tween.tween_interval(0.4)


# Su: hortumun ağzından aşağı fışkıran mavi damlalar (direction: püskürtme yönü)
func water(pos: Vector2, size: float, direction: Vector2, amount: int = 5) -> void:
	var drops := _emitter(_dot_texture, amount, 0.45, pos)
	drops.explosiveness = 0.6
	drops.direction = direction
	drops.spread = 14.0
	drops.gravity = Vector2(0, 900)
	drops.initial_velocity_min = size * 2.2
	drops.initial_velocity_max = size * 3.2
	drops.scale_amount_min = size * 0.05 / 16.0
	drops.scale_amount_max = size * 0.09 / 16.0
	drops.color_ramp = _fade(Color("7cc8ff"))
	drops.emitting = true


# Boya spreyi: ağızdan çıkan renkli sis
func paint(pos: Vector2, size: float, color: Color) -> void:
	var mist := _emitter(_dot_texture, 6, 0.4, pos)
	mist.explosiveness = 0.5
	mist.direction = Vector2(-0.6, 0.8)
	mist.spread = 22.0
	mist.gravity = Vector2(0, 200)
	mist.initial_velocity_min = size * 0.9
	mist.initial_velocity_max = size * 1.6
	mist.scale_amount_min = size * 0.06 / 16.0
	mist.scale_amount_max = size * 0.12 / 16.0
	mist.color_ramp = _fade(Color(color, 0.85))
	mist.emitting = true


# Sabun köpüğü: süngerin altından yukarı süzülüp sönen küçük beyaz baloncuklar
func bubbles(pos: Vector2, size: float, amount: int = 3) -> void:
	var foam := _emitter(_dot_texture, amount, 0.9, pos)
	foam.explosiveness = 0.5
	foam.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	foam.emission_sphere_radius = size * 0.08
	foam.direction = Vector2.UP
	foam.spread = 60.0
	foam.gravity = Vector2(0, -60)
	foam.initial_velocity_min = size * 0.2
	foam.initial_velocity_max = size * 0.5
	foam.scale_amount_min = size * 0.05 / 16.0
	foam.scale_amount_max = size * 0.11 / 16.0
	foam.color_ramp = _fade(Color(1, 1, 1, 0.95))
	foam.emitting = true


# Pompanın havası: lastiğin yanından çıkan hafif beyaz puflar
func air(pos: Vector2, size: float) -> void:
	var puff := _emitter(_dot_texture, 6, 0.4, pos)
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = size * 0.05
	puff.spread = 180.0
	puff.gravity = Vector2.ZERO
	puff.initial_velocity_min = size * 0.4
	puff.initial_velocity_max = size * 0.8
	puff.damping_min = size
	puff.damping_max = size * 2.0
	puff.scale_amount_min = size * 0.06 / 16.0
	puff.scale_amount_max = size * 0.12 / 16.0
	puff.scale_amount_curve = _shrink
	puff.color_ramp = _fade(Color(0.92, 0.97, 1.0, 0.8))
	puff.emitting = true


## Kesilen saç parçası (points: ekrandaki çizgi, ucundan köküne): kalın yuvarlak uçlu çizgi olarak sallanıp yere düşer,
## söner
func hair_piece(points: PackedVector2Array, width: float, color: Color, floor_y: float) -> void:
	if points.size() < 2:
		return
	var center := Vector2.ZERO
	for p in points:
		center += p
	center /= points.size()
	var piece := Node2D.new()
	piece.position = center
	add_child(piece)
	for k in 2:
		var line := Line2D.new()
		for p in points:
			line.add_point(p - center)
		line.width = width + (5.0 if k == 0 else 0.0)
		line.default_color = Color("3b2f6b") if k == 0 else color
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.antialiased = true
		piece.add_child(line)
	var fall := maxf(floor_y - center.y, 40.0)
	var time := clampf(sqrt(fall / 900.0) * 1.4, 0.5, 1.2)
	var side := randf_range(-1.0, 1.0)
	var tween := piece.create_tween()
	tween.tween_property(piece, "position", center + Vector2(side * 60.0, fall), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(piece, "rotation", side * 1.4, time)
	tween.tween_property(piece, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tween.tween_callback(piece.queue_free)
