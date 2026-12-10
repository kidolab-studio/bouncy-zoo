// Büyüteç camı: bu malzemeyi taşıyan katmanın çizimi yalnızca camın içinde görünür (gizli ipuçları).
// lens_center ve lens_radius tuval (global) biriminde; kenar yumuşakça söner.
shader_type canvas_item;

uniform vec2 lens_center = vec2(-1000.0, -1000.0);
uniform float lens_radius = 90.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float d = distance(world, lens_center);
	COLOR.a *= 1.0 - smoothstep(lens_radius - 8.0, lens_radius, d);
}
