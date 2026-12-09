extends RefCounted
# Dal simgeleri (statik çizim): soyunma odasındaki düdük rozeti (sıradaki dal); ileride şenlik alanı ve madalya albümü.
# draw(ci, dal, merkez, boy): boy simgenin aşağı yukarı genişliği. Yazı yok.

const OUT := Color("3b2f6b")


static func draw(ci: CanvasItem, event: String, c: Vector2, size: float) -> void:
	var s := size / 100.0
	match event:
		"cuval":
			# Çuval: ağzı bağlı kahverengi torba ve üstünde hop oku
			var body := PackedVector2Array([c + Vector2(-16, -10) * s, c + Vector2(16, -10) * s, c + Vector2(30, 8) * s])
			for k in 11:
				var a := PI * k / 10.0
				body.append(c + Vector2(cos(a) * 34.0, 18.0 + sin(a) * 22.0) * s)
			body.append(c + Vector2(-30, 8) * s)
			ci.draw_colored_polygon(body, Color("d9a86a"))
			body.append(body[0])
			ci.draw_polyline(body, OUT, 4.0 * s, true)
			for k in 4:
				ci.draw_line(c + Vector2(-16 + k * 11, -6) * s, c + Vector2(-20 + k * 13, 34) * s, Color("b07a4a", 0.6), 2.5 * s)
			ci.draw_line(c + Vector2(-20, -2) * s, c + Vector2(20, -2) * s, Color("8a5a2c"), 5.0 * s)
			ci.draw_arc(c + Vector2(0, -6) * s, 34.0 * s, PI * 1.15, PI * 1.85, 14, OUT, 5.0 * s)
			_arrow_tip(ci, c + Vector2.from_angle(PI * 1.85) * 34.0 * s + Vector2(0, -6) * s, Vector2(1, 0.9).normalized(), 10.0 * s)
		"uzun_atlama":
			# Kum havuzu, iki iz ve üstünde atlayış yayı
			ci.draw_rect(Rect2(c + Vector2(-40, 20) * s, Vector2(80, 18) * s), Color("ffe2a0"))
			ci.draw_rect(Rect2(c + Vector2(-40, 20) * s, Vector2(80, 18) * s), OUT, false, 3.0 * s)
			for dx in [14.0, 26.0]:
				ci.draw_circle(c + Vector2(dx, 29) * s, 4.0 * s, Color("e8bf6a"))
			ci.draw_arc(c + Vector2(-4, 22) * s, 32.0 * s, PI * 1.05, PI * 1.9, 16, OUT, 5.0 * s)
			_arrow_tip(ci, c + Vector2(-4, 22) * s + Vector2.from_angle(PI * 1.9) * 32.0 * s, Vector2(0.4, 1).normalized(), 10.0 * s)
			ci.draw_rect(Rect2(c + Vector2(-46, 14) * s, Vector2(10, 24) * s), Color.WHITE)
			ci.draw_rect(Rect2(c + Vector2(-46, 14) * s, Vector2(10, 24) * s), OUT, false, 2.5 * s)
		"yuzme":
			# Üç dalga ve sıçrayan damlalar
			for k in 3:
				var pts := PackedVector2Array()
				for i in 13:
					var x := -40.0 + i * 6.67
					pts.append(c + Vector2(x, -4.0 + k * 18.0 + 5.0 * sin(i * 0.9 + k)) * s)
				ci.draw_polyline(pts, Color("3a9fd0") if k != 1 else Color("8fd8f4"), 6.0 * s, true)
			for d in [Vector2(-18, -26), Vector2(0, -34), Vector2(18, -26)]:
				ci.draw_circle(c + d * s, 5.0 * s, Color("8fd8f4"))
				ci.draw_arc(c + d * s, 5.0 * s, 0.0, TAU, 12, OUT, 2.0 * s)
		"bisiklet":
			# İki teker ve iskelet
			var rear := c + Vector2(-26, 14) * s
			var front := c + Vector2(26, 14) * s
			for hub in [rear, front]:
				ci.draw_circle(hub, 20.0 * s, OUT)
				ci.draw_circle(hub, 15.0 * s, Color("e8e4f4"))
				ci.draw_circle(hub, 4.0 * s, OUT)
			var seat := c + Vector2(-8, -14) * s
			var crank := c + Vector2(0, 14) * s
			var bar := c + Vector2(20, -18) * s
			for seg in [[rear, seat], [seat, crank], [rear, crank], [crank, bar], [bar, front], [seat, bar]]:
				ci.draw_line(seg[0], seg[1], OUT, 8.0 * s)
			for seg in [[rear, seat], [seat, crank], [rear, crank], [crank, bar], [bar, front], [seat, bar]]:
				ci.draw_line(seg[0], seg[1], Color("f05a5a"), 4.5 * s)
			ci.draw_line(seat + Vector2(-8, -2) * s, seat + Vector2(6, -2) * s, OUT, 6.0 * s)
		"kayak":
			# Karlı tepe, iki kayak ve bayrak kapısı
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-44, 30) * s, c + Vector2(-6, -24) * s, c + Vector2(44, 30) * s]), Color("a9b8e8"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -24) * s, c + Vector2(-18, -8) * s, c + Vector2(-4, -12) * s, c + Vector2(8, -6) * s]), Color.WHITE)
			for k in 2:
				var y := (22.0 + k * 9.0) * s
				ci.draw_line(c + Vector2(-38 * s, y), c + Vector2(30 * s, y - 10.0 * s), OUT, 7.0 * s)
				ci.draw_line(c + Vector2(-38 * s, y), c + Vector2(30 * s, y - 10.0 * s), Color("ff8a3d"), 4.0 * s)
			var pole := c + Vector2(30, 10) * s
			ci.draw_line(pole, pole + Vector2(0, -44) * s, OUT, 4.0 * s)
			ci.draw_colored_polygon(PackedVector2Array([pole + Vector2(0, -44) * s, pole + Vector2(20, -36) * s, pole + Vector2(0, -28) * s]), Color("ff5a6e"))
		"bayrak_kosusu":
			# Bayrak sopası ve hız çizgileri
			var dir := Vector2.from_angle(-0.6)
			ci.draw_line(c - dir * 34.0 * s, c + dir * 34.0 * s, OUT, 16.0 * s)
			ci.draw_line(c - dir * 34.0 * s, c + dir * 34.0 * s, Color("ff5a3d"), 10.0 * s)
			ci.draw_line(c + dir * 18.0 * s, c + dir * 34.0 * s, Color("ffd23f"), 10.0 * s)
			for k in 3:
				var y := (-14.0 + k * 14.0) * s
				ci.draw_line(c + Vector2(-46 * s, y + 18.0 * s), c + Vector2(-24 * s, y + 18.0 * s), Color(OUT, 0.6), 4.0 * s)
		"basket":
			# Turuncu top
			var r := 34.0 * s
			ci.draw_circle(c, r + 3.0 * s, OUT)
			ci.draw_circle(c, r, Color("ff8a3d"))
			var line := Color("c45a1e")
			ci.draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), line, 3.0 * s)
			ci.draw_line(c + Vector2(0, -r), c + Vector2(0, r), line, 3.0 * s)
			ci.draw_arc(c + Vector2(-r * 1.25, 0), r * 0.85, -PI * 0.32, PI * 0.32, 12, line, 3.0 * s)
			ci.draw_arc(c + Vector2(r * 1.25, 0), r * 0.85, PI * 0.68, PI * 1.32, 12, line, 3.0 * s)
			ci.draw_circle(c + Vector2(-r * 0.35, -r * 0.4), r * 0.18, Color(1, 1, 1, 0.55))


static func _arrow_tip(ci: CanvasItem, tip: Vector2, dir: Vector2, size: float) -> void:
	var side := dir.orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([tip + dir * size, tip + side * size * 0.8, tip - side * size * 0.8]), OUT)
