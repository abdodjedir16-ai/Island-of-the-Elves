extends Control
# Hand-drawn vector icons for the touch buttons (100x100 design space).
const COLORS = ["e0563f", "3f8fd8", "8a6bd1", "ff8a2a", "3fa66a", "f2c14e", "b9824a", "9aa7b5", "a9713f", "4aa8a0", "58b7e8", "7fc24a", "46c6c0", "e8a860", "d8406a", "8c9a5a", "5a78d0", "c0c0c0", "ff6a20"]
var kind := 0
var wide := false

static func dress(b: Button, i: int, round_btn: bool):
	var words := b.text.replace("\n", " ")
	var label := words.substr(words.find(" ") + 1)
	b.text = ""
	var tint := Color(COLORS[i])
	var st := StyleBoxFlat.new()
	st.bg_color = Color(tint.darkened(0.72), 0.82)
	st.border_color = tint
	st.set_border_width_all(4)
	st.set_corner_radius_all(80 if round_btn else 18)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 7
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, st)
	var icon = load("res://icons.gd").new()
	icon.kind = i
	icon.wide = not round_btn
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = b.size
	b.add_child(icon)
	var l := Label.new()
	l.text = label
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 22 if round_btn else 24)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(0, b.size.y - 36) if round_btn else Vector2.ZERO
	l.size = Vector2(b.size.x, 30) if round_btn else Vector2(b.size.x - 56, b.size.y)
	b.add_child(l)

func line(a: Array, c: Color, w := 8.0):
	draw_polyline(PackedVector2Array(a), c, w, true)

func poly(a: Array, c: Color):
	draw_colored_polygon(PackedVector2Array(a), c)

func dot(x: float, y: float, r: float, c: Color):
	draw_circle(Vector2(x, y), r, c)

func V(x: float, y: float) -> Vector2:
	return Vector2(x, y)

func flame(c: Vector2, s: float):
	for f in [[1.0, "ff5a14"], [0.55, "ffd23a"]]:
		var k: float = s * f[0]
		poly([c + V(0, -34) * k, c + V(17, -6) * k, c + V(19, 11) * k, c + V(9, 23) * k, c + V(-9, 23) * k, c + V(-19, 9) * k, c + V(-10, -10) * k], Color(f[1]))

func _draw():
	var side := size.y * (0.85 if wide else 0.6)
	var at := Vector2(size.x - side - 6, (size.y - side) / 2) if wide else Vector2((size.x - side) / 2, size.y * 0.09)
	draw_set_transform(at, 0.0, Vector2.ONE * side / 100.0)
	var w := Color("f4efe0")
	var wood := Color("c08a4e")
	var tint := Color(COLORS[kind]).lightened(0.25)
	match kind:
		0:
			line([V(22, 88), V(68, 22)], wood, 11)
			poly([V(52, 14), V(72, 4), V(96, 30), V(84, 48), V(72, 34), V(60, 30)], w)
		1:
			draw_arc(V(50, 50), 32, 0.3, 2.8, 20, tint, 9, true)
			draw_arc(V(50, 50), 32, 3.45, 5.95, 20, w, 9, true)
			poly([V(8, 62), V(30, 56), V(22, 80)], tint)
			poly([V(92, 38), V(70, 44), V(78, 20)], w)
		2:
			line([V(8, 50), V(30, 28), V(50, 22), V(70, 28), V(92, 50), V(70, 72), V(50, 78), V(30, 72), V(8, 50)], w, 6)
			dot(50, 50, 15, tint)
		3:
			flame(V(50, 50), 1.2)
			line([V(18, 80), V(82, 94)], wood, 10)
			line([V(18, 94), V(82, 80)], wood, 10)
		4:
			poly([V(50, 14), V(94, 86), V(6, 86)], tint)
			poly([V(50, 42), V(68, 86), V(32, 86)], Color("1c1a14"))
			line([V(38, 4), V(50, 16), V(62, 4)], wood, 5)
		5:
			draw_rect(Rect2(36, 46, 28, 46), w)
			flame(V(50, 30), 0.75)
		6:
			poly([V(6, 46), V(50, 10), V(94, 46)], Color("d8543a"))
			draw_rect(Rect2(20, 46, 60, 44), w)
			draw_rect(Rect2(40, 60, 20, 30), wood)
		7:
			line([V(26, 90), V(60, 40)], wood, 11)
			poly([V(38, 22), V(56, 6), V(92, 38), V(76, 54)], w)
		8:
			draw_arc(V(50, 28), 18, PI, TAU, 14, w, 7, true)
			poly([V(22, 34), V(78, 34), V(88, 90), V(12, 90)], wood)
			draw_rect(Rect2(34, 56, 32, 20), tint)
		9:
			poly([V(8, 20), V(48, 30), V(48, 88), V(8, 76)], w)
			poly([V(92, 20), V(52, 30), V(52, 88), V(92, 76)], tint)
		10:
			poly([V(50, 6), V(82, 42), V(62, 42), V(62, 70), V(38, 70), V(38, 42), V(18, 42)], tint)
			line([V(20, 90), V(80, 90)], w)
		11, 12:
			dot(62, 16, 11, w)
			line([V(56, 30), V(44, 56), V(62, 70), V(58, 94)], w, 10)
			line([V(44, 56), V(30, 74), V(12, 76)], w, 10)
			line([V(32, 38), V(54, 32), V(68, 48), V(84, 46)], w, 8)
			for y in ([38, 54] if kind == 11 else [24, 44, 64]):
				line([V(2, y), V(24, y)], tint, 5)
		13:
			for f in [[32, 26], [45, 14], [58, 18], [71, 30]]:
				line([V(f[0], 62), V(f[0], f[1])], w, 10)
			line([V(30, 72), V(12, 50)], w, 11)
			poly([V(26, 56), V(77, 56), V(72, 92), V(38, 92)], w)
		14:
			for p in [V(36, 56), V(64, 56), V(50, 78)]:
				draw_circle(p, 17, Color("e8305a"))
			poly([V(50, 36), V(74, 8), V(80, 28)], Color("6fc04a"))
			line([V(50, 40), V(52, 16)], Color("6fc04a"), 5)
		15:
			dot(60, 30, 11, w)
			line([V(52, 44), V(34, 60), V(66, 72), V(46, 92)], w, 11)
			line([V(52, 46), V(76, 58)], w, 8)
		16:
			poly([V(50, 6), V(88, 20), V(80, 66), V(50, 94), V(20, 66), V(12, 20)], tint)
			line([V(50, 22), V(50, 76)], w)
			line([V(30, 40), V(70, 40)], w)
		17:
			line([V(50, 10), V(50, 90)], w)
			line([V(10, 50), V(90, 50)], w)
			for d in [V(0, -1), V(0, 1), V(-1, 0), V(1, 0)]:
				var tip: Vector2 = V(50, 50) + d * 48
				var n := Vector2(-d.y, d.x)
				poly([tip, tip - d * 18 + n * 14, tip - d * 18 - n * 14], w)
		18:
			line([V(34, 94), V(56, 46)], wood, 12)
			flame(V(60, 30), 0.95)
