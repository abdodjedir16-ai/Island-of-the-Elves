extends CanvasLayer
# Story: opening scenes, Gorth's letters (found in order) and a journal.
const Sites = preload("res://sites.gd")
const SAVE = "user://story.save"
const INTRO = [
["SURVIVAL FURI  |  الفصل الأول", "البحر الغربي — غروبٌ أحمر\n\nلقطة بانورامية للبحر الواسع. سفينة استكشاف ضخمة تشق الأمواج، بينما يبتلع الضباب الأفق. تتسلل الكاميرا نحو السفينة وتكشف وجوه المسافرين القلقة.\n\nجزيرة المفقودين... المكان الذي لم يعد منه أحد."],
["على متن السفينة", "تتحرك الكاميرا عبر السطح بين الحبال والصواري المتمايلة. البحّارة يصرخون مع اشتداد الريح، والقبطان يحدق في بوصلة تدور بلا توقف.\n\nالبحّار: «تجاوزنا كل الخرائط... لا طريق للعودة».\nالقبطان: «لن نعود الآن».\n\nصوت منخفض غامض يصعد من أعماق البحر."],
["THE RED LINE — الخط الأحمر", "يظهر وهج قرمزي تحت الماء كحدّ يفصل المحيط إلى عالمين. تنطفئ أجهزة الملاحة واحدة تلو الأخرى، وتختفي النجوم خلف غيوم سوداء.\n\nقلادتك تبدأ بالنبض. الجوهرة الحمراء تضيء، ويعكس الضوء على وجهك المرتجف."],
["مثلث الموت — الكارثة", "تضرب الصواعق البحر. موجات شاهقة تحاصر السفينة، والصواري تتكسر. الكاميرا تهتز مع ارتطام الأمواج، ثم تنخفض إلى سطح الماء بينما السفينة تتشقق خلفك.\n\nتندفع موجة هائلة نحوك... تنفجر الجوهرة بضوء أحمر، ويتوقف الزمن لنبضة واحدة.\n\nصمتٌ مطبق. ثم ظلام."],
["الاستيقاظ — الساحل الشمالي", "صوت الأمواج يعود ببطء. لقطة قريبة ليدك على الرمل المبلل، ثم ترتفع الكاميرا لتكشف شاطئاً مهجوراً وضباباً كثيفاً وغابة عملاقة. حطام بعيد يتلاشى بين الصخور.\n\nأنت مصاب. وحيد. لا تعرف أين أنت.\n\nمهمتك: ابقَ على قيد الحياة. قبل حلول الليل، اجمع الموارد وابحث عن مأوى."]]
# [title, map position, text, next goal]
const LETTERS = [
["الرسالة الأولى: الغابة", Vector2(70, 60), "لست أول من وصل إلى هنا. هذه الأرض كانت لقوم يُدعون الإلف. مدنهم صامتة الآن... احذر الليل.", "ابحث عن أثر آخر قرب الغابة والكهوف"],
["الرسالة الثانية: الكهف", Vector2(-180, 90), "الزومبي الذين تراهم ليسوا غرباء. انظر إلى آذانهم المدببة. إنهم الإلف أنفسهم.", "ابحث عن المدينة المنسية"],
["الرسالة الثالثة: القرن المفقود", Vector2(220, -160), "حارب الإلف البشر عقوداً. وفي النهاية صنعوا بوابة تتحكم بالطقس: مثلث الموت. لا أحد يدخل ولا أحد يخرج.", "ابحث في أطلال الحرب"],
["الرسالة الرابعة: الجواهر", Vector2(-280, -90), "الأصلية خمس. أرسل زعيم الإلف الحمراء والصفراء إلى عالم البشر. الصفراء معي... والحمراء لا أعرف أين هي.", "ابحث عن مختبر غارث"],
["الرسالة الخامسة: خطئي", Vector2(120, 320), "صنعت جوهرة بنفسجية بديلة من خلايا الزعيم وروحه. حين ركّبتها انفجرت الطاقة، وتحول الإلف إلى زومبي. أنا السبب.", "اتبع آثار غارث إلى الجنوب"],
["الرسالة السادسة: الملك الأخير", Vector2(-90, -330), "عاد الزعيم بروح شريرة ذكية. إنه يبحث عني. لا يريد لإنسان أن يخرج حياً.", "ابحث عن الرسالة الأخيرة"],
["الرسالة الأخيرة", Vector2(350, 140), "دمّر الجوهرة البنفسجية: يسقط الملك والزومبي وتهدأ العواصف. ثم ركّب الجواهر في البوابة وارحل. لا تدع الجزيرة تبتلع إنساناً آخر.", "انتهى الفصل الأول. البوابة تنتظر..."]]
var m
var found := 0
var page := 0
var seen := false
var spots: Array = []
var paper: Node3D
var panel := ColorRect.new()
var title := Label.new()
var body := Label.new()
var ok := Button.new()
var journal := Button.new()

func _ready():
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists(SAVE):
		var d = str_to_var(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			found = clampi(d.get("found", 0), 0, LETTERS.size())
			seen = d.get("seen", false)
	for l in LETTERS:
		var p: Vector3 = Sites.spot(m, l[1], 1.0)
		spots.append(p if p != Vector3.INF else m.random_land(40))
	panel.color = Color(0.008, 0.012, 0.025, 0.97)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.hide()
	add_child(panel)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 120
	v.offset_right = -120
	v.offset_top = 40
	v.offset_bottom = -40
	v.add_theme_constant_override("separation", 30)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(v)
	for l in [title, body]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color("ff3b46"))
	body.add_theme_font_size_override("font_size", 30)
	ok.text = "تابع المشهد  ▶"
	ok.add_theme_font_size_override("font_size", 36)
	ok.pressed.connect(next)
	v.add_child(ok)
	journal.add_theme_font_size_override("font_size", 28)
	journal.position = Vector2(440, 12)
	journal.pressed.connect(open_journal)
	add_child(journal)
	place()

func place():
	return # letters are now found inside buildings
	if paper:
		paper.queue_free()
		paper = null
	if found >= LETTERS.size():
		return
	paper = Node3D.new()
	paper.position = spots[found]
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.6, 0.8, 0.08)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("e8d8a8")
	mat.emission_enabled = true
	mat.emission = Color("a07820")
	box.material = mat
	mesh.mesh = box
	mesh.position.y = 1.0
	paper.add_child(mesh)
	var light := OmniLight3D.new()
	light.position.y = 2.0
	light.omni_range = 9.0
	light.light_color = Color("ffd36b")
	paper.add_child(light)
	m.add_child(paper)

func show_page(t: String, s: String):
	title.text = t
	body.text = s
	panel.show()
	journal.hide()
	m.move = Vector2.ZERO
	m.move_id = -1
	m.look_id = -1
	get_tree().paused = true

func ask(t: String, s: String, options: Array, done: Callable):
	show_page(t, s)
	ok.hide()
	var row := VBoxContainer.new()
	ok.get_parent().add_child(row)
	var mixed := options.duplicate()
	mixed.shuffle()
	for o in mixed:
		var b := Button.new()
		b.text = o
		b.add_theme_font_size_override("font_size", 34)
		b.pressed.connect(answer.bind(row, o == options[0], done))
		row.add_child(b)

func answer(row: Node, right: bool, done: Callable):
	row.queue_free()
	ok.show()
	next()
	done.call(right)

func next():
	if not seen:
		page += 1
		if page < INTRO.size():
			show_page(INTRO[page][0], INTRO[page][1])
			return
		seen = true
		save()
	panel.hide()
	get_tree().paused = false

func save():
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(var_to_str({"found": found, "seen": seen}))

func open_journal():
	var s := "المهمة: ابقَ على قيد الحياة وابحث عن أول أثر"
	if found > 0:
		s = "المهمة: " + LETTERS[found - 1][3] + "\n"
		for i in found:
			s += "\n✔ " + LETTERS[i][0]
	show_page("مذكرات الرحلة", s)

func _process(_dt):
	journal.visible = false
	if panel.visible or m.life.intro >= 0.0:
		return
	if not seen:
		show_page(INTRO[0][0], INTRO[0][1])
		return
	journal.text = "📜 %d/%d" % [found, LETTERS.size()]
	if paper == null:
		return
	var d: Vector3 = paper.position - m.player.position
	journal.text += "  •  %d م" % int(Vector2(d.x, d.z).length())
	paper.rotation.y += 0.03
	if Vector2(d.x, d.z).length() < 2.5:
		var l = LETTERS[found]
		found += 1
		save()
		place()
		show_page(l[0], l[2] + "\n\n— GORTH, The Last Human Scientist")
