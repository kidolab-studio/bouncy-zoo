// Gece sahnesinin loşluğu: bu katmanın çizimi el fenerinin halkasında ve çadırdaki fenerin çevresinde saydamlaşır
// (kenarı yumuşak). Konumlar ve yarıçaplar tuval (global) biriminde.
shader_type canvas_item;

uniform vec2 light_center = vec2(-1000.0, -1000.0);
uniform float light_radius = 110.0;
uniform vec2 lamp_center = vec2(-1000.0, -1000.0);
uniform float lamp_radius = 70.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float d = distance(world, light_center);
	float lamp = distance(world, lamp_center);
	COLOR.a *= min(smoothstep(light_radius * 0.75, light_radius * 1.15, d), smoothstep(lamp_radius * 0.5, lamp_radius * 1.3, lamp));
}
