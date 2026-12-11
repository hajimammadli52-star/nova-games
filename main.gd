extends Control

const Profile = preload("res://profile.gd")
const Rules = preload("res://battle.gd")
const BriefingBoard = preload("res://briefing_board.gd")
const StoryCast = preload("res://data/story_cast.json")
const CampaignVictories = preload("res://data/campaign_victories.json")
const STORY_PORTRAITS := {
	"commander": preload("res://art/characters/story_commander.png"),
	"forester": preload("res://art/characters/story_forester.png"),
	"ferrier": preload("res://art/characters/story_ferrier.png"),
	"engineer": preload("res://art/characters/story_engineer.png"),
	"keeper": preload("res://art/characters/story_keeper.png"),
	"merchant": preload("res://art/characters/story_merchant.png"),
}
const HARBOR_BACKDROP := "res://art/duman_harbor.webp"
const FOREST_BACKDROP := "res://art/forest_ambush.webp"
const HARBOR_SCREENS := ["welcome","map","encounter","result","guild_hall","castle","army","market","harbor_work"]
const INK = Color("#101f28")
const PANEL = Color("#192f38")
const LINE = Color("#41595c")
const MINT = Color("#9ae0bc")
const GOLD = Color("#f4c779")
const ENEMY_TONE = Color("#efac85")
const TEXT = Color("#f4eddb")
const MUTED = Color("#adc4c2")
const UNIT = {"spear":"Nizəçi","archer":"Oxçu","bandit":"Quldur","ranger":"İzçi","mistling":"Duman ruhu"}
const SIGN = {"spear":"◆","archer":"➶","bandit":"✦","ranger":"➶"}

var store = Profile.new()
var web_account
var web_account_callbacks: Array = []
var page = "welcome"
var node_id = "hunt"
var selected = -1
var slot = 0
var notice = ""
var paused = false
var auto_battle := false
var confirming_retreat := false
var showing_finish = false
var automated_delay := .42
var muted = false
var replay_index = 0
var replay_speed = 1
var replay_running = false
var replay_events = []
var replay_return = "journal"
const JOURNAL_PAGE_SIZE := 6
var journal_filter := "all"
var journal_page := 0
var journal_selection := -1
var home: VBoxContainer
var body: HBoxContainer
var sound
var scene_epoch = 0
var tile_nodes = {}
var overlay: Control
var shop_order := ""
var shop_item := ""
var selected_letter := ""
var job_clock: Label
var market_order := {}
var market_quantity := 1
const MARKET_QUANTITIES := [1, 5, 10]

func _ready():
	if ResourceLoader.exists("res://sound.gd"):
		sound = load("res://sound.gd").new()
		add_child(sound)
	_restore_profile()
	if OS.has_feature("web"):
		web_account = JavaScriptBridge.get_interface("DumanAccount")
		if web_account:
			for handler in [_cloud_read_local,_cloud_open_profile]:
				web_account_callbacks.append(JavaScriptBridge.create_callback(handler))
			web_account.attach(web_account_callbacks[0],web_account_callbacks[1])

func _restore_profile() -> void:
	showing_finish = false
	node_id = "hunt"
	var start := "welcome"
	if store.load_game():
		var saved = str(store.state.get("screen","map"))
		if saved in ["result","battle","encounter","army","profile","hero","castle","journal","map","guild_hall","cup","captain","mail","harbor_work","market"]:
			start = saved
		else:
			start = "map"
		if start == "profile": start = "hero"
		node_id = str(store.state.get("point","hunt"))
		if start == "battle" and store.state.battle.is_empty(): start = "map"
		if start == "battle": node_id = str(store.state.battle.get("node_id","hunt"))
		if start == "encounter": node_id = str(store.state.get("selected_node",node_id))
	show_page(start)

func _cloud_profile(uid: String):
	if uid.is_empty():
		return Profile.new()
	var allowed := RegEx.new()
	allowed.compile("^[A-Za-z0-9_-]{1,128}$")
	if not allowed.search(uid):
		return null
	return Profile.new("user://profile-%s.json" % uid)

func _cloud_read_local(args: Array) -> void:
	var account = _cloud_profile(str(args[0]))
	web_account.reply(account.snapshot() if account and account.load_game() else "")

func _cloud_open_profile(args: Array) -> void:
	var uid := str(args[0])
	var raw := str(args[1])
	var account = _cloud_profile(uid)
	if not account or (not raw.is_empty() and not account.import_snapshot(raw)):
		web_account.reply(false)
		return
	store = account
	if not uid.is_empty():
		store.saved.connect(func(snapshot): web_account.onSave(uid,snapshot))
	_restore_profile()
	web_account.reply(true)

func _process(_delta: float) -> void:
	if page != "harbor_work" or not is_instance_valid(job_clock):
		return
	var remaining: int = store.job_remaining()
	if remaining == 0:
		render()
	else:
		job_clock.text = "Qalan vaxt · %d san." % remaining

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree(): back()

func _unhandled_key_input(event):
	if event.is_action_pressed("ui_cancel"):
		back()
		get_viewport().set_input_as_handled()

func back():
	if is_instance_valid(overlay):
		overlay.queue_free()
		overlay = null
	elif page == "battle":
		if showing_finish:
			return
		if confirming_retreat:
			confirming_retreat = false
		else:
			paused = not paused
		render()
	elif page == "result": leave_result()
	elif page == "replay": return_from_replay()
	elif page in ["army","harbor_work","market"]: go("castle")
	elif page in ["captain","mail"]: go("hero")
	elif page == "encounter": leave_encounter()
	elif page not in ["welcome","map"]: go("map")

func go(next, encounter_id: String = ""):
	if not store.set_screen(next, encounter_id):
		notice = store.last_error
		render()
		return
	if not encounter_id.is_empty():
		node_id = encounter_id
	show_page(next)

func show_page(next):
	shop_order = ""
	market_order = {}
	page = next
	notice = ""
	selected = -1
	replay_running = false
	paused = false
	auto_battle = false
	confirming_retreat = false
	render()

func box(color, border = LINE, radius = 9, padding = 10):
	var b = StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = border
	b.set_border_width_all(1)
	b.set_corner_radius_all(radius)
	b.content_margin_left = padding
	b.content_margin_right = padding
	b.content_margin_top = padding * 0.6
	b.content_margin_bottom = padding * 0.6
	return b

func label(parent, value, font_size=18, tone=TEXT, wrap=false):
	var l = Label.new()
	l.text = str(value)
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",tone)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func btn(parent, title, id, fn, accent=false, disabled=false):
	var v = Button.new()
	v.text = title
	v.set_meta("action_id",id)
	v.disabled = disabled
	v.custom_minimum_size.y = 38
	v.add_theme_font_size_override("font_size",17)
	v.add_theme_color_override("font_color",INK if accent else TEXT)
	v.add_theme_color_override("font_hover_color",TEXT)
	v.add_theme_color_override("font_pressed_color",TEXT)
	v.add_theme_color_override("font_disabled_color",MUTED.darkened(0.15))
	v.add_theme_stylebox_override("normal",box(GOLD if accent else PANEL,GOLD if accent else LINE,7,12))
	v.add_theme_stylebox_override("hover",box(Color("#38565a"),MINT,7,12))
	v.add_theme_stylebox_override("pressed",box(Color("#27604e"),MINT,7,12))
	v.add_theme_stylebox_override("disabled",box(INK,LINE.darkened(0.3),7,12))
	parent.add_child(v)
	v.pressed.connect(fn)
	return v

func find_meta(id):
	for child in find_children("*","Button",true,false):
		if child.get_meta("action_id","") == id: return child
	return null

func vbox(parent,gap=6):
	var c = VBoxContainer.new()
	c.add_theme_constant_override("separation",gap)
	parent.add_child(c)
	return c

func row(parent,gap=8):
	var c = HBoxContainer.new()
	c.add_theme_constant_override("separation",gap)
	parent.add_child(c)
	return c

func card(parent, weight=1.0, scrollable=true):
	var c = PanelContainer.new()
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = weight
	c.add_theme_stylebox_override("panel",box(Color("#172c34ed"),LINE,12,15))
	parent.add_child(c)
	if not scrollable:
		c.size_flags_vertical = SIZE_SHRINK_CENTER
		return vbox(c,8)
	var sc = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c.add_child(sc)
	var inner = vbox(sc,8)
	inner.size_flags_horizontal = SIZE_EXPAND_FILL
	return inner

func title(p, small, heading):
	label(p,small.to_upper(),13,MINT)
	label(p,heading,28,TEXT,true)

func is_forest_scene() -> bool:
	match page:
		"encounter": return node_id == "forest"
		"battle": return store.state.battle.get("node_id") == "forest"
		"result": return store.state.result.get("node") == "forest"
	return false

func render():
	job_clock = null
	scene_epoch += 1
	tile_nodes.clear()
	var forest := is_forest_scene()
	if sound:
		var track := "forest" if forest else ("harbor" if page in HARBOR_SCREENS else "")
		sound.set_ambience(track,-8.0 if page == "battle" else 0.0)
	for c in get_children():
		if c != sound:
			remove_child(c)
			c.queue_free()
	var base = ColorRect.new()
	base.color = INK
	add_child(base)
	base.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if page in HARBOR_SCREENS or forest:
		var art = TextureRect.new()
		var backdrop := FOREST_BACKDROP if forest else HARBOR_BACKDROP
		art.name = "LocationBackdrop"
		art.texture = load(backdrop if ResourceLoader.exists(backdrop) else "res://art/harbor.png")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.modulate = Color.WHITE if page == "welcome" else Color(0.69,0.77,0.79)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		base.add_child(art)
		art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var frame = MarginContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:
		frame.add_theme_constant_override("margin_"+edge,12 if page=="battle" else 18)
	home = vbox(frame,8)
	if page != "welcome":
		var head = row(home,8)
		var brand = label(head,"◈  DUMAN LİMANI",18,GOLD)
		brand.size_flags_horizontal = SIZE_EXPAND_FILL
		label(head,"%s   ·   Sv. %d   ·   %d XP   ·   %d qızıl" % [store.state.name,store.level(),store.state.xp,store.state.gold],16,TEXT)
		btn(head,"Səs %s" % ("−" if muted else "+"),"mute",toggle_sound)
	body = row(home,12)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	match page:
		"welcome": welcome()
		"map": map_screen()
		"encounter": encounter()
		"castle": castle()
		"harbor_work": harbor_work()
		"market": market()
		"guild_hall": guild_hall()
		"cup": cup()
		"captain": captain()
		"mail": mailbox()
		"army": army()
		"hero": hero()
		"journal": journal()
		"battle": battle_screen()
		"result": result_screen()
		"replay": replay()
	if notice != "" and page != "battle": label(home,notice,16,GOLD,true)
	if page in ["map","castle","hero","journal"]:
		var nav = row(home)
		for pair in [["map","Xəritə"],["castle","Qala"],["hero","Qəhrəman"],["journal","Jurnal"]]:
			var b = btn(nav,pair[1],pair[0],go.bind(pair[0]),page==pair[0])
			b.size_flags_horizontal = SIZE_EXPAND_FILL

func toggle_sound():
	muted = not muted
	if sound: sound.muted = muted
	render()

func welcome():
	var c = card(body,0.72,false)
	var space = Control.new()
	space.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(space)
	var heading: Label = label(c,"Duman Limanı",38,GOLD,true)
	heading.custom_minimum_size.y = 65
	label(c,"Qəhrəmanın adı",16,MINT)
	var name_field = LineEdit.new()
	name_field.name = "HeroName"
	name_field.max_length = 24
	name_field.placeholder_text = "Adını yaz"
	name_field.custom_minimum_size.y = 46
	c.add_child(name_field)
	btn(c,"Səfərə başla","create",func():
		var chosen = name_field.text.strip_edges()
		if chosen.is_empty():
			name_field.placeholder_text = "Davam etmək üçün ad yaz"
			name_field.grab_focus()
			return
		store.create_profile(chosen)
		go("army"),true)

func map_screen():
	campaign_route(card(body,1.15))
	var m = card(body)
	title(m,"Liman meydanı","Qarşılaşmalar")
	btn(m,"Liman gildiyası","guild_hall",go.bind("guild_hall"))
	btn(m,"Mayak kuboku","cup",go.bind("cup"))
	for n in store.nodes():
		if n.mode not in ["hunt","campaign","daily","guild","tournament"]:
			node_button(m,n)
	if not OS.has_feature("web"):
		btn(m,"Şəbəkə lobbisi","network",open_network)

func campaign_route(panel: VBoxContainer) -> void:
	title(panel,"Sahil xəritəsi","Kampaniya yolu")
	var flags: Array = store.state.flags
	var key := "herb_key" in flags
	var ticket := "ship_ticket" in flags
	var supplies := "Bitki açarı %s  ·  Gəmi bileti %s" % ["✓" if key else "○", "✓" if ticket else "○"]
	label(panel,supplies,16,TEXT,true).set_meta("campaign_supplies", true)
	var next_nodes := store.campaign_next()
	var next_ids := PackedStringArray()
	for destination in next_nodes:
		next_ids.append(destination.id)
	var route = vbox(panel,2)
	campaign_route_node(route,"hunt",next_ids)
	var crossing := "hunt" in flags
	campaign_route_line(route,"fork",crossing,crossing)
	var branches = row(route,8)
	campaign_route_node(branches,"forest",next_ids)
	campaign_route_node(branches,"coast",next_ids)
	campaign_route_line(route,"merge",key,ticket)
	campaign_route_node(route,"fort",next_ids)
	campaign_route_line(route,"straight","harbor_free" in flags)
	campaign_route_node(route,"patrol",next_ids)
	if not next_nodes.is_empty():
		var names := PackedStringArray()
		for destination in next_nodes:
			names.append(destination.name)
		label(panel,"Növbəti · " + " / ".join(names),16,MINT,true).set_meta("campaign_hint", true)
	elif store.state.guild:
		label(panel,"Gündəlik keşik gildiyadadır.",16,MINT,true).set_meta("campaign_hint", true)
	else:
		var blocked_id := "guild" if "hunt" in flags else "hunt"
		label(panel,store.requirement(blocked_id),16,MUTED,true).set_meta("campaign_hint", true)

func campaign_route_node(parent: Container, id: String, next_ids: PackedStringArray) -> void:
	var encounter: Dictionary = store.node(id)
	var complete: bool = store.campaign_complete(encounter)
	var reason: String = store.requirement(id)
	var marker := "✓" if complete else ("→" if reason.is_empty() else "○")
	var control: Button = btn(parent,marker + "  " + encounter.name,"node_" + id,open_node.bind(id),id in next_ids)
	control.size_flags_horizontal = SIZE_EXPAND_FILL
	control.add_theme_font_size_override("font_size",16)
	control.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	control.tooltip_text = "Tamamlandı" if complete else ("Açıqdır" if reason.is_empty() else reason)
	control.set_meta("campaign_status","complete" if complete else ("available" if reason.is_empty() else "locked"))

func campaign_route_line(parent: VBoxContainer, segment: String, left_open: bool, right_open: bool = false) -> void:
	var connector := Control.new()
	connector.custom_minimum_size.y = 17
	connector.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(connector)
	connector.resized.connect(connector.queue_redraw)
	connector.draw.connect(func():
		var middle := connector.size.x * 0.5
		var height := connector.size.y
		var left_color := MINT if left_open else LINE
		var right_color := MINT if right_open else LINE
		if segment == "straight":
			connector.draw_line(Vector2(middle,0),Vector2(middle,height),left_color,2,true)
			return
		var half := height * 0.5
		var joint := Vector2(middle,half)
		var arm_y := height if segment == "fork" else 0.0
		var left_x := middle * 0.5 - 2
		var right_x := connector.size.x - left_x
		connector.draw_polyline(PackedVector2Array([Vector2(left_x,arm_y),Vector2(left_x,half),joint]),left_color,2,true)
		connector.draw_polyline(PackedVector2Array([Vector2(right_x,arm_y),Vector2(right_x,half),joint]),right_color,2,true)
		connector.draw_line(joint,Vector2(middle,height - arm_y),MINT if left_open and right_open else LINE,2,true)
	)

func open_network(to_market: bool = false):
	if ResourceLoader.exists("res://net/network_screen.gd"):
		overlay = load("res://net/network_screen.gd").new()
		overlay.sound = sound
		overlay.market_open = to_market
		add_child(overlay)

func node_button(c,n):
	var open = store.available(n.id)
	var hint = "" if open else "  ·  "+str(store.requirement(n.id))
	var complete: bool = store.campaign_complete(n)
	var mark := "✓  " if complete else ""
	btn(c,mark+str(n.name)+hint,"node_"+n.id,open_node.bind(n.id),open and n.id=="hunt" and not complete)

func open_node(id):
	go("encounter", id)

func encounter():
	var encounter_data: Dictionary = store.node(node_id)
	var preview := build_encounter(encounter_data, 1)
	var briefing = card(body)
	title(briefing,"Xəritə nöqtəsi",encounter_data.name)
	var forest: bool = node_id == "forest"
	if forest:
		var vista := TextureRect.new()
		vista.name = "ForestVista"
		vista.texture = load(FOREST_BACKDROP)
		vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vista.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		vista.custom_minimum_size.y = 190
		vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
		briefing.add_child(vista)
	var portrait_size := Vector2(108,106) if forest else Vector2(78,86)
	story_dialogue(briefing,encounter_data.get("speaker", ""),encounter_data.dialogue,17,portrait_size)
	if not forest:
		show_briefing_board(briefing,preview)

	var info = card(body)
	title(info,"Kəşfiyyat","Döyüşə hazırlıq")
	label(info,"Mükafat   ·   %d XP   /   %d qızıl" % [encounter_data.xp,encounter_data.gold],18,GOLD)
	var requirement: String = store.requirement(node_id)
	if not requirement.is_empty():
		label(info,requirement,17,MUTED,true)
	var navigation = row(info)
	var back_label: String = {"guild":"Gildiyaya qayıt","daily":"Gildiyaya qayıt","tournament":"Kuboka qayıt"}.get(encounter_data.mode,"Xəritəyə qayıt")
	btn(navigation,"Dəstələri yerləşdir","encounter_start",start_encounter,true,not requirement.is_empty()).size_flags_horizontal = SIZE_EXPAND_FILL
	btn(navigation,back_label,"back",leave_encounter).size_flags_horizontal = SIZE_EXPAND_FILL
	if forest:
		show_briefing_board(info,preview)
	if node_id == "season":
		var progress: Dictionary = store.state.season
		label(info,"Tədbir səviyyəsi %d · %d xal · ən yaxşı %d" % [progress.level, progress.points, progress.best],16,TEXT,true)
	if not preview.walls.is_empty():
		var siege := int(preview.get("siege_charges",0))
		var details := "%d dağıdıla bilən barrikada" % preview.walls.size()
		if siege > 0:
			details += " · Mancanaq %d atış" % siege
		label(info,details,16,MUTED,true)
	briefing_roster(info,preview,"Müttəfiq dəstələr",0,MINT)
	briefing_roster(info,preview,"Düşmən dəstələri",1,ENEMY_TONE)

func show_briefing_board(panel: VBoxContainer, preview: Dictionary) -> void:
	label(panel,"Meydan",17,GOLD)
	var board := BriefingBoard.new()
	board.name = "BriefingBoard"
	board.layout = preview
	board.custom_minimum_size.y = 176
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(board)
	label(panel,"● Müttəfiq  ·  ◆ Rəqib  ·  × Maneə  ·  ▣ Barrikada",14,MUTED,true)

func briefing_roster(parent: VBoxContainer, preview: Dictionary, heading: String, team: int, tone: Color) -> void:
	label(parent,heading,17,tone)
	for unit in preview.units:
		if unit.team != team:
			continue
		var entry = row(parent,6)
		entry.set_meta("briefing_unit",int(unit.id))
		var portrait := TextureRect.new()
		portrait.texture = Tile.portrait(unit.type)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(36,36)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		entry.add_child(portrait)
		var unit_name: String = Rules.DEFINITIONS.data[unit.type].label
		var role := "%d atış" % unit.shots if unit.shots > 0 else "yaxın döyüş"
		label(entry,"%s ×%d  ·  %d HP  ·  %s" % [unit_name,Rules.count(unit),unit.hp,role],16,TEXT,true).size_flags_horizontal = SIZE_EXPAND_FILL
	if preview.units.all(func(unit): return unit.team != team):
		label(parent,"Dəstə yoxdur.",16,MUTED,true)

func story_dialogue(parent: VBoxContainer, speaker: String, message: String, font_size: int, portrait_size := Vector2(112, 126)) -> void:
	var character: Dictionary = StoryCast.data.get(speaker, {})
	if character.is_empty():
		label(parent,message,font_size,TEXT,true)
		return
	var content = row(parent, 12)
	content.set_meta("story_speaker", speaker)
	var portrait := TextureRect.new()
	portrait.texture = STORY_PORTRAITS.get(speaker)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = portrait_size
	portrait.size_flags_vertical = SIZE_SHRINK_BEGIN
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(portrait)
	var dialogue = vbox(content, 5)
	dialogue.size_flags_horizontal = SIZE_EXPAND_FILL
	label(dialogue,character.name,21,GOLD,true)
	label(dialogue,character.role,15,MINT,true)
	label(dialogue,message,font_size,TEXT,true)

func leave_encounter() -> void:
	match store.node(node_id).mode:
		"guild", "daily": go("guild_hall")
		"tournament": go("cup")
		_: go("map")

func cup() -> void:
	var panel = card(body)
	title(panel, "Liman meydanı", "Mayak kuboku")
	for n in store.nodes():
		if n.mode != "tournament":
			continue
		var completed: bool = n.id in store.state.flags
		var description: String = "✓  " + n.name if completed else n.name
		btn(panel,description,"node_" + n.id,open_node.bind(n.id),store.available(n.id),completed)
		if not completed and not store.available(n.id):
			label(panel,store.requirement(n.id),16,MUTED,true)
	var details = card(body)
	title(details, "Üç mərhələ", "Kubok yolu")
	label(details,"Hər mərhələdə qələbə növbətini açır. Məğlub olanda həmin mərhələni təkrar oynaya bilərsən.",17,TEXT,true)
	if "cup_final" in store.state.flags:
		label(details,"Mayak kubokunu qazandın.",21,GOLD,true)
	btn(details,"Xəritəyə qayıt","back",go.bind("map"))

func guild_hall() -> void:
	var admission: Dictionary = store.node("guild")
	var membership = card(body)
	title(membership, "Liman meydanı", "Liman gildiyası")
	var member: bool = store.state.guild
	label(membership, "Gildiya üzvüsən" if member else "Üzvlüyə qəbul", 22, GOLD)
	if not member:
		label(membership, "Səviyyə %d-ə çat və qəbul döyüşünü qazan." % admission.level, 18, TEXT, true)
		var required: String = store.requirement(admission.id)
		if not required.is_empty():
			label(membership, required, 17, MUTED, true)
		btn(membership, admission.name, "node_guild", open_node.bind(admission.id), true, not required.is_empty())
	btn(membership, "Xəritəyə qayıt", "back", go.bind("map"))
	var contracts = card(body)
	title(contracts, "Gündə bir qələbə", "Gündəlik tapşırıqlar")
	if not member:
		label(contracts, "Tapşırıqlar qəbul döyüşündən sonra açılır.", 18, MUTED, true)
		return
	if store.daily_complete():
		label(contracts, "Bugünkü tapşırıq tamamlandı.", 18, MINT, true)
		label(contracts, "Növbəti seçim saat 00:00 UTC-də açılır.", 16, MUTED, true)
	for task in store.nodes():
		if task.mode == "daily":
			btn(contracts, str(task.name), "node_" + task.id, open_node.bind(task.id), true, not store.available(task.id))
			label(contracts, "%d XP · %d qızıl" % [task.xp, task.gold], 16, GOLD)
			label(contracts, task.dialogue, 16, MUTED, true)

func castle():
	var c = card(body)
	title(c,"Qarnizon","Sahil qalası")
	btn(c,"Ordu yığımı","army",go.bind("army"),true)
	btn(c,"Oxçu qülləsi tik · 30 qızıl","build",perform.bind(store.build))
	var recruit_label: String = Rules.DEFINITIONS.data[store.faction().recruit].label
	btn(c,recruit_label + " çağır · 10 qızıl","recruit",perform.bind(store.recruit))
	btn(c,"Liman gildiyası","guild_hall",go.bind("guild_hall"))
	btn(c,"İş və resurslar","harbor_work",go.bind("harbor_work"))
	btn(c,"Liman bazarı","market",go.bind("market"))
	var d = card(body)
	title(d,"Şəhər dükanı","Təchizat")
	if not shop_order.is_empty():
		var item: Dictionary = Profile.WORLD.data.items[shop_item]
		label(d, item.name, 19, GOLD)
		btn(d,"Alışı təsdiqlə · %d qızıl" % item.price,"confirm_buy",buy_order.bind(shop_order),true)
		btn(d,"Ləğv et","cancel_buy",cancel_order)
		return
	for key in ["longbow", "harbor_coat", "beacon_badge"]:
		var item: Dictionary = Profile.WORLD.data.items[key]
		var attribute: String = {"əl":"ranged", "zireh":"defense", "nişan":"mana"}[item.slot]
		var stat: String = {"ranged":"Uzaq hücum", "defense":"Müdafiə", "mana":"Başlanğıc mana"}[attribute]
		var difference: int = int(item[attribute]) - store.equipment_bonus(item.slot, attribute)
		label(d,"%s · %s yuvası · %s +%d (%+d)" % [item.name, item.slot, stat, item[attribute], difference],17,TEXT,true)
		btn(d,"%s al · %d qızıl" % [item.name, item.price],"buy" if key == "longbow" else "buy_" + key,prepare_order.bind(key))
		if key in store.state.bag:
			btn(d,"Sat · %d qızıl" % item.sale,"sell" if key == "longbow" else "sell_" + key,perform.bind(store.sell.bind(key)))

func prepare_order(item: String) -> void:
	shop_order = Crypto.new().generate_random_bytes(16).hex_encode()
	shop_item = item
	render()

func harbor_work() -> void:
	var shifts = card(body)
	title(shifts,"Liman idarəsi","İş və resurslar")
	var job: Dictionary = store.active_job()
	var economy: Dictionary = Profile.WORLD.data.harbor_economy
	if job.is_empty():
		for key in economy.jobs:
			var definition: Dictionary = economy.jobs[key]
			var reward: String = ("%d qızıl" % definition.gold) if definition.has("gold") else (
				"%s ×%d" % [economy.materials[definition.material].name, store.job_yield(key)])
			btn(shifts,definition.name,"job_" + key,perform.bind(store.start_job.bind(key)))
			label(shifts,"%d san. · %s" % [definition.seconds,reward],16,MINT,true)
	else:
		label(shifts,economy.jobs[job.key].name,20,GOLD,true)
		var remaining: int = store.job_remaining()
		if remaining == 0:
			btn(shifts,"Qazancı al","job_claim",perform.bind(store.claim_job.bind(job.id)),true)
		else:
			job_clock = label(shifts,"Qalan vaxt · %d san." % remaining,18,MINT,true)
			label(shifts,"Vaxt oyun bağlıykən də keçir.",16,MUTED,true)
	btn(shifts,"Qalaya qayıt","back",go.bind("castle"))
	var supplies = card(body)
	title(supplies,"Liman","Anbar")
	label(supplies,"Ağac ×%d  ·  Filiz ×%d" % [store.material_count("wood"),store.material_count("ore")],19,GOLD,true)
	if "storehouse" in store.state.buildings:
		label(supplies,"Anbar tikilib. Yeni toplama işlərində +%d resurs." % economy.storehouse.gather_bonus,17,MINT,true)
	else:
		var cost: Dictionary = economy.storehouse
		label(supplies,"Tələb · %d qızıl, %d ağac, %d filiz" % [cost.gold,cost.wood,cost.ore],17,TEXT,true)
		label(supplies,"Toplama işlərindən +%d resurs." % cost.gather_bonus,16,MUTED,true)
		btn(supplies,"Anbar tik","build_storehouse",perform.bind(store.build_storehouse))
	btn(supplies,"Liman bazarı","market",go.bind("market"))

func market() -> void:
	var goods = card(body)
	label(goods,"Liman bazarı",28,TEXT,true)
	var materials: Dictionary = Profile.WORLD.data.harbor_economy.materials
	var details = card(body)
	if not market_order.is_empty():
		var item: Dictionary = materials[market_order.key]
		title(details,"Sifariş","Alışı təsdiqlə" if market_order.direction == "buy" else "Satışı təsdiqlə")
		label(details,"%s ×%d · %d qızıl" % [item.name,market_order.quantity,int(item[market_order.direction]) * int(market_order.quantity)],18,GOLD,true)
		btn(details,"Təsdiqlə","market_confirm",confirm_market_order.bind(market_order.id),true)
		btn(details,"Ləğv et","market_cancel",cancel_market_order)
	else:
		var merchant: Dictionary = StoryCast.data.merchant
		var counter = row(details,6)
		var portrait := TextureRect.new()
		portrait.texture = STORY_PORTRAITS.merchant
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(152,144)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.name = "HarborMerchant"
		counter.add_child(portrait)
		var identity = vbox(counter,2)
		identity.size_flags_horizontal = SIZE_EXPAND_FILL
		identity.size_flags_vertical = SIZE_SHRINK_CENTER
		label(identity,merchant.name,26,GOLD,true)
		label(identity,merchant.role,15,MINT,true)
		var amounts = OptionButton.new()
		amounts.custom_minimum_size.y = 40
		for amount in MARKET_QUANTITIES:
			amounts.add_item("%d ədəd" % amount)
		amounts.select(MARKET_QUANTITIES.find(market_quantity))
		amounts.item_selected.connect(select_market_quantity)
		details.add_child(amounts)
		if not OS.has_feature("web"):
			btn(details,"Oyunçulararası bazar","online_market",open_network.bind(true))
	for key in materials:
		var item: Dictionary = materials[key]
		var stock: int = store.material_count(key)
		label(goods,"%s · səndə %d" % [item.name,stock],20,GOLD)
		var actions = row(goods,6)
		var buying := int(item.buy) * market_quantity
		var selling := int(item.sell) * market_quantity
		btn(actions,"Al · %d qızıl" % buying,"market_buy_" + key,prepare_market_order.bind(key,"buy"),false,
			not market_order.is_empty() or store.state.gold < buying).size_flags_horizontal = SIZE_EXPAND_FILL
		btn(actions,"Sat · %d qızıl" % selling,"market_sell_" + key,prepare_market_order.bind(key,"sell"),false,
			not market_order.is_empty() or stock < market_quantity).size_flags_horizontal = SIZE_EXPAND_FILL
	btn(goods,"Qalaya qayıt","back",go.bind("castle"))

func select_market_quantity(index: int) -> void:
	market_quantity = MARKET_QUANTITIES[index]
	render()

func prepare_market_order(key: String, direction: String) -> void:
	market_order = {"key":key,"direction":direction,"quantity":market_quantity,
		"id":Crypto.new().generate_random_bytes(16).hex_encode()}
	render()

func cancel_market_order() -> void:
	market_order = {}
	render()

func confirm_market_order(id: String) -> void:
	if market_order.get("id","") == id:
		var order := market_order
		market_order = {}
		perform(store.trade_material.bind(order.key,order.direction,order.quantity,id))

func cancel_order() -> void:
	shop_order = ""
	render()

func buy_order(order_id: String) -> void:
	if shop_order == order_id:
		shop_order = ""
		perform(store.buy.bind(shop_item, order_id))

func perform(fn):
	var ok = fn.call()
	notice = "Tamamlandı" if ok else str(store.last_error)
	render()

func army():
	var c = card(body,1.2)
	title(c,"Qarnizon","Ordu yığımı")
	var stacks = store.state.army
	slot = clampi(slot,0,maxi(0,stacks.size()-1))
	for i in stacks.size():
		var s = stacks[i]
		btn(c,"%s ×%d" % [UNIT.get(s.type,s.type),s.count],"slot_%d"%i,pick_slot.bind(i),slot==i)
	var d = card(body)
	title(d,"%d / 7 dəstə"%stacks.size(), str(Rules.DEFINITIONS.data[stacks[slot].type].label) if not stacks.is_empty() else "Sıralanma")
	if not stacks.is_empty():
		var stack: Dictionary = stacks[slot]
		var definition: Dictionary = Rules.DEFINITIONS.data[stack.type]
		var details = row(d, 10)
		var model_path := "res://art/characters/showcase_%s.png" % stack.type
		var texture: Texture2D = load(model_path) if ResourceLoader.exists(model_path) else Tile.portrait(stack.type)
		if texture != null:
			var portrait := TextureRect.new()
			portrait.texture = texture
			portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			portrait.custom_minimum_size = Vector2(136,122)
			portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait.name = "ArmyShowcase"
			details.add_child(portrait)
		var stats = vbox(details, 3)
		stats.size_flags_horizontal = SIZE_EXPAND_FILL
		label(stats, "%d döyüşçü · %d ümumi HP" % [stack.count, stack.count * definition.hp], 16, TEXT, true)
		label(stats, "Hücum %d · Müdafiə %d · Zərər %d–%d" % [definition.attack, definition.defense, definition.base[0], definition.base[1]], 15, MUTED, true)
		label(d, "Hərəkət %d · Təşəbbüs %d · Atış %d" % [definition.speed, definition.initiative, definition.shots], 15, MUTED, true)
		var start_cell := Rules.default_cell(slot, 0)
		label(d, "Başlanğıc mövqeyi · sıra %d, sütun %d" % [floori(float(start_cell) / Rules.COLS) + 1, start_cell % Rules.COLS + 1], 15, MINT, true)
		var order = row(d)
		btn(order, "↑ Yuxarı", "army_up", move_army_slot.bind(-1), false, slot == 0).size_flags_horizontal = SIZE_EXPAND_FILL
		btn(order, "↓ Aşağı", "army_down", move_army_slot.bind(1), false, slot + 1 == stacks.size()).size_flags_horizontal = SIZE_EXPAND_FILL
		var amount = SpinBox.new()
		amount.min_value=1
		amount.max_value=maxi(1,int(stacks[slot].count)-1)
		amount.value=mini(3,int(amount.max_value))
		amount.custom_minimum_size.y=38
		d.add_child(amount)
		btn(d,"Dəstəni böl","split",func(): perform(store.split_stack.bind(slot,int(amount.value))))
		btn(d,"Eyni dəstələri birləşdir","merge",merge)
	btn(d,"Ordunu təsdiqlə","army_confirm",confirm_army,true)

func confirm_army() -> void:
	if store.confirm_army():
		show_page("map")
	else:
		notice = store.last_error
		render()

func move_army_slot(direction: int) -> void:
	var new_slot := int(slot) + direction
	if store.move_stack(slot, new_slot):
		slot = new_slot
		notice = ""
	else:
		notice = store.last_error
	render()

func pick_slot(i):
	slot=i
	render()

func merge():
	for i in store.state.army.size():
		if slot!=i and store.state.army[slot].type==store.state.army[i].type:
			if store.merge_stacks(slot, i):
				if i < slot:
					slot -= 1
				notice = "Tamamlandı"
			else:
				notice = store.last_error
			render()
			return
	notice="Birləşdirmək üçün eyni tipli ikinci dəstə lazımdır."
	render()

func hero():
	var c = card(body)
	title(c,"Limanın müdafiəçisi",store.state.name)
	label(c,"Səviyyə %d   ·   %d XP"%[store.level(),store.state.xp],22,GOLD)
	var next_xp: int = store.next_level_xp()
	if next_xp > 0:
		label(c,"Növbəti səviyyəyə %d XP qalıb" % (next_xp - int(store.state.xp)),16,MUTED)
	for slot in ["əl", "zireh", "nişan"]:
		var current: String = store.equipped_item(slot)
		var condition := ""
		if not current.is_empty():
			condition = " · %d/%d" % [store.durability(current), Profile.WORLD.data.items[current].durability]
		label(c,"%s · %s%s" % [slot.capitalize(), item_name(current), condition],18)
		if not current.is_empty():
			btn(c,"Çıxar","unequip" if slot == "əl" else "unequip_" + slot,perform.bind(store.equip.bind("",slot)))
	btn(c,"Fraksiya və istedadlar","captain",go.bind("captain"))
	var read: Array = store.state.get("mail_read", [])
	var unread: int = store.mail().filter(func(letter): return letter.id not in read).size()
	btn(c,"Poçt · %d yeni" % unread,"mail",go.bind("mail"))
	var d=card(body)
	title(d,"Qəhrəman","Çanta")
	if store.state.bag.is_empty(): label(d,"Çanta boşdur.",18,MUTED)
	var shown=[]
	for key in store.state.bag:
		if key in shown: continue
		shown.append(key)
		var maximum: int = Profile.WORLD.data.items[key].durability
		var remaining: int = store.durability(key)
		btn(d,"%s · %d/%d" % [item_name(key),remaining,maximum],"equip_"+str(key),perform.bind(store.equip.bind(key)),true,remaining == 0)
		var price: int = store.repair_price(key)
		if price > 0:
			btn(d,"Təmir et · %d qızıl" % price,"repair_"+str(key),perform.bind(store.repair.bind(key)),false,store.state.gold < price)

func captain() -> void:
	var factions = card(body)
	title(factions,"Qəhrəman","Fraksiya")
	for key in Profile.WORLD.data.factions:
		var option: Dictionary = Profile.WORLD.data.factions[key]
		var active: bool = key == store.state.get("faction","harbor")
		btn(factions,option.name,"faction_" + key,perform.bind(store.select_faction.bind(key)),active,
			active or store.level() < int(option.level))
		label(factions,option.description + (" · Səviyyə %d" % option.level if store.level() < int(option.level) else ""),16,MUTED,true)
	var talents = card(body)
	title(talents,"Qəhrəman","İstedadlar")
	for key in Profile.WORLD.data.talents:
		var option: Dictionary = Profile.WORLD.data.talents[key]
		var active: bool = key == store.state.get("talent","")
		btn(talents,option.name,"talent_" + key,perform.bind(store.select_talent.bind(key)),active,
			active or store.level() < int(option.level))
		label(talents,option.description + (" · Səviyyə %d" % option.level if store.level() < int(option.level) else ""),16,MUTED,true)
	btn(talents,"Qəhrəmana qayıt","back",go.bind("hero"))

func mailbox() -> void:
	var inbox = card(body)
	title(inbox,"Qəhrəman","Liman poçtu")
	var letter_panel = card(body)
	var opened: Dictionary = {}
	for letter in store.mail():
		var unread: bool = letter.id not in store.state.get("mail_read", [])
		btn(inbox,("●  " if unread else "") + letter.title,"letter_" + letter.id,open_letter.bind(letter.id),selected_letter == letter.id)
		if selected_letter == letter.id:
			opened = letter
	if opened.is_empty():
		label(letter_panel,"Oxumaq üçün məktub seç.",17,MUTED,true)
	else:
		title(letter_panel,"Liman məktubu",opened.title)
		story_dialogue(letter_panel,opened.get("speaker", ""),opened.body,18)
	btn(letter_panel,"Qəhrəmana qayıt","back",go.bind("hero"))

func open_letter(id: String) -> void:
	if store.read_letter(id):
		selected_letter = id
		render()

func item_name(key: String) -> String:
	return str(Profile.WORLD.data.items.get(key, {}).get("name", key if key else "Boş"))

var spell_mode=false
const Tile = preload("res://tile.gd")

func build_encounter(encounter_data: Dictionary, seed_value: int) -> Dictionary:
	var opts = {
		"bow_bonus": store.bow_bonus(),
		"hero_defense": store.equipment_bonus("zireh", "defense") + store.talent_bonus("defense"),
		"hero_mana": store.equipment_bonus("nişan", "mana") + store.talent_bonus("mana"),
		"season_level": store.state.season.level,
	}
	if encounter_data.id == "duel":
		opts.mana = 4
	return Rules.encounter(encounter_data, store.state.army, seed_value, opts)

func start_encounter():
	if not store.available(node_id): return
	var b := build_encounter(store.node(node_id),randi_range(1,2147483600))
	b.phase = "deployment"
	if not store.persist_battle(b):
		notice = store.last_error
		render()
		return
	page="battle"
	auto_battle = false
	selected=-1
	notice=""
	spell_mode=false
	render()

func battle_screen():
	var b=store.state.battle
	if b.is_empty(): return
	if b.outcome != "":
		if showing_finish:
			draw_board(b, {}, false, {}, false)
			var summary = card(body)
			title(summary, "Döyüş", "Son zərbə")
			show_last_exchange(summary,b.events)
		else:
			call_deferred("resolve_battle")
		return
	var deployment=b.get("phase","active")=="deployment"
	var u=Rules.active(b)
	var targets := {}
	if deployment and not paused:
		targets = deployment_targets(b)
	elif not deployment and not paused and u.team == 0 and not auto_battle:
		for action in Rules.legal(b):
			if action.target >= 0 and (action.action == "spell") == spell_mode:
				targets[int(action.target)] = action.action
	var attack_preview: Dictionary = Rules.preview(b,{"action":"attack","target":selected}) if targets.get(selected) == "attack" else {}
	var approaching: bool = attack_preview.has("approach")
	if approaching:
		targets[selected] = "charge"
	draw_board(b, u, deployment, targets, true,attack_preview.get("route",[]),int(attack_preview.get("approach",-1)))
	var c=card(body)
	if paused:
		if confirming_retreat:
			title(c,"Döyüşün sonu","Geri çəkilmək istəyirsən?")
			label(c,"Döyüş bitəcək. Qızıl və XP verilməyəcək.",17,TEXT,true)
			btn(c,"Ləğv et","cancel_retreat",back,true)
			btn(c,"Geri çəkil","confirm_retreat",retreat.bind(str(b.id)))
		else:
			title(c,"Döyüş saxlanıb","Pauza")
			btn(c,"Davam et","resume",back,true)
			if OS.has_feature("web"):
				label(c,"Saxlanmış oyuna qayıtmaq üçün bu ünvanı eyni brauzerdə yenidən aç.",15,MUTED,true)
			else:
				btn(c,"Saxla və çıx","quit",func():get_tree().quit())
			btn(c,"Geri çəkil","retreat",show_retreat)
		if not notice.is_empty():
			label(c,notice,16,GOLD,true)
		return
	if b.has("wave"):
		label(c, "Dalğa %d / %d" % [b.wave, b.total_waves], 16, GOLD)
	if deployment:
		title(c,"İlk iki sütun","Yerləşdirmə")
		btn(c,"Döyüşü başlat","deploy_start",activate_battle,true)
		deployment_roster(c,b)
	else:
		var side := "Müttəfiq" if u.team == 0 else "Rəqib"
		title(c,"Növbə %d · %s" % [int(b.activations) + 1,side],Rules.DEFINITIONS.data[u.type].label)
		label(c,"%d döyüşçü  ·  %d HP  ·  %d atış"%[Rules.count(u),u.hp,u.shots],16,TEXT,true)
		var effects := PackedStringArray()
		if u.guard:
			effects.append("Müdafiə")
		if u.poison > 0:
			effects.append("Zəhər · %d növbə" % u.poison)
		if not effects.is_empty():
			label(c, " / ".join(effects),15,MINT,true)
		initiative_strip(c,b)
		if approaching:
			label(c,notice,16,GOLD,true)
		else:
			show_last_exchange(c,b.events)
		btn(c,"Əl ilə idarə et" if auto_battle else "Avtomatik döyüş","auto_battle",toggle_auto_battle,auto_battle)
		if u.team==0 and not auto_battle:
			if b.get("siege_charges", 0) > 0:
				label(c, "Mancanaq · %d atış" % b.siege_charges, 15, MINT)
			btn(c,"Gözlə","wait",perform_cmd.bind({"action":"wait","target":-1}),false,u.waiting)
			btn(c,"Müdafiə","defend",perform_cmd.bind({"action":"defend","target":-1}))
			if int(b.mana.get(str(int(u.owner)),0))>=Rules.SPELL_COST:
				btn(c,"Duman sehri · %d mana" % Rules.SPELL_COST,"spell",func():spell_mode=not spell_mode;selected=-1;render(),spell_mode)
		else:
			label(c,"Ordu avtomatik oynayır…" if u.team == 0 else "Rəqib hərəkət edir…",17,GOLD)
			automated_turn.call_deferred(scene_epoch,automated_delay)
	btn(c,"Pauza","pause",back)
	if not approaching and notice != "": label(c,notice,16,GOLD,true)
	elif notice.is_empty() and not deployment and u.team==0 and not auto_battle: label(c,"Bir toxunuş: baxış. İkinci toxunuş: təsdiq.",15,MUTED,true)
	if not b.events.is_empty() and b.events.back().action not in ["attack","counter"]:
		label(c,b.events.back().text,15,MUTED,true)

func show_last_exchange(panel: VBoxContainer, events: Array) -> void:
	for i in range(events.size() - 1,-1,-1):
		var attack: Dictionary = events[i]
		if attack.action != "attack":
			continue
		var exchange := PanelContainer.new()
		exchange.set_meta("combat_exchange",int(attack.seq))
		exchange.add_theme_stylebox_override("panel",box(PANEL,LINE,6,6))
		panel.add_child(exchange)
		var details: VBoxContainer = vbox(exchange,2)
		label(details,"Son hücum",13,GOLD)
		label(details,attack.text,15,TEXT,true)
		if i + 1 < events.size():
			var response: Dictionary = events[i + 1]
			if response.action == "counter" and response.actor == attack.target and response.target == attack.actor:
				label(details,"Cavab · " + str(response.text).trim_suffix(" (cavab)"),15,ENEMY_TONE,true)
		return

func initiative_strip(panel: VBoxContainer, b: Dictionary) -> void:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation",4)
	panel.add_child(strip)
	var next_units := Rules.queue(b,3)
	for index in next_units.size():
		var unit: Dictionary = b.units[next_units[index]]
		var side := "Bizim" if unit.team == 0 else "Rəqib"
		var tone := MINT if unit.team == 0 else ENEMY_TONE
		var unit_name: String = Rules.DEFINITIONS.data[unit.type].label
		var entry := PanelContainer.new()
		entry.size_flags_horizontal = SIZE_EXPAND_FILL
		entry.set_meta("initiative_unit",int(unit.id))
		entry.set_meta("current_turn",index == 0)
		entry.tooltip_text = "%s · %s" % [side,unit_name]
		entry.add_theme_stylebox_override("panel",box(PANEL,GOLD if index == 0 else LINE,6,3))
		strip.add_child(entry)
		var content: VBoxContainer = vbox(entry,0)
		var portrait := TextureRect.new()
		portrait.texture = Tile.portrait(unit.type)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size.y = 34
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(portrait)
		var caption: Label = label(content,unit_name,14,tone)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var team_label: Label = label(content,side,12,MUTED)
		team_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func deployment_targets(b: Dictionary) -> Dictionary:
	var unit := Rules.alive_at(b,selected)
	if unit.is_empty():
		return {}
	var targets := {}
	for row_index in Rules.ROWS:
		for column in 2:
			var cell: int = row_index * Rules.COLS + column
			if cell != selected and Rules.can_deploy(b,int(unit.id),cell):
				targets[cell] = "deploy_move" if Rules.alive_at(b,cell).is_empty() else "deploy_swap"
	return targets

func deployment_roster(panel: VBoxContainer, b: Dictionary) -> void:
	var active := Rules.alive_at(b,selected)
	if active.is_empty():
		label(panel,"Dəstə seç və sol sütunlarda bir xanaya toxun.",16,MUTED,true)
	else:
		var unit_name: String = Rules.DEFINITIONS.data[active.type].label
		var row_number := floori(float(selected) / Rules.COLS) + 1
		var position := "sıra %d, sütun %d" % [row_number, selected % Rules.COLS + 1]
		var details := "%s ×%d · %d HP · %s" % [unit_name,Rules.count(active),active.hp,position]
		label(panel,details,16,MINT,true).set_meta("deployment_details",true)
		label(panel,"● Boş xana  ·  ⇄ Dəstələrin yerini dəyiş",14,MUTED,true)
	var roster := GridContainer.new()
	roster.columns = 2
	panel.add_child(roster)
	for unit in b.units:
		if unit.team != 0 or unit.hp <= 0:
			continue
		var unit_name: String = Rules.DEFINITIONS.data[unit.type].label
		var pick: Button = btn(roster,"%s ×%d" % [unit_name,Rules.count(unit)],
			"deploy_unit_%d" % int(unit.id),select_deployment_stack.bind(int(unit.cell)),selected == int(unit.cell))
		pick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		pick.add_theme_font_size_override("font_size",15)
		pick.size_flags_horizontal = SIZE_EXPAND_FILL

func select_deployment_stack(cell: int) -> void:
	selected = -1 if selected == cell else cell
	notice = ""
	render()

func on_deployment_cell(b: Dictionary, cell: int) -> void:
	var unit := Rules.alive_at(b,cell)
	var active := Rules.alive_at(b,selected)
	if cell == selected or (active.is_empty() and not unit.is_empty() and unit.team == 0):
		select_deployment_stack(cell)
		return
	if not active.is_empty() and Rules.deploy(b,int(active.id),cell):
		if store.persist_battle(b):
			selected = -1
			notice = "Dəstə yerləşdirildi." if unit.is_empty() else "Dəstələrin yeri dəyişdirildi."
		else:
			notice = store.last_error
	else:
		notice = "Əvvəl öz dəstəni seç." if active.is_empty() else "İşarələnmiş xanalardan birini seç."
	render()

func draw_board(b: Dictionary, u: Dictionary, deployment: bool, targets: Dictionary, interactive: bool,
		approach_route: Array = [], approach_cell: int = -1) -> void:
	var grid=GridContainer.new()
	grid.columns=Rules.COLS
	grid.size_flags_horizontal=SIZE_EXPAND_FILL
	grid.size_flags_stretch_ratio=2.4
	grid.add_theme_constant_override("h_separation",1)
	grid.add_theme_constant_override("v_separation",1)
	body.add_child(grid)
	var route: Array = approach_route
	if targets.get(selected) == "move":
		route = Rules.movement_route(b, int(u.cell), selected)
	var forest: bool = page == "battle" and b.get("node_id") == "forest"
	for cell in Rules.ROWS * Rules.COLS:
		var t=Tile.new()
		t.speed = float(replay_speed) if page == "replay" else 1.0
		t.forest = forest
		t.set_meta("action_id","cell_%d"%cell)
		tile_nodes[cell]=t
		t.size_flags_horizontal=SIZE_EXPAND_FILL
		t.size_flags_vertical=SIZE_EXPAND_FILL
		t.flat=true
		t.focus_mode=Control.FOCUS_NONE
		t.alternate=(cell%10+floori(cell/10.0))%2==0
		t.obstacle=Rules.is_obstacle(b,cell)
		t.wall=b.walls.has(str(cell))
		t.deployment=deployment and cell%10<2
		t.reachable=targets.has(cell)
		t.target_action = targets.get(cell, "")
		if cell == approach_cell:
			t.target_action = "approach"
		t.route_step = route.find(cell) + 1
		t.selected_cell=interactive and selected==cell
		var stack=Rules.alive_at(b,cell)
		if not stack.is_empty():
			t.show_stack(stack, not deployment and u.get("id", -1) == stack.id)
		grid.add_child(t)
		if interactive:
			t.pressed.connect(on_cell.bind(cell))
		else:
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE

func animate_events(events: Array) -> void:
	var epoch = scene_epoch
	await get_tree().process_frame
	for index in events.size():
		if epoch != scene_epoch:
			return
		var entry: Dictionary = events[index]
		Tile.present_event(tile_nodes,entry)
		var gap := Tile.presentation_gap(entry)
		if gap > 0.0 and index + 1 < events.size():
			await get_tree().create_timer(gap).timeout

func activate_battle():
	var b = store.state.battle.duplicate(true)
	b.phase = "active"
	Rules.start_replay(b)
	if not store.persist_battle(b):
		notice = store.last_error
		render()
		return
	notice=""
	selected=-1
	render()

func on_cell(cell):
	if paused or auto_battle: return
	var b = store.state.battle.duplicate(true)
	var unit=Rules.alive_at(b,cell)
	if b.get("phase","active")=="deployment":
		on_deployment_cell(b,cell)
		return
	if b.outcome!="" or Rules.active(b).team!=0: return
	var command={}
	for cmd in Rules.legal(b):
		if int(cmd.target)==cell and (cmd.action=="spell")==spell_mode:
			command=cmd
			break
	if command.is_empty():
		notice=("%s · %d HP"%[Rules.DEFINITIONS.data[unit.type].label,unit.hp]) if not unit.is_empty() else "Bu xanaya hərəkət mümkün deyil."
		selected=-1
	elif selected==cell:
		perform_cmd(command)
		return
	else:
		selected=cell
		var p=Rules.preview(b,command)
		match command.action:
			"attack":
				notice = "Zərər %d–%d" % [p.min, p.max]
				if p.has("approach"):
					notice = "%d xana get və vur · " % p.route.size() + notice
				if p.ranged:
					notice += " · %d xana · 1 atış" % p.distance
				if p.reduced:
					notice += "\nUzaq məsafədə zərər yarıya düşür."
				if p.counter_max > 0:
					notice += "\nCavab zərbəsi %d–%d" % [p.counter_min, p.counter_max]
			"spell":
				notice = "Zəhər · %d növbə, hər növbə %d zərər · %d mana" % [p.turns, p.min, p.mana]
			"break", "siege":
				var next_action := "Mancanaq" if command.action == "siege" else "Barrikada"
				notice = "%s · %d HP · %d zərər" % [next_action, p.wall_hp, p.max]
			_:
				notice = "Hərəkət · %d xana" % p.distance
		notice += "\nTəsdiq üçün yenidən toxun."
	render()

func toggle_auto_battle() -> void:
	auto_battle = not auto_battle
	selected = -1
	spell_mode = false
	notice = ""
	render()

func automated_turn(epoch, delay: float):
	await get_tree().create_timer(delay).timeout
	if scene_epoch!=epoch or paused or page!="battle": return
	var b=store.state.battle
	var active=Rules.active(b)
	if not active.is_empty() and (active.team==1 or auto_battle): perform_cmd(Rules.ai(b))

func perform_cmd(cmd):
	if paused or page!="battle": return
	var b = store.state.battle.duplicate(true)
	var first_event: int = b.events.size()
	if not Rules.apply(b,cmd): return
	if not store.persist_battle(b):
		notice = store.last_error
		render()
		return
	var recent: Array = b.events.slice(first_event)
	var visible_time := 0.0
	for entry in recent:
		visible_time += Tile.presentation_gap(entry)
	automated_delay = maxf(.42,visible_time + .21)
	if sound: sound.play_events(recent)
	selected=-1
	spell_mode=false
	notice=""
	showing_finish = b.outcome != ""
	render()
	animate_events(recent)
	if showing_finish:
		var finishing_store = store
		await get_tree().create_timer(maxf(.55,visible_time + .36)).timeout
		if store != finishing_store:
			return
		showing_finish = false
		resolve_battle()

func resolve_battle():
	var b=store.state.battle
	if b.is_empty() or b.outcome=="": return
	if not store.finish_battle(str(b.id),str(b.node_id),b.outcome,b.events):
		notice = store.last_error
		label(body, notice, 18, GOLD, true)
		btn(body, "Yenidən saxla", "retry_save", resolve_battle)
		return
	show_page("result")

func show_retreat() -> void:
	confirming_retreat = true
	notice = ""
	render()

func retreat(battle_id: String) -> void:
	if not confirming_retreat:
		return
	if not store.retreat_battle(battle_id):
		notice = store.last_error
		render()
		return
	show_page("result")

func campaign_victory(parent: VBoxContainer, encounter: Dictionary) -> void:
	var conclusion: Dictionary = CampaignVictories.data.get(encounter.id, {})
	if conclusion.is_empty():
		return
	var message: String = conclusion.message
	if conclusion.has("waiting"):
		var flags: Array = store.state.flags
		var road_open := "herb_key" in flags and "ship_ticket" in flags
		message += "\n" + str(conclusion.ready if road_open else conclusion.waiting)
	if encounter.id == "fort":
		label(parent,"Kampaniya epiloqu",14,MINT,true)
	story_dialogue(parent,encounter.get("speaker", ""),message,17,Vector2(88, 102))

func result_screen():
	var r=store.state.result
	var c=card(body)
	var verdict := "Geri çəkildin" if r.get("retreated", false) else Rules.outcome_label(r.get("outcome","Nəticə"))
	title(c,"Döyüşün nəticəsi",verdict)
	var encounter: Dictionary = store.node(r.node)
	label(c,encounter.name,22)
	if r.won:
		campaign_victory(c,encounter)
	label(c,"İtirilən döyüşçülər   ·   %d"%int(r.losses),18)
	var report: Dictionary = r.get("report", {})
	if not report.is_empty():
		label(c, "%d növbə  ·  Rəqibin itkisi %d" % [report.turns, report.opposing_losses],16,MUTED,true)
		for unit_type in report.allied:
			var counts: Dictionary = report.allied[unit_type]
			label(c, "%s · %d sağ qaldı · %d itki" % [UNIT.get(unit_type, unit_type), counts.survived, counts.lost], 16, TEXT, true)
	var d=card(body)
	title(d,"Saxlanmış nəticə","Mükafat")
	label(d,"+%d qızıl   ·   +%d XP"%[r.gold,r.xp],23,GOLD)
	for entry in r.get("wear", []):
		label(d,"%s · dözümlülük %d/%d" % [item_name(entry.item),entry.remaining,Profile.WORLD.data.items[entry.item].durability],15,MUTED,true)
	if r.won:
		var unlocked = {
			"hunt": "Meşə və sahil yolları açıqdır.",
			"forest": "Bitki açarı tapıldı.",
			"coast": "Gəmi bileti alındı.",
			"fort": "Mayak keşikçiliyi açıldı.",
			"patrol": "Gildiya sınağına qatıla bilərsən.",
		}
		if unlocked.has(r.node):
			label(d, unlocked[r.node], 17, TEXT, true)
		if r.node == "hunt" and store.state.equipped == "" and "bow" in store.state.bag:
			btn(d,"Qamış yayını təchiz et","result_equip",perform.bind(store.equip.bind("bow")),true)
		if encounter.mode in ["hunt", "campaign"]:
			for destination in store.campaign_next():
				btn(d,"Davam et · " + destination.name,"result_next_" + destination.id,leave_result.bind(destination.id))
	elif store.available(r.node):
		btn(d,"Yenidən cəhd et","result_retry",leave_result.bind(r.node))
	if encounter.mode in ["guild", "daily"]:
		btn(d,"Gildiyaya qayıt","result_guild_hall",leave_result.bind("", "guild_hall"))
	if encounter.mode == "tournament":
		btn(d,"Kuboka qayıt","result_cup",leave_result.bind("", "cup"))
	btn(d,"Xəritəyə qayıt","result_leave",leave_result,true)
	btn(d,"Döyüşü izlə","replay",play_replay.bind(r.events))

func leave_result(encounter_id: String = "", return_screen: String = "map"):
	if not store.leave_result(encounter_id, return_screen):
		notice = store.last_error
		render()
		return
	if encounter_id.is_empty():
		show_page(return_screen)
	else:
		node_id = encounter_id
		show_page("encounter")

func journal():
	var c=card(body, 1.25)
	title(c,"Salnamə","Döyüş jurnalı")
	var filters := {"all":"Bütün döyüşlər", "win":"Qələbələr", "loss":"Məğlubiyyətlər", "draw":"Heç-heçələr", "retreat":"Geri çəkilmələr"}
	var filter_menu := OptionButton.new()
	filter_menu.name = "JournalFilter"
	filter_menu.custom_minimum_size.y = 42
	for key in filters:
		filter_menu.add_item(filters[key])
		var index := filter_menu.item_count - 1
		filter_menu.set_item_metadata(index, key)
		if key == journal_filter:
			filter_menu.select(index)
	filter_menu.item_selected.connect(func(index):
		journal_filter = str(filter_menu.get_item_metadata(index))
		journal_selection = -1
		journal_page = 0
		render())
	c.add_child(filter_menu)
	var entries: Array[int] = []
	for i in range(store.state.history.size()-1,-1,-1):
		var record: Dictionary = store.state.history[i]
		var outcome := "retreat" if record.get("retreated", false) else str(record.outcome)
		if journal_filter in ["all", outcome]:
			entries.append(i)
	var page_count := maxi(1, ceili(float(entries.size()) / JOURNAL_PAGE_SIZE))
	journal_page = clampi(journal_page, 0, page_count - 1)
	if entries.is_empty():
		label(c,"Hələ döyüş qeydi yoxdur." if journal_filter == "all" else "Bu nəticə üzrə qeyd yoxdur.",17,MUTED)
	for i in entries.slice(journal_page * JOURNAL_PAGE_SIZE, (journal_page + 1) * JOURNAL_PAGE_SIZE):
		var record: Dictionary = store.state.history[i]
		var item := "%s · %s" % [store.node(record.node).get("name", record.node), journal_verdict(record)]
		var date := str(record.get("date", "")).get_slice("T", 0)
		if not date.is_empty():
			item = "%s · %s" % [date, item]
		var button: Button = btn(c,item,"journal_entry_%d"%i,select_journal_entry.bind(i),i == journal_selection)
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if page_count > 1:
		var pages = row(c)
		btn(pages,"‹ Əvvəlki","journal_previous",turn_journal_page.bind(-1),false,journal_page == 0)
		label(pages,"%d / %d" % [journal_page + 1, page_count],16,MUTED)
		btn(pages,"Növbəti ›","journal_next",turn_journal_page.bind(1),false,journal_page + 1 >= page_count)
	var d=card(body)
	if journal_selection in entries:
		draw_journal_result(d, store.state.history[journal_selection])
		return
	draw_economy(d)

func journal_verdict(record: Dictionary) -> String:
	return "Geri çəkilmə" if record.get("retreated", false) else Rules.outcome_label(record.outcome)

func select_journal_entry(index: int) -> void:
	journal_selection = index
	render()

func turn_journal_page(direction: int) -> void:
	journal_page += direction
	journal_selection = -1
	render()

func draw_journal_result(panel: VBoxContainer, record: Dictionary) -> void:
	title(panel, journal_verdict(record), store.node(record.node).get("name", record.node))
	var date := str(record.get("date", "")).get_slice("T", 0)
	if not date.is_empty():
		label(panel,date,16,MUTED)
	label(panel,"+%d XP · +%d qızıl" % [record.get("xp", 0), record.get("gold", 0)],20,GOLD)
	label(panel,"İtirilən döyüşçülər · %d" % int(record.get("losses", 0)),17,TEXT)
	var report: Dictionary = record.get("report", {})
	if not report.is_empty():
		label(panel,"%d növbə · Rəqibin itkisi %d" % [report.turns, report.opposing_losses],16,MUTED,true)
	var events: Array = record.get("events", [])
	btn(panel,"Döyüşü izlə","replay_%d" % journal_selection,play_replay.bind(events),true,events.is_empty())
	btn(panel,"Qala dəftərini aç","journal_economy",select_journal_entry.bind(-1))

func draw_economy(d: VBoxContainer) -> void:
	title(d,"Qala dəftəri","Əməliyyatlar")
	if store.state.economy.is_empty():
		label(d,"Hələ əməliyyat yoxdur.",15,MUTED)
	for index in range(store.state.economy.size() - 1, -1, -1):
		var entry = store.state.economy[index]
		if entry is Dictionary:
			var action = {"buy":"Alış", "sell":"Satış", "equip":"Təchiz edildi", "unequip":"Çıxarıldı", "build":"Tikinti", "recruit":"Çağırış", "repair":"Təmir"}.get(entry.get("action", ""), "Əməliyyat")
			var item = str(entry.get("item", ""))
			var resource = {"tower":"Oxçu qülləsi", "ranger":UNIT.ranger}.get(item, item_name(item))
			var harbor: Dictionary = Profile.WORLD.data.harbor_economy
			if harbor.materials.has(item):
				resource = harbor.materials[item].name
			elif harbor.jobs.has(item):
				resource = harbor.jobs[item].name
			elif item == "storehouse":
				resource = harbor.storehouse.name
			action = {"harbor_job":"İş qazancı", "market_buy":"Bazar alışı", "market_sell":"Bazar satışı"}.get(entry.get("action", ""), action)
			var count := int(entry.get("quantity",0))
			if count != 0:
				resource += " · %+d ədəd" % count
			var amount = int(entry.get("gold", 0))
			var gold = "  ·  %+d qızıl" % amount if amount else ""
			label(d, str(entry.get("text", "%s  ·  %s%s" % [action, resource, gold])), 15, MUTED, true)
		else:
			label(d, str(entry), 15, MUTED, true)

func play_replay(events):
	replay_return = page
	replay_events=events.duplicate(true)
	replay_index=0
	replay_speed=1
	replay_running=false
	page="replay"
	render()

func return_from_replay() -> void:
	go(replay_return)

func replay():
	var entry: Dictionary = replay_events[replay_index] if not replay_events.is_empty() else {}
	if entry.has("frame"):
		draw_board(entry.frame, {}, false, {}, false)
	var c = card(body, 1.0)
	title(c, "Döyüş jurnalı", "Təkrar baxış")
	label(c, "%d / %d" % [mini(replay_index + 1, replay_events.size()), replay_events.size()], 20, GOLD)
	if entry.is_empty():
		label(c, "Bu döyüşün hadisə qeydi boşdur.", 17, MUTED, true)
	for i in range(maxi(0,replay_index-3),mini(replay_index+1,replay_events.size())):
		var event: Dictionary = replay_events[i]
		var text: String = Rules.outcome_label(event.text) if event.get("action", "") == "end" else event.text
		label(c,"%02d   %s"%[i+1,text],17,GOLD if i==replay_index else MUTED,true)
	var controls = row(c)
	btn(controls, "‹ Əvvəlki", "replay_previous", seek_replay.bind(-1), false, replay_index == 0)
	btn(controls, "Növbəti ›", "replay_step", step_replay, false, replay_index + 1 >= replay_events.size())
	if replay_events.size() > 1:
		var limits = row(c)
		btn(limits, "İlk kadr", "replay_first", jump_replay.bind(0), false, replay_index == 0)
		btn(limits, "Son kadr", "replay_last", jump_replay.bind(replay_events.size() - 1), false, replay_index + 1 == replay_events.size())
	btn(c, "Dayandır" if replay_running else "Oynat", "replay_play", toggle_replay, false, replay_events.size() < 2)
	btn(c, "Sürət ×%d" % replay_speed, "replay_speed", change_replay_speed)
	btn(c, "Nəticəyə qayıt" if replay_return == "result" else "Jurnala qayıt", "back", return_from_replay)
	if replay_running:
		replay_tick.call_deferred(scene_epoch)

func change_replay_speed() -> void:
	replay_speed = 2 if replay_speed == 1 else 1
	render()

func toggle_replay() -> void:
	replay_running = not replay_running
	if replay_running and replay_index + 1 >= replay_events.size():
		replay_index = 0
	render()

func seek_replay(direction: int) -> void:
	replay_index = clampi(replay_index + direction, 0, maxi(0, replay_events.size() - 1))
	if replay_index + 1 >= replay_events.size():
		replay_running = false
	render()
	if direction > 0 and not replay_events.is_empty():
		animate_events([replay_events[replay_index]])
		if sound: sound.play_events([replay_events[replay_index]],float(replay_speed))

func jump_replay(index: int) -> void:
	replay_running = false
	replay_index = index
	render()

func step_replay() -> void:
	seek_replay(1)

func replay_tick(epoch):
	await get_tree().create_timer(1.0/replay_speed).timeout
	if scene_epoch==epoch and replay_running: step_replay()
