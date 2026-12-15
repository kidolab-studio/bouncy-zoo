extends Node2D
# Bir dalın temel sınıfı (Event): her dal (okculuk.gd, cuval.gd, yuzme.gd, basket.gd, bisiklet.gd, kayak.gd; ileride
# bayrak koşusu) bunu extends eder. Düğüm tasarım alanının sol üstündedir; arka planı ekranın tamamını kaplar.
# Katmanlar (arkadan öne): gökyüzü (_draw; dal _draw_sky'ı değiştirebilir), tribün (tribun.gd), zemin (_draw_ground),
# sporcu (athlete), ön katman (_draw_front; su gibi sporcunun önünde kalan şeyler), gösterge (_draw_hud).
# Akış: oyun start(sporcu, forma, düzey) çağırır (sporcu ve tribün kurulur, dal _begin ile başlar); dokunmayı oyun okuyup
# touch_down / touch_move / touch_up ile iletir (tek parmak); dal bitince finished(sonuç) yayar: {"value": rekor değeri
# (oran ya da sayı; büyük olan iyi), "great": kutlama büyük mü, "rank": madalyanın sırası 1-4}. Her karede _tick(delta) çağrılır.
# hint(): başlangıç ipucu eli için (oyunun _ipucu'su çağırır; IpucuEli sözlüğü ya da {}).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Hesap := preload("res://oyunlar/spor_senligi/hesap.gd")
const Animal := preload("res://oyunlar/spor_senligi/hayvan.gd")
const Stands := preload("res://oyunlar/spor_senligi/tribun.gd")
const OUT := Color("3b2f6b")
const SKY_TOP := Color("9fd8ff")
const SKY_BOTTOM := Color("dff3ff")
const GRASS := Color("8fd66a")
const GRASS_DARK := Color("6cbf4c")
const TRACK := Color("e8735a")
const TRACK_DARK := Color("c45a44")
const LINE := Color(1, 1, 1, 0.85)
const GOLD := Color("ffcc33")

signal finished(result: Dictionary)

var sounds: Node                       # sesler.gd (oyun verir)
var effects: Node2D                    # efektler.gd (oyun verir; ekran biriminde çizer)
var athlete_id: String = "kedi"
var kit: Dictionary = {}               # sporcunun forması (forma.gd)
var record: float = -1.0               # kayıtlı rekor (yoksa -1; oyun start'tan önce verir)
var level: int = 0                     # zorluk düzeyi (0 kolay, 1 orta, 2 zor; ayarlar.gd LEVEL_*)
var screen := Rect2(0, 0, 1280, 720)   # ekranın tamamı (yerel birimde)
var side_pad := Vector2(40, 40)        # sol ve sağ kenar payı (çentik; oyun layout'tan önce verir)
var athlete: Animal

var _stands: Stands
var _ground: Node2D
var _front: Node2D
var _hud: Node2D
var _time: float = 0.0
var _run_id: int = 0                   # dal yeniden başlayınca / kesilince eski beklemeler dursun


func _ready() -> void:
	_stands = Stands.new()
	add_child(_stands)
	_ground = Node2D.new()
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)
	_hud = Node2D.new()
	_hud.draw.connect(_draw_hud)
	add_child(_hud)


## Dal başlar: sporcu formasıyla kurulur, tribün dolar, düdük çalar; gerisi dalın _begin'inde
func start(animal_id: String, athlete_kit: Dictionary, difficulty: int = 0) -> void:
	athlete_id = animal_id
	level = clampi(difficulty, 0, Settings.LEVEL_BEAT_TIME.size() - 1)
	kit = athlete_kit
	_run_id += 1
	if athlete:
		athlete.queue_free()
	athlete = Animal.new()
	add_child(athlete)
	move_child(athlete, _front.get_index())
	athlete.setup(Settings.animal(animal_id), Settings.ATHLETE_SIZE)
	athlete.set_kit(athlete_kit)
	athlete.stepped.connect(_on_step)
	_stands.visible = true
	_stands.setup(Settings.spectators(animal_id, _reserved_ids()), _stand_gaps())
	_stands.support(animal_id, athlete_kit)
	_begin()
	if _whistle_at_start():
		sounds.play("duduk")


## Ekran değişti: screen_local ekranın tamamı yerel birimde
func layout(screen_local: Rect2) -> void:
	screen = screen_local
	_stands.layout(screen_local)
	queue_redraw()
	_ground.queue_redraw()


## Parmak dokundu; dal kullandıysa true
func touch_down(_point: Vector2) -> bool:
	return false


func touch_move(_point: Vector2) -> void:
	pass


func touch_up(_point: Vector2) -> void:
	pass


## Parmak sistemce bırakıldı (uygulama arka planda, odak kayboldu)
func cancel() -> void:
	pass


## Dal ortada kesildi (geri): bekleyen işler dursun
func stop() -> void:
	_run_id += 1


func hint() -> Dictionary:
	return {}


# --- Dalların dolduracağı yerler ---

func _begin() -> void:
	pass


## Tribüne oturmayacak hayvanlar (yarışta rakipler)
func _reserved_ids() -> Array[String]:
	return []


## Dal başlarken düdük çalsın mı (yarışta düdük yeşil ışıkta çalar)
func _whistle_at_start() -> bool:
	return true


## Tribünde boş kalacak yerler (x; ör. potanın arkası)
func _stand_gaps() -> Array[float]:
	return []


func _tick(_delta: float) -> void:
	pass


func _on_step() -> void:
	pass


func _draw_ground() -> void:
	pass


func _draw_front() -> void:
	pass


func _draw_hud() -> void:
	pass


# --- Yardımcılar ---

func _process(delta: float) -> void:
	_time += delta
	_tick(delta)
	_ground.queue_redraw()
	_front.queue_redraw()
	_hud.queue_redraw()


## t saniye bekler; dal bu arada kesildiyse / yeniden başladıysa false
func _wait(t: float) -> bool:
	var my_run := _run_id
	await get_tree().create_timer(t).timeout
	return my_run == _run_id


## Yerel noktayı efektlerin (ve ipucu elinin) birimine çevirir: oyunun kökü ekranı kaplar, ikisi aynıdır
func to_screen(point: Vector2) -> Vector2:
	return effects.to_local(to_global(point))


## Dal bitti: sporcu sevinir, tribün dans eder; kısa bir süre sonra finished (rank: madalyanın sırası, 1 altın .. 4 katılım)
func _finish(value: float, great: bool, rank: int = 1) -> void:
	athlete.cheer()
	_stands.cheer(true)
	sounds.play("alkis")
	effects.stars(to_screen(athlete.position + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.6)), 160.0)
	if not await _wait(Settings.LANDED_TIME):
		return
	finished.emit({"value": value, "great": great, "rank": rank})


func _draw() -> void:
	_draw_sky(SKY_TOP, SKY_BOTTOM)


## Gökyüzü ekranın üstünden tribüne kadar, üç bulut
func _draw_sky(top_color: Color, bottom_color: Color) -> void:
	var top := screen.position.y
	var bands := 8
	for i in bands:
		var y0 := lerpf(top, Settings.STAND_TOP, float(i) / bands)
		var y1 := lerpf(top, Settings.STAND_TOP, float(i + 1) / bands)
		draw_rect(Rect2(screen.position.x, y0, screen.size.x, y1 - y0 + 1.0), top_color.lerp(bottom_color, float(i) / (bands - 1)))
	for c in [Vector3(200, 110, 1.0), Vector3(760, 70, 0.8), Vector3(1110, 140, 1.1)]:
		for p in [Vector3(-40, 8, 30), Vector3(0, -6, 40), Vector3(42, 8, 30), Vector3(0, 14, 34)]:
			Cizim.daire(self, Vector2(c.x, c.y) + Vector2(p.x, p.y) * c.z, p.z * c.z, Color(1, 1, 1, 0.9))


## Çimen (tribünün altından ekranın sonuna) ve pist (ekranın solundan track_end'e); pistin üstü ve altı döner
func _draw_track(track_end: float) -> Vector2:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var stand_bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	var top := Settings.GROUND_Y - 34.0
	var bottom := Settings.GROUND_Y + 44.0
	_ground.draw_rect(Rect2(left, stand_bottom, right - left, screen.end.y - stand_bottom + 10.0), GRASS)
	_ground.draw_rect(Rect2(left, bottom + 30.0, right - left, screen.end.y - bottom), GRASS_DARK)
	var end := minf(track_end, right)
	_ground.draw_rect(Rect2(left, top, end - left, bottom - top), TRACK)
	_ground.draw_rect(Rect2(left, bottom - 10.0, end - left, 10.0), TRACK_DARK)
	for y in [top + 4.0, bottom - 14.0]:
		_ground.draw_line(Vector2(left, y), Vector2(end, y), LINE, 4.0)
	return Vector2(top, bottom)


## Bayrak (big: rekor bayrağı, uzun direk ve yıldız)
static func draw_flag(ci: CanvasItem, foot: Vector2, color: Color, big: bool) -> void:
	var h := 110.0 if big else 64.0
	var top := foot + Vector2(0.0, -h)
	ci.draw_line(foot, top, OUT, 5.0 if big else 4.0)
	var w := 52.0 if big else 36.0
	var flag := PackedVector2Array([top, top + Vector2(w, w * 0.32), top + Vector2(0.0, w * 0.64)])
	ci.draw_colored_polygon(flag, color)
	flag.append(flag[0])
	ci.draw_polyline(flag, OUT, 3.0)
	if big:
		ci.draw_colored_polygon(star(top + Vector2(w * 0.36, w * 0.32), 9.0), Color.WHITE)


static func star(c: Vector2, r: float, inner: float = 0.45) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 10:
		out.append(c + Vector2.from_angle(-PI / 2.0 + PI * k / 5.0) * (r if k % 2 == 0 else r * inner))
	return out


## Üstte ortada sıra noktaları: filled[i] true ise dolu (renkli), false ise soluk; current nabız gibi atar;
## record_at'taki noktanın üstünde küçük altın rekor bayrağı (yoksa -1)
func _draw_dots(count: int, filled: Array, color: Color, current: int, record_at: int = -1) -> void:
	var gap := minf(64.0, 760.0 / maxf(1.0, count))
	var r := minf(22.0, gap * 0.36)
	for i in count:
		var c := Vector2(640.0 + (i - (count - 1) / 2.0) * gap, 70.0)
		Cizim.daire(_hud, c, r, Color(1, 1, 1, 0.7))
		if i < filled.size():
			Cizim.daire(_hud, c, r * 0.78, color if filled[i] else Color(OUT, 0.25))
		elif i == current:
			Cizim.daire(_hud, c, r * 0.4 + 3.0 * sin(_time * 5.0), Color(OUT, 0.5))
		_hud.draw_arc(c, r, 0.0, TAU, 32, OUT, 3.0)
		if i == record_at:
			var foot := c + Vector2(r * 0.8, -r * 0.6)
			_hud.draw_line(foot, foot + Vector2(0, -26), OUT, 3.0)
			_hud.draw_colored_polygon(PackedVector2Array([foot + Vector2(0, -26), foot + Vector2(18, -20), foot + Vector2(0, -14)]), GOLD)
