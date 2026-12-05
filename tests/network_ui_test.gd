extends SceneTree

var screenshots := OS.get_environment("NOVA_SCREENSHOTS")

func _initialize() -> void:
	if OS.get_environment("NOVA_NETWORK_UI_TEST") != "1":
		printerr("Launch this test with sh tests/run_network_ui.sh")
		quit(1)
		return
	call_deferred("run")

func until(predicate: Callable) -> bool:
	for index in range(240):
		await create_timer(0.05).timeout
		if predicate.call():
			return true
	return false

func open_client(name: String):
	var screen = load("res://net/network_screen.gd").new()
	root.add_child(screen)
	screen.player_name.text = name
	screen.connect_peer()
	return screen

func shot(name: String) -> void:
	if screenshots.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(screenshots.path_join(name + ".png")) == OK)

func press(screen: Control, text: String) -> Button:
	var buttons := screen.find_children("*", "Button", true, false)
	var button: Button = buttons.filter(func(item): return item.text == text)[0]
	assert(not button.disabled)
	button.pressed.emit()
	return button

func exchange_flow() -> bool:
	var seller = open_client("Araz")
	var buyer = open_client("Sevda")
	buyer.hide()
	if not await until(func(): return not seller.account.is_empty() and not buyer.account.is_empty()):
		return false
	press(seller, "Oyunçulararası bazar")
	if not await until(func(): return not seller.market.is_empty()):
		return false
	press(seller, "Bazar köşkü tik · 25 qızıl")
	press(seller, "Təsdiqlə").pressed.emit()
	if not await until(func(): return seller.market.wallet.stall):
		return false
	assert(seller.market.wallet.gold == 75)
	press(seller, "Elan ver")
	press(seller, "Təsdiqlə")
	if not await until(func(): return seller.market.listings.size() == 1):
		return false
	await shot("online-market-seller")
	seller.hide()
	buyer.show()
	press(buyer, "Oyunçulararası bazar")
	if not await until(func(): return not buyer.market.is_empty()):
		return false
	press(buyer, "Al")
	await shot("online-market-confirm")
	press(buyer, "Təsdiqlə")
	if not await until(func(): return buyer.market.wallet.wood == 6):
		return false
	assert(buyer.market.wallet.gold == 99)
	press(seller, "Yenilə")
	if not await until(func(): return seller.market.wallet.gold == 76):
		return false
	assert(seller.market.wallet.wood == 4 and seller.market.listings.is_empty())
	seller.show()
	buyer.hide()
	var options: Array[Node] = seller.find_children("*", "OptionButton", true, false)
	options[1].select(1)
	press(seller, "Elan ver")
	press(seller, "Təsdiqlə")
	if not await until(func(): return seller.market.listings.size() == 1):
		return false
	seller.hide()
	buyer.show()
	press(buyer, "Yenilə")
	if not await until(func(): return buyer.market.listings.size() == 1):
		return false
	press(buyer, "Təklif et")
	await shot("online-market-bid")
	press(buyer, "Təsdiqlə")
	if not await until(func(): return buyer.market.listings[0].leading):
		return false
	assert(buyer.market.wallet.gold == 98 and buyer.market.wallet.wood == 6)
	seller.queue_free()
	buyer.queue_free()
	await process_frame
	DirAccess.remove_absolute("user://relay_client.cfg")
	print("PASS market listing and purchase from two clients, double confirmation and account balances")
	return true

func run() -> void:
	if not await exchange_flow():
		quit(9)
		return
	var lead = open_client("Dənizçi")
	if not await until(func(): return not lead.account.is_empty()):
		push_error("Could not log into visual QA server")
		quit(1)
		return
	lead.open_season()
	if not await until(func(): return not lead.season.is_empty()):
		quit(2)
		return
	await shot("ranked-season")
	lead.transmit({"kind":"season_start"})
	if not await until(func(): return not lead.room.is_empty()):
		quit(3)
		return
	await shot("ranked-season-battle")
	lead.queue_free()
	DirAccess.remove_absolute("user://relay_client.cfg")
	var pairs = []
	for name in ["Aysel", "Elvin", "Nigar", "Rauf"]:
		var client = open_client(name)
		pairs.append(client)
		client.visible = false
	for client in pairs:
		if not await until(func(): return not client.account.is_empty()):
			quit(4)
			return
		client.transmit({"kind":"queue_pairs"})
	if not await until(func(): return pairs.all(func(client): return client.room.get("players", []).size() == 4)):
		quit(5)
		return
	pairs[int(pairs[0].room.activeSeat)].visible = true
	await shot("online-2v2")
	for client in pairs:
		client.queue_free()
	DirAccess.remove_absolute("user://relay_client.cfg")
	var duel = [open_client("Sahil"), open_client("İsmayıl")]
	for client in duel:
		client.visible = false
	for client in duel:
		if not await until(func(): return not client.account.is_empty()):
			quit(6)
			return
		client.transmit({"kind":"queue"})
	if not await until(func(): return duel.all(func(client): return client.room.get("players", []).size() == 2)):
		quit(7)
		return
	duel[int(duel[0].room.activeSeat)].visible = true
	var active = duel[int(duel[0].room.activeSeat)]
	var watching = duel[1 - int(duel[0].room.activeSeat)]
	await shot("online-duel")
	var attack: Dictionary = active.room.moves.filter(func(move): return move.action == "attack")[0]
	var target := int(attack.target)
	var tiles = active.find_children("*", "Button", true, false)
	var inactive_tiles = watching.find_children("*", "Button", true, false)
	assert(inactive_tiles.filter(func(tile): return tile.has_meta("cell") and not tile.disabled).is_empty())
	var target_tile = tiles.filter(func(tile): return tile.get_meta("cell", -1) == target)[0]
	assert(not target_tile.disabled)
	target_tile.pressed.emit()
	assert(active.selected_cell == target and active.forecast(active.room.state, attack).contains("1 atış"))
	await shot("online-duel-forecast")
	var confirmation = active.find_children("*", "Button", true, false).filter(func(item): return item.text == "Hücum · Təsdiq et")[0]
	var revision := int(active.room.state.revision)
	var shots := int(active.room.state.units.filter(func(unit): return unit.id == active.room.actorId)[0].shots)
	var actor_id := int(active.room.actorId)
	confirmation.pressed.emit()
	confirmation.pressed.emit()
	assert(active.waiting_for_command)
	if not await until(func(): return active.room.state.revision > revision and watching.room.state.revision > revision):
		quit(8)
		return
	assert(active.room.state.revision == revision + 1)
	assert(active.room.state.units.filter(func(unit): return int(unit.id) == actor_id)[0].shots == shots - 1)
	assert(active.room.state == watching.room.state and not active.waiting_for_command)
	print("PASS target preview, one accepted confirmation, opposing player turn lock and shared state")
	print("PASS rendered ranked season and its battle, online 2v2 and duel through live server")
	quit()
