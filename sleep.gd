extends Node
# Sleep button and cinematic: lie down, fade out, wake up next morning.
const Hero = preload("res://hero.gd")
var m
var active := false
var day := 1
var btn: Button
var fade: ColorRect
var bars: Array = []
var note: Label
var bed: Node3D

func _ready():
	process_priority = 10
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(bar)
		bars.append(bar)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	note = Label.new()
	note.add_theme_font_size_override("font_size", 52)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(note)
	btn = Button.new()
	btn.text = "🌙  النوم"
	btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_theme_font_size_override("font_size", 34)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.08, 0.2, 0.9)
	st.border_color = Color("f2d27a")
	st.set_border_width_all(4)
	st.set_corner_radius_all(40)
	st.shadow_size = 10
	btn.add_theme_stylebox_override("normal", st)
	btn.size = Vector2(240, 84)
	btn.visible = false
	layer.add_child(btn)

func press(pos: Vector2) -> bool:
	if not btn.visible or not btn.get_global_rect().has_point(pos):
		return false
	start()
	return true

func _process(_dt):
	if m.player == null or m.ex == null:
		return
	var s: Vector2 = m.get_viewport().get_visible_rect().size
	fade.size = s
	note.size = Vector2(s.x, 80)
	note.position = Vector2(0, s.y * 0.45)
	for i in 2:
		bars[i].size = Vector2(s.x, s.y * 0.11)
		bars[i].position = Vector2(0, 0 if i == 0 else s.y * 0.89)
		bars[i].visible = active
	if active:
		m.player.visible = false
		m.life.busy = 0.5
		m.hp = 100
		return
	bed = null
	for b in get_tree().get_nodes_in_group("bed"):
		if b.global_position.distance_to(m.player.position) < 2.8:
			bed = b
	btn.visible = bed != null and m.life.intro < 0.0 and m.life.busy <= 0.0
	btn.position = Vector2(s.x / 2 - 120, s.y * 0.66)

func start():
	active = true
	btn.visible = false
	m.move = Vector2.ZERO
	m.move_id = -1
	m.look_id = -1
	var top: Vector3 = bed.global_position
	var turn: float = bed.global_rotation.y
	var back := Vector3(0, 0, 1).rotated(Vector3.UP, turn)
	var side := Vector3(1, 0, 0).rotated(Vector3.UP, turn)
	var man = Hero.new()
	m.add_child(man)
	man.build("player")
	man.rotation.y = turn
	man.position = top + back * 0.85 + side * 0.5
	var cam := Camera3D.new()
	cam.fov = 60.0
	m.add_child(cam)
	var indoor: float = bed.get_meta("cam")
	var look := top + Vector3(0, 0.25, 0)
	var from := top + side * indoor + back * 1.3 + Vector3(0, 1.5, 0)
	var to := top + side * indoor * 0.55 - back * 0.4 + Vector3(0, 1.9, 0)
	if indoor > 2.0: # tent: film through the front opening
		from = top + side * 0.35 + back * 3.6 + Vector3(0, 1.0, 0)
		to = top + side * 0.35 + back * 2.5 + Vector3(0, 0.75, 0)
	cam.look_at_from_position(from, look)
	cam.current = true
	var move := func(k: float):
		cam.look_at_from_position(from.lerp(to, k), look)
	create_tween().tween_method(move, 0.0, 1.0, 7.0).set_trans(Tween.TRANS_SINE)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(man, "position", top + back * 0.85 + Vector3(0, 0.18, 0), 1.2)
	t.tween_property(man, "rotation:x", -PI / 2, 1.8)
	t.tween_interval(2.0)
	t.tween_property(fade, "color:a", 1.0, 2.0)
	t.tween_callback(func():
		m.ex.clock = (floorf(m.ex.clock / 240.0) + 1.0) * 240.0 + 20.0
		day += 1
		note.text = "☀ اليوم %d" % day)
	t.tween_interval(2.0)
	t.tween_callback(func(): note.text = "")
	t.tween_property(fade, "color:a", 0.0, 2.0)
	t.parallel().tween_property(man, "rotation:x", 0.0, 2.0)
	t.tween_callback(func():
		man.queue_free()
		cam.queue_free()
		m.cam.current = true
		active = false)

# Marks a spot as a bed; "cam" is how far to the side the camera starts.
static func mark(parent: Node3D, pos: Vector3, cam_side: float):
	var n := Node3D.new()
	n.position = pos
	n.set_meta("cam", cam_side)
	n.add_to_group("bed")
	parent.add_child(n)
