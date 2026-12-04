extends Node2D
# Sürüklenen alet ya da çıkartma (GarageTool; Hayvan Pastanesi alet.gd'nin uyarlaması). Raftan (raf.gd) tutulunca
# rafın yerinden büyüyerek parmağa gelir, parmakla birlikte gezer; bırakılınca küçülerek rafa uçar. Düğümün konumu
# parmağın ucu; aletin uç noktası (tip, ayarlar.gd TOOLS) parmağın lift kadar üstünde durur, böylece parmak aracı
# örtmez. Etkiyi oyun tip_global() noktasında hesaplar.
# Sünger ve bez hareket yönüne yatar, hortum ağzı aşağı bakacak biçimde hafifçe eğilir, pompa aşağı yukarı
# sürülürken sallanır, çekiç vurunca savrulur (hit); çıkartma ve far stick_to ile araca oturup kaybolur (yerinde
# aracın kendi çizimi kalır).

const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")

var id: String = ""
var kind: int = Settings.Kind.SCRUB
var width: float = 170.0              # aletin ekrandaki genişliği
var lift: float = 60.0                # uç noktasının parmaktan yüksekliği
var active: bool = false

var _sprite: Sprite2D
var _target: Vector2
var _velocity: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _tween: Tween
var _on_returned: Callable          # rafa dönüş bitince (yarıda kesilirse hemen) çağrılır
var _kick: float = 0.0              # çekiç vuruşunda kısa savrulma
## Anahtarın dönüşü (TURN; oyun bijonu çevirirken verir) / kabın eğimi (POUR; dökerken)
var twist: float = 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	add_child(_sprite)
	visible = false


## Alet ve boyu: base 1 birimin piksel boyu (genişlik TOOLS "width" oranıyla)
func set_tool(tool_id: String, base: float) -> void:
	id = tool_id
	var info := Settings.tool_info(id)
	kind = info["kind"]
	width = base * float(info["width"])
	lift = lift_for(base) if kind != Settings.Kind.STICK else lift_for(base) * 0.6
	var texture := Settings.texture(id)
	_sprite.texture = texture
	_sprite.scale = Vector2.ONE * width / texture.get_width()
	_sprite.rotation = 0.0
	twist = 0.0
	# Görselin uç noktası parmağın lift kadar üstünde
	var tip: Vector2 = info["tip"]
	_sprite.offset = texture.get_size() * (Vector2(0.5, 0.5) - tip)
	_sprite.position = Vector2(0.0, -lift)


## Uç noktasının parmaktan yüksekliği (birime göre; ipucu eli de kullanır)
static func lift_for(base: float) -> float:
	return clampf(base * 0.2, 44.0, 64.0)


## Çekiç vurdu: baş kısa süre aşağı savrulur
func hit() -> void:
	_kick = 0.5


## Aletin etki ettiği nokta (ekranda)
func tip_global() -> Vector2:
	return global_position + Vector2(0.0, -lift) * global_scale.y


# Raftan tutuldu: alet raftaki yerinden (görünen ortası slot'ta, genişliği icon_width) parmağa doğru büyür
func begin(point: Vector2, slot: Vector2, icon_width: float) -> void:
	_finish_return()
	active = true
	visible = true
	modulate.a = 1.0
	var s := icon_width / width
	scale = Vector2.ONE * s
	position = slot - visual_center() * s
	_target = point
	_velocity = Vector2.ZERO
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func move(point: Vector2) -> void:
	_target = point


# Bırakıldı: küçülerek raftaki yerine uçar, varınca gizlenir ve done çağrılır
func return_to(slot: Vector2, icon_width: float, done: Callable) -> void:
	if not active:
		return
	active = false
	_on_returned = done
	var s := icon_width / width
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position", slot - visual_center() * s, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_property(self, "scale", Vector2.ONE * s, 0.28).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_sprite, "rotation", 0.0, 0.2)
	_tween.tween_callback(_finish_return)


# Yapıştı (çıkartma): uç noktası hedefe kayar, hafifçe bastırılır, kaybolur; sonra done
func stick_to(point: Vector2, done: Callable) -> void:
	if not active:
		return
	active = false
	_on_returned = done
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position", point + Vector2(0.0, lift), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_sprite, "rotation", 0.0, 0.12)
	_tween.tween_property(self, "scale", Vector2(1.1, 0.9), 0.07)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.08)
	_tween.tween_property(self, "modulate:a", 0.0, 0.12)
	_tween.tween_callback(_finish_return)


func _finish_return() -> void:
	if not active:
		hide()
	if _on_returned.is_valid():
		var done := _on_returned
		_on_returned = Callable()
		done.call()


# Görselin ortası (düğüm biriminde)
func visual_center() -> Vector2:
	return _sprite.position + _sprite.offset * _sprite.scale.x


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	var previous := position
	position = position.lerp(_target, 1.0 - exp(-28.0 * delta))
	_velocity = _velocity.lerp((position - previous) / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	var k := 1.0 - exp(-10.0 * delta)
	match kind:
		Settings.Kind.SCRUB:
			_sprite.rotation = clampf(_velocity.x / 3000.0, -0.35, 0.35)
		Settings.Kind.SPRAY:
			# Ağız hafifçe aşağı bakar, hareketle titrer
			_sprite.rotation = lerpf(_sprite.rotation, -0.35 + clampf(_velocity.x / 6000.0, -0.12, 0.12), k)
		Settings.Kind.PUMP:
			_sprite.rotation = lerpf(_sprite.rotation, clampf(_velocity.y / 9000.0, -0.12, 0.12), k)
		Settings.Kind.TAP:
			_kick = move_toward(_kick, 0.0, delta * 3.0)
			_sprite.rotation = -_kick
		Settings.Kind.TURN:
			_sprite.rotation = twist
		Settings.Kind.POUR:
			_sprite.rotation = lerpf(_sprite.rotation, twist, k)
		_:
			_sprite.rotation = lerpf(_sprite.rotation, sin(_time * 3.0) * 0.04, k)
