extends Node2D
# Loş derinlik (Darkness): karanlık mağara görevinde derin suyu koyu laciverte boyayan örtü (dünyada; tam karanlık
# değil, arkası hep biraz görünür). top'tan aşağı yavaşça koyulaşır, full'da en koyu. Fener ışığı (beam: başlangıç,
# yön, boy, yarım açı) ve denizaltının çevresindeki küçük ışık halesi örtüyü deler. strength: 0 yok .. 1 tam.
# Çizimi gölgelendirici yapar (düğüm dünyanın başında; köşe koordinatları dünya koordinatıdır).

const SHADER := """
shader_type canvas_item;
uniform vec4 dark : source_color = vec4(0.05, 0.07, 0.2, 0.82);
uniform float strength = 1.0;
uniform float top = 0.0;
uniform float full = 1.0;
uniform vec2 origin = vec2(0.0);
uniform vec2 dir = vec2(1.0, 0.0);
uniform float beam_len = 600.0;
uniform float half_angle = 0.34;
uniform float beam_on = 0.0;
uniform vec2 halo = vec2(0.0);
uniform float halo_r = 200.0;
varying vec2 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	float depth = clamp((world.y - top) / max(1.0, full - top), 0.0, 1.0);
	vec2 v = world - origin;
	float dist = length(v);
	float ang = acos(clamp(dot(v / max(dist, 0.001), dir), -1.0, 1.0));
	float cone = (1.0 - smoothstep(half_angle * 0.75, half_angle, ang)) * (1.0 - smoothstep(beam_len * 0.75, beam_len, dist));
	float ring = 1.0 - smoothstep(halo_r * 0.4, halo_r, distance(world, halo));
	float light = max(cone * beam_on, ring * 0.7);
	COLOR = vec4(dark.rgb, dark.a * strength * depth * (1.0 - light));
}
"""

var strength: float = 0.0:
	set(value):
		strength = value
		visible = value > 0.001
		_material.set_shader_parameter("strength", value)

var _material := ShaderMaterial.new()
var _rect := Rect2()


func _init() -> void:
	var shader := Shader.new()
	shader.code = SHADER
	_material.shader = shader
	material = _material
	visible = false


## Örtünün kapladığı yer (dünyada), koyulaşmanın başladığı ve tamamlandığı derinlik
func setup(rect: Rect2, top: float, full: float) -> void:
	_rect = rect
	_material.set_shader_parameter("top", top)
	_material.set_shader_parameter("full", full)
	queue_redraw()


## Fener ışığı (dünyada): başlangıç, birim yön, açık mı
func beam(origin: Vector2, dir: Vector2, on: bool) -> void:
	_material.set_shader_parameter("origin", origin)
	_material.set_shader_parameter("dir", dir)
	_material.set_shader_parameter("beam_on", 1.0 if on else 0.0)


## Denizaltının çevresindeki hale (dünyada)
func halo(center: Vector2, radius: float) -> void:
	_material.set_shader_parameter("halo", center)
	_material.set_shader_parameter("halo_r", radius)


func set_beam_shape(length: float, half_angle: float) -> void:
	_material.set_shader_parameter("beam_len", length)
	_material.set_shader_parameter("half_angle", half_angle)


func _draw() -> void:
	draw_rect(_rect, Color.WHITE)
