extends PanelContainer
const Auction = preload("res://net/auction.gd")
const Battle = preload("res://battle.gd")
const BoardTile = preload("res://tile.gd")
const PORT := 28472
const INK := Color("#101f28")
const PANEL := Color("#192f38")
const TEXT := Color("#f4eddb")
const GOLD := Color("#f4c779")
const MINT := Color("#9ae0bc")
var peer := StreamPeerTCP.new()
var input := PackedByteArray()
var pending := PackedByteArray()
var credentials := ConfigFile.new()
var host: String
var nickname: String
var account := ""
var rating := 0
var room := {}
var rooms := []
var status := ""
var season := {}
var season_rows := []
var season_archive := false
var season_open := false
var market_open := false
var market := {}
var market_confirmation := {}
var market_pending := {}
var market_waiting := false
var market_status := ""
var market_filter := 0
var market_received_at := 0
var market_clocks := {}
var connected := false
var connecting := false
var selected_cell := -1
var waiting_for_command := false
var deadline_at := 0
var clock_label: Label
var box: VBoxContainer
var address: LineEdit
var player_name: LineEdit
var sound
var board_tiles := {}

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 30
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", panel_style(INK, INK, 12))
	theme = Theme.new()
	theme.default_font_size = 17
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "Button", TEXT)
	theme.set_stylebox("normal", "Button", panel_style(PANEL, Color("#41595c")))
	theme.set_stylebox("hover", "Button", panel_style(PANEL.lightened(0.12), MINT))
	theme.set_stylebox("pressed", "Button", panel_style(PANEL.lightened(0.2), GOLD))
	theme.set_stylebox("disabled", "Button", panel_style(INK, Color("#41595c")))
	credentials.load("user://relay_client.cfg")
	host = credentials.get_value("preferences","host","127.0.0.1")
	nickname = credentials.get_value("preferences","name","")
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 7)
	scroll.add_child(box)
	draw_screen()

func panel_style(background: Color, border: Color, padding: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style

func label(text: String, parent: Container = null, size: int = 17, color: Color = TEXT) -> Label:
	var item := Label.new()
	item.text = text
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	var target := parent if parent != null else box
	target.add_child(item)
	return item

func button(row: Control, text: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = text
	item.custom_minimum_size = Vector2(70, 42)
	row.add_child(item)
	item.pressed.connect(action)
	return item

func draw_screen():
	clock_label = null
	board_tiles.clear()
	market_clocks.clear()
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	var row := HBoxContainer.new()
	box.add_child(row)
	button(row,"‹ Geri",queue_free)
	if room.is_empty():
		label("Şəbəkə lobbisi  ·  " + status)
	elif not status.is_empty() and status != "Qoşuldu":
		label(status)
	if not connected or account.is_empty():
		address = LineEdit.new()
		address.placeholder_text = "Serverin yerli IP ünvanı"
		address.text = host
		box.add_child(address)
		player_name = LineEdit.new()
		player_name.placeholder_text = "Qəhrəmanın adı"
		player_name.text = nickname
		box.add_child(player_name)
		address.custom_minimum_size.y = 42
		player_name.custom_minimum_size.y = 42
		var join := button(box,"Serverə qoşul",connect_peer)
		join.disabled = connecting or connected
		label("Eyni etibarlı Wi-Fi şəbəkəsində işləyən oyun serverinin IPv4 ünvanını yazın.")
		return
	label(nickname + "  ·  Reytinq " + str(rating))
	if room.is_empty():
		if market_open:
			draw_market()
			return
		if season_open:
			draw_season()
			return
		button(box, "Oyunçulararası bazar", open_market)
		button(box, "Fənər gecəsi · Mövsüm reytinqi", open_season)
		button(box,"Duel üçün rəqib tap",func(): transmit({"kind":"queue"}))
		button(box, "2v2 üçün oyunçular tap", func(): transmit({"kind":"queue_pairs"}))
		button(box,"Açıq otaqları göstər",func(): transmit({"kind":"lobby"}))
		for id in rooms:
			button(box, "İzlə · " + str(id), transmit.bind({"kind":"watch","battleId":id}))
		return
	draw_battle()

func draw_battle() -> void:
	var state: Dictionary = room.state
	var seat: int = room.players.find(account)
	var mode := "Fənər gecəsi" if int(room.get("seasonId", 0)) > 0 else ("2v2" if room.players.size() == 4 else "Duel")
	label("%s  ·  Otaq %s" % [mode, room.battleId], box, 19, GOLD)
	if state.outcome != "":
		if int(room.get("seasonId", 0)) > 0 and not season.is_empty():
			label("Fənər gecəsi · %d xal · %d səviyyə" % [season.points, season.level])
		var result := "Heç-heçə"
		if state.outcome != "draw":
			var winner := 0 if state.outcome == "win" else 1
			result = ("Qələbə" if seat % 2 == winner else "Məğlubiyyət") if seat >= 0 else ("A komandası qalib gəldi" if winner == 0 else "B komandası qalib gəldi")
		label(result, box, 26, GOLD)
		button(box,"Lobbiyə qayıt",leave_room)
		return
	var turn := seat >= 0 and seat == int(room.activeSeat)
	var actor := Battle.active(state)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	box.add_child(body)
	var grid := GridContainer.new()
	grid.columns = Battle.COLS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(grid)
	var sidebar := VBoxContainer.new()
	sidebar.custom_minimum_size.x = 234
	sidebar.add_theme_constant_override("separation", 6)
	body.add_child(sidebar)
	label("Sənin növbən" if turn else ("Tamaşaçı" if seat < 0 else "Rəqibin və ya müttəfiqin növbəsi"), sidebar, 17, MINT)
	if room.players.size() == 4 and seat >= 0:
		label("Komanda " + ("A" if seat % 2 == 0 else "B"), sidebar)
	clock_label = label("", sidebar)
	update_clock()
	label(str(Battle.DEFINITIONS.data[actor.type].label), sidebar, 23, GOLD)
	label("%d döyüşçü · %d HP · %d atış" % [Battle.count(actor), actor.hp, actor.shots], sidebar)
	var targets := {}
	for move in room.moves:
		var target := int(move.target)
		if not targets.has(target):
			targets[target] = []
		targets[target].append(move)
	var route: Array[int] = []
	var approach := -1
	if turn and selected_cell >= 0:
		for move in targets.get(selected_cell,[]):
			if move.action == "move":
				route = Battle.movement_route(state,int(actor.cell),selected_cell)
			elif move.action == "attack":
				var hit := Battle.preview(state,move)
				if hit.has("approach"):
					route = hit.route
					approach = int(hit.approach)
	for cell in Battle.COLS * Battle.ROWS:
		var tile := BoardTile.new()
		tile.set_meta("cell", cell)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(32, 44)
		tile.flat = true
		tile.focus_mode = Control.FOCUS_NONE
		tile.alternate = (cell % Battle.COLS + floori(float(cell) / Battle.COLS)) % 2 == 0
		tile.obstacle = Battle.is_obstacle(state,cell)
		tile.wall = state.walls.has(str(cell))
		tile.reachable = turn and targets.has(cell)
		if tile.reachable:
			tile.target_action = targets[cell][0].action
		if cell == approach:
			tile.target_action = "approach"
		tile.route_step = route.find(cell) + 1
		tile.selected_cell = turn and cell == selected_cell
		var stack := Battle.alive_at(state, cell)
		if not stack.is_empty():
			tile.show_stack(stack, stack.id == actor.id)
		grid.add_child(tile)
		board_tiles[cell] = tile
		tile.disabled = not tile.reachable or waiting_for_command
		tile.pressed.connect(select_cell.bind(cell))
	if turn and not waiting_for_command:
		if selected_cell >= 0:
			for move in targets.get(selected_cell, []):
				label(forecast(state, move), sidebar, 16, MINT)
				var action := "Yaxınlaş və vur" if approach >= 0 and move.action == "attack" else title(move.action)
				button(sidebar, action + " · Təsdiq et", issue.bind(move))
		var actions := HBoxContainer.new()
		sidebar.add_child(actions)
		for move in targets.get(-1, []):
			button(actions, title(move.action), issue.bind(move)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if waiting_for_command:
		label("Əmr serverə göndərildi…", sidebar, 16, MINT)
	if not state.events.is_empty():
		label(state.events.back().text, sidebar, 15)

func update_clock() -> void:
	if is_instance_valid(clock_label):
		var seconds := maxi(0, ceili((deadline_at - Time.get_ticks_msec()) / 1000.0))
		var remaining := "%d san · sonra avtomatik müdafiə" % seconds
		if clock_label.text != remaining:
			clock_label.text = remaining

func forecast(state: Dictionary, move: Dictionary) -> String:
	var preview := Battle.preview(state, move)
	match move.action:
		"attack":
			var info := "%d–%d zərər · %d xana" % [preview.min, preview.max, preview.distance]
			if preview.has("approach"):
				info = "%d xana get və vur · %d–%d zərər" % [preview.route.size(),preview.min,preview.max]
			if preview.ranged:
				info += " · 1 atış"
				if preview.reduced:
					info += "\nUzaq məsafə cəriməsi"
			elif preview.counter_max > 0:
				info += "\nCavab zərbəsi %d–%d" % [preview.counter_min, preview.counter_max]
			return info
		"move":
			return "%d xana hərəkət" % preview.distance
		"spell":
			return "Zəhər · %d zərər × %d növbə · %d mana" % [preview.min, preview.turns, preview.mana]
		"break":
			return "Barrikada · %d HP" % preview.wall_hp
	return title(move.action)

func open_market() -> void:
	market_open = true
	market.clear()
	market_status = ""
	request_market({"kind":"market_status"})

func request_market(order: Dictionary) -> void:
	if market_waiting:
		return
	var request := order.duplicate()
	if request.kind != "market_status":
		request["orderId"] = "order_" + Crypto.new().generate_random_bytes(16).hex_encode()
		market_pending = request
	market_waiting = true
	transmit(request)
	draw_screen()

func confirm_market(text: String, order: Dictionary) -> void:
	market_confirmation = {"text":text, "order":order}
	draw_screen()

func execute_market_confirmation() -> void:
	if market_confirmation.is_empty() or market_waiting:
		return
	var order: Dictionary = market_confirmation.order
	market_confirmation.clear()
	request_market(order)

func market_choice(parent: BoxContainer, choices: Array) -> OptionButton:
	var option := OptionButton.new()
	option.custom_minimum_size.y = 42
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name in choices:
		option.add_item(name)
	parent.add_child(option)
	return option

func market_number(parent: BoxContainer, caption: String, limit: int, minimum: int = 1) -> SpinBox:
	var field := SpinBox.new()
	field.min_value = minimum
	field.max_value = limit
	field.value = minimum
	field.prefix = caption
	field.custom_minimum_size.y = 42
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(field)
	return field

func draw_market() -> void:
	var nav := HBoxContainer.new()
	box.add_child(nav)
	button(nav,"Lobbiyə qayıt",func(): market_open = false; market_confirmation.clear(); draw_screen())
	button(nav,"Yenilə",request_market.bind({"kind":"market_status"})).disabled = market_waiting
	label("Oyunçulararası liman bazarı", box, 26, GOLD)
	if not market_status.is_empty():
		label(market_status, box, 17, MINT)
	if market_waiting:
		label("Server cavabı gözlənilir…")
	if market.is_empty():
		return
	var balance: Dictionary = market.wallet
	label("Şəbəkə anbarı · %d qızıl · %d ağac · %d filiz" % [balance.gold, balance.wood, balance.ore])
	if not market_confirmation.is_empty():
		label(market_confirmation.text, box, 20, GOLD)
		var actions := HBoxContainer.new()
		box.add_child(actions)
		button(actions,"Təsdiqlə",execute_market_confirmation).disabled = market_waiting
		button(actions,"Ləğv et",func(): market_confirmation.clear(); draw_screen())
		return
	if market_waiting:
		return
	if balance.stall:
		draw_listing_form()
	else:
		button(box,"Bazar köşkü tik · %d qızıl" % market.stallPrice,
			confirm_market.bind("Bazar köşkü üçün %d qızıl sərf et." % market.stallPrice,
			{"kind":"market_build"})).disabled = balance.gold < market.stallPrice
	draw_market_listings()

func draw_listing_form() -> void:
	label("Satış elanı", box, 20, GOLD)
	var choices := HBoxContainer.new()
	box.add_child(choices)
	var material := market_choice(choices, ["Ağac", "Filiz"])
	var mode := market_choice(choices, ["Sabit qiymət", "Auksion"])
	var duration := market_choice(choices, ["5 dəqiqə", "30 dəqiqə", "60 dəqiqə"])
	var terms := HBoxContainer.new()
	box.add_child(terms)
	var quantity := market_number(terms, "Ədəd", 10)
	var price := market_number(terms, "Qızıl", Auction.MAX_PRICE)
	button(terms,"Elan ver",func():
		var material_name: String = material.get_item_text(material.selected)
		var order := {"kind":"market_list", "material":["wood","ore"][material.selected],
			"mode":["fixed","bid"][mode.selected], "duration":Auction.DURATIONS[duration.selected],
			"quantity":int(quantity.value), "price":int(price.value)}
		var caption := "Sabit qiymət" if mode.selected == 0 else "Başlanğıc təklif"
		confirm_market("%s ×%d · %s %d qızıl · %s" % [
			material_name, order.quantity, caption, order.price, duration.get_item_text(duration.selected)], order))

func draw_market_listings() -> void:
	var filters := HBoxContainer.new()
	box.add_child(filters)
	var filter := market_choice(filters, ["Bütün resurslar", "Ağac", "Filiz"])
	filter.select(market_filter)
	filter.item_selected.connect(func(index): market_filter = index; draw_screen())
	var visible_count := 0
	for entry in market.listings:
		var material_index := 1 if entry.material == "wood" else 2
		if market_filter != 0 and material_index != market_filter:
			continue
		visible_count += 1
		draw_market_entry(entry, "Ağac" if material_index == 1 else "Filiz")
	if visible_count == 0:
		label("Bu seçimdə açıq elan yoxdur.")

func draw_market_entry(entry: Dictionary, material: String) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var term := "Sabit %d qızıl" % entry.price if entry.mode == "fixed" else (
		"Təklif %d qızıl" % entry.bid if entry.bid > 0 else "Başlanğıc %d qızıl" % entry.price)
	label("%s ×%d · %s · %s" % [material, entry.quantity, term, entry.seller], left)
	market_clocks[label("", left, 15, MINT)] = [int(entry.endsAt), entry.leading]
	if entry.own:
		button(row,"Geri götür",confirm_market.bind("Elanı geri götür və resursu qaytar.",
			{"kind":"market_cancel","listingId":entry.id})).disabled = entry.bid > 0
	elif entry.mode == "fixed":
		button(row,"Al",confirm_market.bind("%s ×%d üçün %d qızıl ödə." % [material,entry.quantity,entry.price],
			{"kind":"market_buy","listingId":entry.id})).disabled = market.wallet.gold < entry.price
	else:
		var minimum: int = entry.price if entry.bid == 0 else entry.bid + 1
		if minimum > Auction.MAX_PRICE or market.wallet.gold + (entry.bid if entry.leading else 0) < minimum:
			return
		var bid := market_number(row, "Qızıl", Auction.MAX_PRICE, minimum)
		button(row,"Təklif et",func():
			confirm_market("%s ×%d üçün %d qızıl təklif et." % [material,entry.quantity,bid.value],
				{"kind":"market_bid","listingId":entry.id,"price":int(bid.value)}))

func update_market_clocks() -> void:
	if market_clocks.is_empty():
		return
	var elapsed := int((Time.get_ticks_msec() - market_received_at) / 1000.0)
	var now := int(market.now) + elapsed
	for clock in market_clocks:
		var deadline: Array = market_clocks[clock]
		var seconds: int = deadline[0] - now
		var text := "Vaxt bitib · Yenilə"
		if seconds > 0:
			var time_left := "%d dəq." % ceili(seconds / 60.0) if seconds >= 60 else "%d san." % seconds
			text = time_left + " qalıb" + (" · Təklifin öndədir" if deadline[1] else "")
		if clock.text != text:
			clock.text = text

func open_season() -> void:
	season_open = true
	transmit({"kind":"season_status"})
	draw_screen()

func draw_season() -> void:
	button(box, "Duel lobbisinə qayıt", func(): season_open = false; draw_screen())
	label("Fənər gecəsi · Mövsüm reytinqi")
	if season.is_empty():
		label("Mövsüm məlumatı yüklənir…")
		return
	var end_date = Time.get_date_string_from_unix_time(int(season.endsAt))
	label("Səviyyə %d · %d xal · Bugünkü cəhdlər %d" % [season.level, season.points, season.remaining])
	label("Cari mövsümün sonu %s, UTC" % end_date)
	button(box, "Reytinq döyüşünə başla", func(): transmit({"kind":"season_start"}))
	button(box, "Cari mövsüm" if season_archive else "Əvvəlki mövsüm", func(): transmit({"kind":"season_status","previous":not season_archive}))
	var rank = int(season.rank)
	label("Əvvəlki mövsümün yekunu" if season_archive else "Cari sıralama")
	if rank > 0:
		label("Sənin yerin %d" % rank)
	if season_rows.is_empty():
		label("Bu mövsümün sıralaması boşdur.")
	for row in season_rows:
		label("%d. %s · %d xal" % [row.rank, row.name, row.points])

func leave_room() -> void:
	season_open = int(room.get("seasonId", 0)) > 0
	room.clear()
	selected_cell = -1
	waiting_for_command = false
	transmit({"kind":"season_status" if season_open else "lobby"})
	draw_screen()

func title(action: String) -> String:
	return {"attack":"Hücum","move":"Hərəkət","defend":"Müdafiə","wait":"Gözlə","spell":"Sehr","break":"Dağıt"}.get(action,action)

func select_cell(cell: int) -> void:
	selected_cell = cell if selected_cell != cell else -1
	draw_screen()

func connect_peer():
	var next_host := address.text.strip_edges()
	if next_host != host:
		market_pending.clear()
	host = next_host
	nickname = player_name.text.strip_edges()
	if host.is_empty() or nickname.is_empty():
		status = "Ad və ünvan lazımdır."
		draw_screen()
		return
	credentials.set_value("preferences","host",host)
	credentials.set_value("preferences","name",nickname)
	credentials.save("user://relay_client.cfg")
	peer = StreamPeerTCP.new()
	input.clear()
	pending.clear()
	connected = false
	connecting = true
	status = "Qoşulur…"
	if peer.connect_to_host(host,PORT) != OK:
		connecting = false
		status = "Ünvana qoşulmaq alınmadı."
	draw_screen()

func issue(move: Dictionary):
	if waiting_for_command or room.is_empty():
		return
	var actor_id := int(room.actorId)
	transmit({"kind":"command","battleId":room.battleId,"actorId":actor_id,"commandId":Crypto.new().generate_random_bytes(16).hex_encode(),"expectedRevision":room.state.revision,"action":move.action,"target":move.target})
	waiting_for_command = true
	draw_screen()

func transmit(body: Dictionary):
	pending.append_array((JSON.stringify(body)+"\n").to_utf8_buffer())

func receive(msg: Dictionary):
	var new_events: Array = []
	if msg.has("token"):
		account = msg.account
		nickname = msg.name
		rating = int(msg.rating)
		credentials.set_value(host.sha256_text(),"token",msg.token)
		credentials.save("user://relay_client.cfg")
		status = "Qoşuldu"
		if market_open:
			if market_pending.is_empty():
				request_market({"kind":"market_status"})
			else:
				market_waiting = true
				transmit(market_pending)
	if msg.has("market") or msg.has("marketUnavailable"):
		market = msg.get("market", {})
		market_received_at = Time.get_ticks_msec()
		market_status = str(msg.get("marketError", msg.get("marketNotice", "")))
		market_waiting = false
		if not msg.has("marketUnavailable"):
			market_pending.clear()
	if msg.has("rating"):
		rating = int(msg.rating)
	if msg.has("room"):
		if not room.is_empty() and room.battleId == msg.room.battleId:
			var event_count: int = room.state.events.size()
			if msg.room.state.events.size() > event_count:
				new_events = msg.room.state.events.slice(event_count)
		if room.is_empty() or room.battleId != msg.room.battleId or room.state.revision != msg.room.state.revision:
			selected_cell = -1
			waiting_for_command = false
			status = "Qoşuldu"
		room = msg.room
		deadline_at = Time.get_ticks_msec() + int(room.deadlineSeconds) * 1000
	if msg.has("rooms"):
		rooms = msg.rooms
	if msg.has("season"):
		season = msg.season
		season_rows = msg.seasonRows
		season_archive = msg.seasonArchive
	if msg.has("notice") or msg.has("error"):
		status = str(msg.get("notice",msg.get("error","")))
		if account.is_empty():
			peer.disconnect_from_host()
			connected = false
			connecting = false
	if msg.has("error"):
		waiting_for_command = false
	draw_screen()
	if not new_events.is_empty():
		if sound:
			sound.play_events(new_events)
		present_events(new_events, board_tiles.duplicate())

func present_events(events: Array, tiles: Dictionary) -> void:
	await get_tree().process_frame
	for index in events.size():
		if tiles.is_empty() or not is_instance_valid(tiles.get(0)) or tiles.get(0) != board_tiles.get(0):
			return
		var entry: Dictionary = events[index]
		BoardTile.present_event(tiles, entry)
		var gap := BoardTile.presentation_gap(entry)
		if gap > 0.0 and index + 1 < events.size():
			await get_tree().create_timer(gap).timeout

func _process(_dt):
	update_clock()
	update_market_clocks()
	if not connecting and not connected:
		return
	peer.poll()
	var code := peer.get_status()
	if code == StreamPeerTCP.STATUS_CONNECTING:
		return
	if code != StreamPeerTCP.STATUS_CONNECTED:
		status = "Bağlantı kəsildi. Eyni ünvana yenidən qoşul."
		account = ""
		connected = false
		connecting = false
		room.clear()
		selected_cell = -1
		waiting_for_command = false
		market_waiting = false
		market_confirmation.clear()
		draw_screen()
		return
	if connecting:
		connecting = false
		connected = true
		transmit({"kind":"login","name":nickname,"token":credentials.get_value(host.sha256_text(),"token","")})
	if not pending.is_empty():
		var sent := peer.put_partial_data(pending)
		if sent[0] == OK:
			pending = pending.slice(sent[1])
	var count := mini(65536,peer.get_available_bytes())
	if count > 0:
		var received := peer.get_partial_data(count)
		if received[0] == OK:
			input.append_array(received[1])
		if input.size() > 1000000:
			peer.disconnect_from_host()
			return
		var end := input.find(10)
		while end >= 0:
			var msg = JSON.parse_string(input.slice(0,end).get_string_from_utf8())
			input = input.slice(end+1)
			if msg is Dictionary:
				receive(msg)
			end = input.find(10)

func _exit_tree():
	peer.disconnect_from_host()
