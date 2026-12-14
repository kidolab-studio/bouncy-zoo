shader_type canvas_item;
// Deniz dibinin süsleri (dip.gd): dibi sabit, ucu akıntıda salınan bitkiler; denizaltı yanından geçince ondan öteye
// eğilirler. pale: solgunluk (deniz temizlenince 0 olur), fog: uzaktakilerin su rengine karışması.
uniform float sway = 0.05;          // ucun salınımı (görsel genişliğinin oranı)
uniform float push = 0.0;           // denizaltıdan kaçma (görsel genişliğinin oranı)
uniform vec2 sub = vec2(-9999.0);   // denizaltının yeri (ekranda)
uniform float sub_radius = 260.0;
uniform float pale = 0.0;
uniform vec4 fog : source_color = vec4(0.0);
varying flat vec2 bend;             // x: evre, y: denizaltının itişi
varying vec4 tint;

void vertex() {
	vec2 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float flip = MODEL_MATRIX[0][0] < 0.0 ? -1.0 : 1.0;
	float away = origin.x - sub.x;
	float near = 1.0 - smoothstep(sub_radius * 0.35, sub_radius, length(vec2(away, (origin.y - 90.0 - sub.y) * 0.8)));
	bend = vec2(origin.x * 0.021, near * push * (away < 0.0 ? -1.0 : 1.0) * flip);
	tint = COLOR;
}

void fragment() {
	float h = 1.0 - UV.y;
	float shift = (sin(TIME * 1.3 + bend.x + h * 2.6) * sway + bend.y) * h * h;
	vec2 uv = vec2(UV.x - shift, UV.y);
	vec4 c = texture(TEXTURE, uv) * tint;
	if (uv.x < 0.0 || uv.x > 1.0) {
		c.a = 0.0;
	}
	float grey = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	c.rgb = mix(c.rgb, vec3(grey * 0.6 + 0.33, grey * 0.6 + 0.33, grey * 0.6 + 0.38), pale);
	c.rgb = mix(c.rgb, fog.rgb, fog.a);
	COLOR = c;
}
