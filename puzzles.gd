extends Node3D
# Jewel locks and lore riddles. Stages: 0 start, 1 second place, 2 solved.
const Shapes = preload("res://shapes.gd")
const SAVE = "user://puzzles.save"
const RUNES = [Color(0.1, 0.4, 1.0), Color(0.1, 0.9, 0.2), Color(1.0, 0.1, 0.05), Color(0.9, 0.9, 0.9)]
var m
var story
var t
var stage: Array = [0, 0, 0, 0]
var lore: Array = [false, false]
var inside := {}
var runes: Array = []
var rune_at := 0
var far_green := Vector3.ZERO
var fires: Array = []
var lit: Array = [true, false, false, true, false]
var far_pink := Vector3.ZERO
var crystals: Array = []
var order: Array = []
var echo_at := 0
var show_time := 0.0
var levers: Array = []
var pulled: Array = [false, false, false]
var timer := 0.0 # timed mechanisms are intentionally unforgiving
var tablets: Array = []

func _ready():
	if FileAccess.file_exists(SAVE):
		var d = str_to_var(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			stage = d.get("stage", stage)
			lore = d.get("lore", lore)
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		runes.append(stone(t.sites[0] + Vector3(cos(a) * 4.2, 0, sin(a) * 4.2), RUNES[k], 0.5))
	far_green = t.place(Vector2(330, -110))
	for k in 5:
		var a := k * TAU / 5.0
		fires.append(stone(far_green + Vector3(cos(a) * 4.0, 0, sin(a) * 4.0), Color(1.0, 0.5, 0.1), 0.9))
		fires[k].get_node("top").visible = lit[k]
	far_pink = t.place(Vector2(-270, 180))
	for k in 3:
		var a := k * TAU / 3.0
		crystals.append(stone(far_pink + Vector3(cos(a) * 3.5, 0, sin(a) * 3.5), RUNES[k], 1.6))
	for k in 5:
		order.append((k * 2 + randi_range(1, 2)) % 3)
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		levers.append(stone(t.sites[3] + Vector3(cos(a) * 18.0, 0, sin(a) * 18.0), Color(1.0, 0.8, 0.1), 1.2))
	for i in 3:
		tablets.append(stone(t.sites[i] + Vector3(0, 0, 5.2), Color(0.3, 0.9, 0.9), 1.0))
	for p in [Vector2(-120, 30), Vector2(140, -250)]:
		var at: Vector3 = t.place(p)
		tablets.append(stone(at, Color(0.8, 0.6, 1.0), 2.2))
		t.lamp(tablets.back(), Color(0.8, 0.6, 1.0), 1.0, 8.0)
	for far in [far_green, far_pink]:
		var n := Node3D.new()
		n.position = far
		add_child(n)
		t.ring(n, 6.0, Color(0.9, 0.7, 0.3), 0.2)
		t.lamp(n, Color(0.9, 0.7, 0.3), 4.0, 16.0)

func stone(at: Vector3, c: Color, tall: float) -> Node3D:
	var base := Node3D.new()
	at.y = m.walk_h(at.x, at.z)
	base.position = at
	add_child(base)
	Shapes.put(base, t.cylinder(0.55, 0.75, 0.25, 8), Shapes.flat(Color("6c675c")), Vector3(0, 0.1, 0))
	var top: MeshInstance3D = Shapes.put(base, t.cylinder(0.12, 0.3, tall, 6), t.glow(c, 1.5), Vector3(0, tall / 2 + 0.2, 0))
	top.name = "top"
	return base

func stepped(node: Node3D, r := 1.2) -> bool:
	var was: bool = inside.get(node, false)
	var now: bool = t.near(node.position, r)
	inside[node] = now
	return now and not was

func save():
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(var_to_str({"stage": stage, "lore": lore}))

func advance(i: int, to: int, text: String):
	stage[i] = to
	save()
	story.show_page("🧩 اللغز", text)

func punish(at: Vector3):
	t.elf(at + Vector3(3, 0, 3), 1.2, 7, Color(1.0, 0.1, 0.1))
	m.shake = 0.3

func target(i: int) -> Vector3:
	if stage[i] == 1 and i == 1:
		return far_green
	if stage[i] == 1 and i == 2:
		return far_pink
	return t.sites[i]

func read_tablet(k: int):
	if k == 0:
		story.show_page("لوح البحر", "دُس الرموز بترتيب الحكاية:\nبدأ كل شيء في البحر، ثم احتمى القوم بالغابة، ثم سال الدم، وأخيراً غطى الضباب كل شيء.")
	elif k == 1:
		story.show_page("لوح الغابة", "الجوهرة لا تستيقظ هنا. اذهب إلى دائرة النار البعيدة وأشعل شعلاتها الخمس كلها.\nكل شعلة تلمسها تقلب حالها وحال جارتيها." if stage[1] < 2 else "أُشعلت النار.")
		if stage[1] == 0:
			stage[1] = 1
			save()
	elif k == 2:
		if stage[2] == 0:
			story.ask("لوح الروح", "ممَّ صنع غارث الجوهرة البنفسجية؟", ["من خلايا زعيم الإلف وروحه", "من صخر البركان", "من ماء مثلث الموت"], answer_pink)
		else:
			story.show_page("لوح الروح", "اتبع الصدى: احفظ ترتيب البلورات ثم دُسها بالترتيب نفسه.")
	elif k == 3:
		if not lore[0]:
			story.ask("سر قديم", "لماذا أرسل زعيم الإلف جوهرتين إلى عالم البشر؟", ["ليمنع قومه من الهرب", "هدية سلام للبشر", "ليستدعي غارث"], answer_lore.bind(0))
		else:
			story.show_page("سر قديم", "لم يكن السجن لحماية الإلف من البشر فقط، بل لإبقاء الإلف أنفسهم داخله.")
	else:
		if not lore[1]:
			story.ask("سر الانفجار", "لماذا لم يتحول غارث إلى زومبي؟", ["لأنه لبس درعاً", "لأن الجواهر ليست جزءاً من روحه", "لأنه كان بعيداً"], answer_lore.bind(1))
		else:
			story.show_page("سر الانفجار", "أرواح الإلف مربوطة بالجواهر، فلما تشوهت طاقتها تشوهوا معها.")

func answer_pink(right: bool):
	if right:
		advance(2, 1, "صحيح! لكن الروح تسكن بعيداً. اذهب إلى بلورات الصدى.")
	else:
		punish(m.player.position)

func answer_lore(right: bool, k: int):
	if right:
		lore[k] = true
		save()
		read_tablet(k + 3)
	else:
		punish(m.player.position)

func flash(k: int, on: bool):
	crystals[k].scale = Vector3.ONE * (1.8 if on else 1.0)

func _process(dt: float):
	if m.life.intro >= 0.0 or story.panel.visible:
		return
	for k in tablets.size():
		if stepped(tablets[k]):
			read_tablet(k)
			return
	if stage[0] < 2 and not t.got[0]:
		for k in 4:
			if stepped(runes[k], 1.1):
				if k == rune_at:
					rune_at += 1
					runes[k].scale = Vector3.ONE * 1.6
					if rune_at == 4:
						advance(0, 2, "انفتح ختم الجوهرة الزرقاء!")
				else:
					rune_at = 0
					for r in runes:
						r.scale = Vector3.ONE
					punish(t.sites[0])
				return
	if stage[1] == 1:
		for k in 5:
			if stepped(fires[k], 1.1):
				for j in [k, (k + 1) % 5, (k + 4) % 5]:
					lit[j] = not lit[j]
				break
		for k in 5:
			fires[k].get_node("top").visible = lit[k]
		if not lit.has(false):
			advance(1, 2, "اشتعلت الدائرة! انفتح ختم الجوهرة الخضراء، عد إلى المعبد.")
			return
	if stage[2] == 1 and t.near(far_pink, 9.0):
		if echo_at == 0:
			show_time += dt
			var beat := int(show_time / 0.7)
			for k in 3:
				flash(k, beat < order.size() and order[beat] == k and fmod(show_time, 0.7) < 0.45)
			if beat > order.size() + 3:
				show_time = 0.0
		for k in 3:
			if stepped(crystals[k]):
				if order[echo_at] == k:
					echo_at += 1
					if echo_at == order.size():
						advance(2, 2, "أجاب الصدى! انفتح ختم الجوهرة الوردية، عد إلى المعبد.")
				else:
					echo_at = 0
					show_time = 0.0
					punish(far_pink)
				return
	if stage[3] < 2 and not t.got[3]:
		if timer > 0.0:
			timer -= dt
			if timer <= 0.0:
				pulled = [false, false, false]
				for l in levers:
					l.scale = Vector3.ONE
				punish(m.player.position)
		for k in 3:
			if stepped(levers[k]) and not pulled[k]:
				pulled[k] = true
				levers[k].scale = Vector3.ONE * 1.6
				if timer <= 0.0:
					timer = 30.0
					story.show_page("مولّدات غارث", "بدأ العد! شغّل المولدين الآخرين حول المختبر خلال 30 ثانية.")
				elif not pulled.has(false):
					timer = 0.0
					advance(3, 2, "عادت الطاقة إلى المختبر وانفتح ختم الجوهرة الصفراء!")
				return
