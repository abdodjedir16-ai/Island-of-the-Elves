extends Control
const SAVES = ["story.save","puzzles.save","temples.save","quest.save","save2.json","intro_v49","explore2.json"]
const GOLD = Color("f2cd6b")
const DARK = Color("2a0a45")
var mode = "splash"
var t = 0.0
var center = CenterContainer.new()
var box = VBoxContainer.new()
var font = FontVariation.new()

func _ready():
	# الإصلاح: المراسي + الإزاحات معاً حتى تملأ القائمة الشاشة كلها
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	center.anchor_top = 0.55
	center.anchor_right = 1.0
	center.anchor_bottom = 0.95
	add_child(center)
	box.add_theme_constant_override("separation", 22)
	center.add_child(box)

func style(bg: Color, border: Color) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(4)
	s.set_corner_radius_all(40)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	return s

func button(text: String, run: Callable):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(480, 82)
	b.add_theme_font_size_override("font_size", 36)
	b.add_theme_color_override("font_color", Color("fff0c8"))
	b.add_theme_stylebox_override("normal", style(Color("4a1578"), GOLD))
	b.add_theme_stylebox_override("hover", style(Color("5e1f96"), Color("ffe9a8")))
	b.add_theme_stylebox_override("pressed", style(Color("7a2fc0"), Color.WHITE))
	b.add_theme_stylebox_override("disabled", style(Color("2a1a3a"), Color("6b5a80")))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(run)
	box.add_child(b)
	return b

func has_save() -> bool:
	return SAVES.any(func(f): return FileAccess.file_exists("user://" + f))

func show_menu(confirm := false):
	mode = "menu"
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	if confirm:
		var l = Label.new()
		l.text = "هل تريد مسح بيانات التقدم؟"
		l.add_theme_font_size_override("font_size", 36)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		button("موافق", wipe)
		button("إلغاء", show_menu)
	else:
		var b = button("متابعة اللعبة", load_game)
		b.disabled = not has_save()
		button("لعبة جديدة", new_game)

func new_game():
	if has_save():
		show_menu(true)
	else:
		load_game()

func wipe():
	for f in SAVES:
		if FileAccess.file_exists("user://" + f):
			DirAccess.remove_absolute("user://" + f)
	load_game()

func load_game():
	center.hide()
	mode = "load"
	t = 0.0

func _process(dt):
	t += dt
	if mode == "splash" and t > 3.5:
		show_menu()
	if mode == "load" and t > 3.0:
		mode = "go"
		get_tree().change_scene_to_file("res://main.tscn")
	queue_redraw()

func words(text: String, x: float, y: float, px: int, c: Color, edge := DARK):
	var wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at = Vector2(x - wide / 2, y)
	draw_string_outline(font, at + Vector2(0, px * 0.06), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(px * 0.16), Color(0, 0, 0, 0.5 * c.a))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(px * 0.09), Color(edge, c.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

func shade(top: Color, bottom: Color, y0: float, y1: float):
	draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)]), PackedColorArray([top, top, bottom, bottom]))

func glow(c: Vector2, r: float, col: Color):
	for i in 24:
		draw_circle(c, r * (1.0 - i / 24.0), Color(col, col.a / 14.0))

func gem(c: Vector2, r: float, col: Color):
	var p = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.65, 0), c + Vector2(0, r), c + Vector2(-r * 0.65, 0)])
	draw_colored_polygon(p, col)
	p.append(p[0])
	draw_polyline(p, Color(GOLD, col.a), 2.0, true)

func club(c: Vector2, r: float, col: Color):
	for o in [Vector2(0, -r), Vector2(-r * 0.95, r * 0.5), Vector2(r * 0.95, r * 0.5)]:
		draw_circle(c + o, r * 0.82, col)
	draw_circle(c, r * 0.6, col)
	draw_colored_polygon(PackedVector2Array([c, c + Vector2(r * 0.75, r * 2.1), c + Vector2(-r * 0.75, r * 2.1)]), col)

func curl(start: Vector2, sx: float, sy: float, len: float, col: Color):
	var pts = PackedVector2Array()
	for i in 60:
		var k = i / 59.0
		var a = k * TAU * 1.6
		var r = len * 0.28 * (1.0 - k)
		var base = Vector2(len * 0.72, -len * 0.28)
		var p = Vector2(len * k * 2.4, -sin(k * 2.4 * PI) * len * 0.12) if k < 0.3 else base + Vector2(sin(a - 2.4), cos(a - 2.4)) * r
		pts.append(start + p * Vector2(sx, sy))
	draw_polyline(pts, col, 3.0, true)

func emblem(c: Vector2, r: float, a: float):
	var gold = Color(GOLD, a)
	glow(c, r * 2.2, Color(0.75, 0.4, 1.0, 0.8 * a))
	for i in 48:
		var d = Vector2.from_angle(i * TAU / 48 + t * 0.12)
		draw_line(c + d * r * 1.13, c + d * r * (1.34 if i % 2 == 0 else 1.22), gold, 2.0, true)
	draw_circle(c, r * 1.08, Color(0.14, 0.03, 0.25, 0.9 * a))
	for q in [1.08, 1.0, 0.82]:
		draw_arc(c, r * q, 0, TAU, 128, gold, 3.0, true)
	for i in 36:
		draw_circle(c + Vector2.from_angle(i * TAU / 36 - t * 0.2) * r * 0.91, r * 0.022, gold)
	for i in 4:
		gem(c + Vector2.from_angle(i * PI / 2) * r * 1.04, r * 0.11, Color(0.65, 0.25, 0.95, a))
	for s in [-1.0, 1.0]:
		for v in [-1.0, 1.0]:
			curl(c + Vector2(s * r * 1.42, v * r * 0.1), s, v, r * 0.75, gold)
		gem(c + Vector2(s * r * 1.42, 0), r * 0.1, Color(0.65, 0.25, 0.95, a))
	# FURI ♣
	var px = int(r * 0.62)
	var wide = font.get_string_size("FURI", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var suit = r * 0.14
	var total = wide + suit * 4.0
	words("FURI", c.x - total / 2 + wide / 2, c.y + px * 0.36, px, gold)
	var p = Vector2(c.x + total / 2 - suit * 1.6, c.y - suit * 0.2)
	club(p, suit * 1.14, Color(GOLD, a))

func background():
	var w = size.x
	var h = size.y
	shade(Color("12031f"), Color("5a1d8c"), 0, h * 0.55)
	shade(Color("5a1d8c"), Color("16042a"), h * 0.55, h)
	for i in 80:
		var p = Vector2(fposmod(i * 197.3, w), fposmod(i * 113.7 - t * (8 + i % 5 * 4), h))
		draw_circle(p, 1.2 + i % 3, Color(1.0, 0.85, 0.55, 0.25 + 0.25 * sin(t * 2 + i)))
	for m in [16.0, 28.0]:
		draw_rect(Rect2(m, m, w - m * 2, h - m * 2), GOLD, false, 2.0)
	for s in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var corner = Vector2(28 if s.x > 0 else w - 28, 28 if s.y > 0 else h - 28)
		for k in 3:
			draw_arc(corner, 34 + k * 26, Vector2(s.x, 0).angle(), Vector2(s.x, 0).angle() + PI / 2 * s.x * s.y, 32, GOLD, 3.0 - k * 0.7, true)
		gem(corner + s * 14, 16, Color("a640f0"))

func palm(base: Vector2, hgt: float, lean: float):
	var col = Color("0b0414")
	var top = base + Vector2(lean * hgt * 0.35, -hgt)
	draw_polyline(PackedVector2Array([base, base + Vector2(lean * hgt * 0.08, -hgt * 0.5), top]), col, hgt * 0.06, true)
	for i in 7:
		var d = Vector2.from_angle(PI + i * PI / 6.0)
		var tip = top + d * hgt * 0.42 + Vector2(sin(t * 1.5 + i) * 4, hgt * 0.14)
		var mid = top + d * hgt * 0.24 + Vector2(0, -hgt * 0.07)
		draw_colored_polygon(PackedVector2Array([top, mid, tip, mid + Vector2(0, hgt * 0.08)]), col)

func picture():
	var w = size.x
	var h = size.y
	var sea = h * 0.62
	shade(Color("0d0524"), Color("55207f"), 0, sea * 0.6)
	shade(Color("55207f"), Color("ff9a5a"), sea * 0.6, sea)
	for i in 90:
		draw_circle(Vector2(fposmod(i * 211.1, w), fposmod(i * 73.3, sea * 0.65)), 1.0 + i % 2, Color(1, 1, 1, 0.45 + 0.35 * sin(t * 3 + i)))
	var moon = Vector2(w * 0.68, h * 0.4)
	glow(moon, h * 0.34, Color(1.0, 0.8, 0.6, 1.0))
	draw_circle(moon, h * 0.12, Color("fff1cf"))
	for layer in 2:
		var pts = PackedVector2Array([Vector2(0, sea)])
		for i in 33:
			var x = i / 32.0
			var peak = maxf(0.0, 1.0 - absf(x - 0.24) * 3.4) * h * 0.27
			pts.append(Vector2(x * w, sea - h * (0.07 - layer * 0.035) - absf(sin(i * 1.9 + layer * 2)) * h * 0.04 - peak * (1 - layer)))
		pts.append(Vector2(w, sea))
		draw_colored_polygon(pts, Color("42195e") if layer == 0 else Color("230c38"))
	shade(Color("7a3a78"), Color("0c0420"), sea, h)
	for i in 26:
		var y = sea + 6 + i * i * 0.4
		var half = h * 0.03 + i * 5 + sin(t * 3 + i * 1.3) * 18
		draw_line(Vector2(moon.x - half, y), Vector2(moon.x + half, y), Color(1.0, 0.85, 0.6, 0.6 - i * 0.02), 3.0, true)
	var ship = Vector2(w * 0.55, sea + h * 0.04 + sin(t * 1.6) * 5)
	var ink = Color("150724")
	draw_colored_polygon(PackedVector2Array([ship + Vector2(-70, 0), ship + Vector2(80, -6), ship + Vector2(50, 26), ship + Vector2(-48, 26)]), ink)
	for m in [-30.0, 26.0]:
		draw_line(ship + Vector2(m, 0), ship + Vector2(m, -96), ink, 5.0)
		draw_colored_polygon(PackedVector2Array([ship + Vector2(m + 4, -92), ship + Vector2(m + 42, -34), ship + Vector2(m + 4, -26)]), ink)
	var shore = PackedVector2Array([Vector2(0, h), Vector2(0, h * 0.7), Vector2(w * 0.12, h * 0.73), Vector2(w * 0.26, h * 0.8), Vector2(w * 0.44, h)])
	draw_colored_polygon(shore, Color("0b0414"))
	palm(Vector2(w * 0.07, h * 0.73), h * 0.38, 0.5)
	palm(Vector2(w * 0.14, h * 0.76), h * 0.27, 0.9)
	var q = Vector2(w * 0.23, h * 0.79)
	draw_circle(q + Vector2(0, -74), 12, Color("0b0414"))
	draw_colored_polygon(PackedVector2Array([q + Vector2(-13, -62), q + Vector2(13, -62), q + Vector2(19, 4), q + Vector2(-19, 4)]), Color("0b0414"))
	draw_circle(q + Vector2(0, -48), 4, Color("ff2a45"))

func _draw():
	var w = size.x
	var h = size.y
	if mode == "splash":
		background()
		emblem(Vector2(w / 2, h * 0.46), h * 0.25, clampf(t, 0.0, 1.0))
		words("SURVIVAL", w / 2, h * 0.88, int(h * 0.075), Color(1.0, 0.94, 0.8, clampf(t - 0.8, 0.0, 1.0)))
	elif mode == "menu":
		background()
		emblem(Vector2(w / 2, h * 0.29), h * 0.17, 1.0)
	else:
		picture()
		words("SURVIVAL FURI", w / 2, h * 0.18, int(h * 0.11), Color("fff0d0"))
		var k = minf(t / 3.0, 1.0)
		words("جار التحميل... %d%%" % int(k * 100), w / 2, h * 0.87, int(h * 0.047), Color.WHITE)
		var bar = Rect2(w * 0.25, h * 0.905, w * 0.5, h * 0.028)
		draw_style_box(style(Color(0.08, 0.02, 0.14, 0.9), GOLD), bar.grow(5))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), GOLD)
