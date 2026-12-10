extends SceneTree

# Launch the project's configured entry point in a fresh process for each phase.
# Only the public UI can change the game state. State reads are test assertions.
const Combat = preload("res://battle.gd")
var game
var phase: String
var snapshots := OS.get_environment("NOVA_SCREENSHOTS")
var checked_counter_exchange := false

func _initialize() -> void:
	phase = OS.get_cmdline_user_args()[0]
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL ", phase, ": ", detail)
		OS.kill(OS.get_process_id())

func frame() -> void:
	await process_frame
	await process_frame

func find_button(key: String) -> BaseButton:
	for control in game.find_children("*", "BaseButton", true, false):
		if control.is_visible_in_tree() and str(control.get_meta("action_id", "")) == key:
			return control
	return null

func actions() -> Array:
	var ids := []
	for control in game.find_children("*", "BaseButton", true, false):
		if control.is_visible_in_tree():
			ids.append(str(control.get_meta("action_id", control.name)))
	return ids

func click(key: String) -> void:
	var button := find_button(key)
	check(button != null, "Missing control %s, available %s" % [key, actions()])
	check(not button.disabled, "Disabled control " + key)
	var parent: Node = button.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			parent.ensure_control_visible(button)
		parent = parent.get_parent()
	await frame()
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await frame()

func screenshot(label: String) -> void:
	if snapshots.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var file := snapshots.path_join(label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, "Writing " + file)

func fight() -> void:
	for attempt in 220:
		if find_button("result_leave") != null:
			return
		var b: Dictionary = game.store.state.battle
		if b.is_empty() or b.outcome != "" or Combat.active(b).team != 0:
			await create_timer(0.08).timeout
			continue
		var cmd: Dictionary = Combat.ai(b)
		if cmd.action == "spell":
			await click("spell")
		if cmd.action in ["attack","move","break","spell","siege"]:
			var key := "cell_%d" % int(cmd.target)
			await click(key)
			await click(key)
		else:
			await click(cmd.action)
		if not checked_counter_exchange and cmd.action == "attack":
			var events: Array = game.store.state.battle.get("events",[])
			if events.size() >= 2 and events[-1].action == "counter" and events[-2].action == "attack":
				var lines := combat_exchange_lines()
				check(lines.has(events[-2].text) and lines.has("Cavab · " + events[-1].text.trim_suffix(" (cavab)")),
					"Attack and its retaliation display both damage and loss reports")
				checked_counter_exchange = true
				await screenshot("combat-exchange")
	check(false, "Battle never reached the result screen")

func combat_exchange_lines() -> Array:
	var panels: Array[Node] = game.find_children("*","PanelContainer",true,false)
	for panel in panels:
		if panel.has_meta("combat_exchange"):
			return panel.find_children("*","Label",true,false).map(func(item): return item.text)
	return []

func check_speaker(id: String, message_contains: String = "") -> void:
	var speakers: Array[Node] = game.find_children("*", "HBoxContainer", true, false)
	for candidate in speakers:
		if candidate.get_meta("story_speaker", "") == id:
			var portraits: Array[Node] = candidate.find_children("*", "TextureRect", true, false)
			check(not portraits.is_empty() and portraits[0].texture != null, "Portrait loads for " + id)
			if not message_contains.is_empty():
				var labels := candidate.find_children("*", "Label", true, false)
				check(labels.any(func(line): return message_contains in line.text), "Story message contains " + message_contains)
			return
	check(false, "Missing story speaker " + id)

func route_status(id: String) -> String:
	var point := find_button("node_" + id)
	check(point != null, "Map shows route point " + id)
	return point.get_meta("campaign_status","")

func check_map_text(marker: String, expected: String) -> void:
	var map_labels: Array[Node] = game.find_children("*", "Label", true, false)
	check(map_labels.any(func(item): return item.has_meta(marker) and expected in item.text),
		"Map shows " + expected)

func read_briefing() -> Dictionary:
	var board = game.find_child("BriefingBoard", true, false)
	check(board != null and game.store.state.battle.is_empty(), "Briefing shows the field before creating a battle")
	var roster: Array[Node] = game.find_children("*", "HBoxContainer", true, false)
	check(roster.filter(func(item): return item.has_meta("briefing_unit")).size() == board.layout.units.size(),
		"Both sides list every stack in the preview")
	return board.layout

func check_deployment(preview: Dictionary, encounter_id: String) -> void:
	var live: Dictionary = game.store.state.battle
	check(live.get("phase") == "deployment" and live.node_id == encounter_id, "Starts the previewed encounter")
	check(preview.units == live.units and preview.blocks == live.blocks and preview.walls == live.walls,
		"Deployment matches the preview roster and terrain")
	check(preview.mana == live.mana and preview.get("siege_charges",0) == live.get("siege_charges",0),
		"Deployment matches the preview spells and siege supplies")

func check_initiative_strip() -> void:
	var battle: Dictionary = game.store.state.battle
	var entries: Array[Node] = game.find_children("*","PanelContainer",true,false)
	entries = entries.filter(func(entry): return entry.has_meta("initiative_unit"))
	var order := entries.map(func(entry): return entry.get_meta("initiative_unit"))
	check(order == Combat.queue(battle,3) and order[0] == Combat.active(battle).id,
		"Initiative strip shows the engine's next three activations")
	for i in entries.size():
		var unit: Dictionary = battle.units[order[i]]
		var portrait: TextureRect = entries[i].find_children("*","TextureRect",true,false)[0]
		var captions: Array[Node] = entries[i].find_children("*","Label",true,false)
		check(unit.hp > 0 and portrait.texture != null and entries[i].get_meta("current_turn") == (i == 0),
			"Each living stack has a portrait and only the active stack is marked")
		check(captions[0].text == Combat.DEFINITIONS.data[unit.type].label
			and captions[1].text == ("Bizim" if unit.team == 0 else "Rəqib"),
			"Initiative names each stack and identifies its side")

func encounter(key: String, select_node: bool = true, result_action: String = "result_leave") -> void:
	if select_node:
		await click("node_" + key)
	var expected := {"forest":"forester","coast":"ferrier","fort":"engineer","patrol":"keeper","guild":"keeper"}
	if expected.has(key):
		check_speaker(expected[key])
		await screenshot("story-" + key)
	if key == "forest":
		var vista: TextureRect = game.find_child("ForestVista",true,false)
		check(vista != null and vista.texture.resource_path.ends_with("forest_ambush.webp"), "Forest has its own illustrated briefing")
		check(game.sound.ambience_track == "forest" and game.sound.ambience.playing != game.muted, "Forest briefing selects the woodland sound")
	elif key == "coast":
		check(game.sound.ambience_track == "harbor", "Coast briefing selects the harbor sound")
	var preview := read_briefing()
	if key == "fort":
		check(preview.walls.size() == 3 and preview.siege_charges == 2, "Castle briefing displays siege terrain")
	if key == "wave":
		check(preview.walls.size() == 3, "Wave briefing displays its generated barricades")
	if key == "pairs":
		check(preview.units.any(func(unit): return unit.owner == 2), "Pairs briefing includes the allied captain")
	if key == "season":
		check(preview.units[0].type == "ranger", "Season briefing uses the event army")
	await click("encounter_start")
	check_deployment(preview,key)
	await click("deploy_start")
	if key == "forest":
		check(game.tile_nodes[0].forest and game.sound.ambience_track == "forest"
			and game.sound.ambience.volume_db == -8.0, "Forest battle retains the location and quieter ambience")
		await screenshot("forest-battle")
	if key in ["duel", "pairs", "wave", "season"]:
		await screenshot(key + "-battle")
	if key == "season":
		var rival_cell: int = game.store.state.battle.units[-1].cell
		await click("spell")
		check(game.tile_nodes[rival_cell].target_action == "spell", "Spell target replaces normal attack marker")
		check(game.tile_nodes.values().all(func(tile): return tile.target_action in ["", "spell"]), "Spell mode hides movement targets")
		await click("cell_%d" % rival_cell)
		await screenshot("spell-target")
		await click("cell_%d" % rival_cell)
		check(game.tile_nodes[rival_cell].poisoned, "Poison status displayed on the target")
	await fight()
	if key == "forest":
		var backdrop: TextureRect = game.find_child("LocationBackdrop",true,false)
		check(backdrop.texture.resource_path.ends_with("forest_ambush.webp")
			and game.sound.ambience_track == "forest", "Forest victory keeps the location")
	if key == "forest" or key == "coast":
		var first_branch := key == ("coast" if OS.get_environment("NOVA_COAST_FIRST") == "1" else "forest")
		var next_goal := "gəmi bileti qalıb" if key == "forest" else "yan qapının açarı qalıb"
		if not first_branch:
			next_goal = "Qala yolu açıldı"
		check_speaker(expected[key], next_goal)
	elif key == "fort":
		check_speaker("engineer", "ilk gəmilər sahilə yanaşır")
	elif key == "patrol":
		check_speaker("keeper", "Mayak yenidən gəmilərə yol göstərir")
	elif key == "guild":
		check_speaker("keeper", "İlk növbəni gildiyadan seçə bilərsən")
	await screenshot(key)
	await click(result_action)
	if key == "forest":
		check(game.sound.ambience_track == "harbor", "Leaving the forest restores the harbor")

func run() -> void:
	check(change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) == OK, "Load main scene")
	await scene_changed
	game = current_scene
	await frame()
	if phase == "first":
		var field = game.find_child("HeroName", true, false)
		check(field != null, "Clean profile should show character creation")
		check(game.sound.ambience.playing and game.sound.ambience.stream.loop, "The harbor sound starts with a loop")
		await screenshot("welcome")
		field.text = "Araz"
		field.text_changed.emit(field.text)
		await click("create")
		check(game.store.state.army.size() == 2, "Two starter stacks")
		var model: TextureRect = game.find_child("ArmyShowcase",true,false)
		check(model != null and model.texture.get_width() == 384, "Army details show the close-up Blender render")
		check(find_button("army_up").disabled, "First slot cannot be moved up")
		await click("slot_1")
		await click("army_up")
		check(game.slot == 0 and game.store.state.army[0].type == "archer", "Move preserves the selected stack")
		await screenshot("army-order")
		await click("army_down")
		check(game.slot == 1 and find_button("army_down").disabled, "Last slot cannot be moved down")
		await click("slot_0")
		await click("split")
		check(game.store.state.army.size() == 3, "Army split")
		await click("merge")
		check(game.store.state.army.size() == 2, "Army merge")
		await click("army_confirm")
		await click("hero")
		check(game.store.state.bag.is_empty(), "New hero has empty inventory")
		await click("castle")
		await click("build")
		check(game.store.state.buildings.is_empty() and not game.notice.is_empty(), "Locked tower explains refusal")
		await click("map")
		check(route_status("hunt") == "available", "First route point is open")
		check(route_status("forest") == "locked" and route_status("coast") == "locked", "Both branches begin locked")
		check_map_text("campaign_supplies","Bitki açarı ○  ·  Gəmi bileti ○")
		await screenshot("route-start")
		await click("node_hunt")
		check_speaker("commander")
		await screenshot("story-hunt")
		var preview := read_briefing()
		check(preview.units.size() == 3 and preview.units[1].shots == 6 and preview.blocks.size() == 2,
			"First hunt briefing lists two allied stacks, one enemy and two obstacles")
		await click("encounter_start")
		check_deployment(preview,"hunt")
		await click("deploy_unit_0")
		check(game.selected == 20 and game.tile_nodes[21].target_action == "deploy_move"
			and game.tile_nodes[50].target_action == "deploy_swap" and game.tile_nodes[29].target_action.is_empty(),
			"Deployment identifies the selected stack, empty destinations and swaps")
		await screenshot("deployment-targets")
		var formation := JSON.stringify(game.store.state.battle)
		await click("cell_29")
		check(game.selected == 20 and JSON.stringify(game.store.state.battle) == formation,
			"Invalid deployment keeps both selection and saved formation")
		await click("cell_50")
		check(game.store.state.battle.units[0].cell == 50 and game.store.state.battle.units[1].cell == 20,
			"Touching a marked ally swaps both stacks")
		await screenshot("deployment-swap")
		await click("deploy_unit_0")
		await click("cell_20")
		await click("cell_20")
		await click("cell_21")
		await click("cell_50")
		await click("cell_51")
		check(game.store.state.battle.units[0].cell == 21 and game.store.state.battle.units[1].cell == 51, "Both starting stacks moved")
		await click("deploy_start")
		await click("mute")
		check(not game.sound.ambience.playing, "Harbor ambience stays off during the first hunt")
		check_initiative_strip()
		await screenshot("battle")
		await click("cell_0")
		check(game.selected == -1 and not game.notice.is_empty(), "Invalid target cannot select an action")
		await click("cell_29")
		check("zərər yarıya düşür" in game.notice and "1 atış" in game.notice, "Long-range forecast visible before attack")
		check(game.tile_nodes[29].target_action == "attack", "Attack target uses a separate marker")
		await screenshot("ranged-forecast")
		await click("cell_29")
		check(game.store.state.battle.units[1].shots == 5, "First ranged attack consumed one shot")
		check_initiative_strip()
		var shot_lines := combat_exchange_lines()
		check(shot_lines.size() == 2 and "zərər" in shot_lines[1] and "itki" in shot_lines[1],
			"First shot displays damage and losses without a retaliation")
		await click("cell_25")
		check(game.tile_nodes[22].route_step == 1 and game.tile_nodes[25].route_step == 4, "Movement preview numbers the walking route")
		await screenshot("movement-route")
		await click("cell_25")
		check(game.store.state.battle.units[0].cell == 25, "Spear stack advanced")
		check(not quit_on_go_back, "Android Back must not close the process")
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await frame()
		check(find_button("resume") != null, "Android Back pauses battle")
	elif phase == "continue_battle":
		check(game.page == "battle" and game.store.state.battle.units[0].cell == 25, "Closed app restored intermediate battle")
		check(game.store.state.battle.units[1].shots == 5 and game.store.state.xp == 0, "Ammo preserved and no premature reward")
		await click("mute")
		check_initiative_strip()
		check(not combat_exchange_lines().is_empty(), "Last exchange reopens from the saved event history")
		await fight()
		check(game.store.state.xp == 40 and game.store.state.gold == 30, "First reward credited exactly once")
		check(game.store.available("forest") and game.store.available("coast"), "Campaign fork opened")
		check_speaker("commander", "Karvançılar qarnizona qayıtdılar")
		var report: Dictionary = game.store.state.result.report
		check(report.turns > 0 and report.opposing_losses == 3, "Report records turns and all defeated enemies")
		check(report.allied.spear.survived + report.allied.spear.lost == 8 and report.allied.archer.survived + report.allied.archer.lost == 4, "Report accounts for each allied unit type")
		check(report.allied.spear.lost + report.allied.archer.lost == game.store.state.result.losses, "Detailed losses agree with total")
		await screenshot("result")
	elif phase == "resume":
		check(find_button("result_leave") != null, "Result survives restart")
		check_speaker("commander", "Karvançılar qarnizona qayıtdılar")
		check(game.store.state.xp == 40 and game.store.state.gold == 30, "Reward survived restart exactly once")
		check(game.store.state.result.report == game.store.state.history[0].report, "Report survives restart alongside the reward")
		var saved_profile: String = JSON.stringify(game.store.state)
		await click("replay")
		var origin_frame: Dictionary = game.replay_events[0].frame
		check(game.tile_nodes.size() == 80 and game.tile_nodes[21].role == "spear", "Replay restored player deployment")
		await click("replay_step")
		check(game.replay_events[game.replay_index].frame != origin_frame, "Replay showed changed HP")
		await click("replay_previous")
		check(game.replay_index == 0 and game.tile_nodes[21].role == "spear", "Replay previous restored initial layout")
		await click("replay_last")
		check(game.replay_index == game.replay_events.size() - 1 and not game.replay_running, "Replay jumps to final frame")
		await click("replay_first")
		check(game.replay_index == 0 and game.tile_nodes[21].role == "spear", "Replay first-frame shortcut restores deployment")
		await click("replay_speed")
		await click("replay_play")
		await create_timer(0.65).timeout
		check(game.replay_index >= 1, "Double-speed replay advanced")
		await click("back")
		check(find_button("result_leave") != null and JSON.stringify(game.store.state) == saved_profile, "Replay returned to unchanged saved result")
		check(find_button("result_next_forest") != null and find_button("result_next_coast") != null, "Both campaign choices visible on result")
		await screenshot("campaign-next")
		await click("result_equip")
		check(game.store.bow_bonus() == 1 and game.store.state.gold == 30 and game.store.state.xp == 40, "Bow equipped without affecting the reward")
		var coast_first := OS.get_environment("NOVA_COAST_FIRST") == "1"
		var branch := "coast" if coast_first else "forest"
		await click("result_next_" + branch)
		check(game.page == "encounter" and game.store.state.selected_node == branch and game.store.state.result.is_empty(), "Result opens and saves the selected branch")
		await encounter(branch, false)
		check(find_button("node_" + branch).text.begins_with("✓"), "Map marks completed branches")
		var other_branch := "forest" if coast_first else "coast"
		check(route_status(branch) == "complete" and route_status(other_branch) == "available"
			and route_status("fort") == "locked", "Map shows one branch left and castle locked")
		check_map_text("campaign_supplies","Bitki açarı ○  ·  Gəmi bileti ✓" if coast_first else "Bitki açarı ✓  ·  Gəmi bileti ○")
		await screenshot("route-one-branch")
		await click("node_fort")
		check(find_button("encounter_start").disabled, "Locked castle can be read but the battle cannot start")
		check(game.store.requirement("fort") == ("Meşədə bitki açarını tap." if coast_first else "Sahildən gəmi biletini al."),
			"Castle briefing names the missing branch requirement")
		await screenshot("route-fort-locked")
		await click("back")
		await click("guild_hall")
		check(find_button("node_guild").disabled and find_button("node_daily") == null, "Level two cannot enter guild or view daily contracts")
		await screenshot("guild-locked")
		await click("back")
		await click("castle")
		await click("build")
		await click("recruit")
		var gold_before: int = game.store.state.gold
		await click("buy")
		check(game.store.state.gold == gold_before, "Shop waits for confirmation")
		var confirm = find_button("confirm_buy")
		check(confirm != null, "Shop confirmation exists")
		confirm.pressed.emit()
		confirm.pressed.emit()
		check(game.store.state.gold == gold_before - 25 and game.store.state.bag.count("longbow") == 1, "Duplicate confirmation charges once")
		await screenshot("castle")
		await click("map")
		await encounter(other_branch)
		check(route_status("forest") == "complete" and route_status("coast") == "complete"
			and route_status("fort") == "available", "Both routes join at the open castle")
		check_map_text("campaign_supplies","Bitki açarı ✓  ·  Gəmi bileti ✓")
		await screenshot("route-fort-open")
		await encounter("fort")
		check(game.store.state.xp == 220 and "harbor_free" in game.store.state.flags, "Both branches and fort rewards")
		check(route_status("fort") == "complete" and route_status("patrol") == "available", "Lighthouse opens after the castle")
		await encounter("patrol")
		check_map_text("campaign_hint","Gildiya sınağı")
		await screenshot("route-campaign-finished")
		check(game.store.level() == 3 and game.store.state.xp == 280, "Patrol grants 60 XP and unlocks guild level")
		await click("guild_hall")
		await encounter("guild", true, "result_guild_hall")
		check(game.store.state.guild, "Guild admission resulted in membership")
		check(game.page == "guild_hall" and not find_button("node_daily").disabled and not find_button("node_daily_ferry").disabled, "Admission immediately opens both contracts")
		await screenshot("guild-contracts")
		await encounter("daily_ferry" if coast_first else "daily", true, "result_guild_hall")
		check(find_button("node_daily").disabled and find_button("node_daily_ferry").disabled, "Daily win closes both contracts")
		await screenshot("guild-completed")
		await click("back")
		await click("node_duel")
		await click("encounter_start")
		await click("deploy_start")
		var before_retreat: String = JSON.stringify(game.store.state)
		await click("pause")
		await click("retreat")
		await screenshot("retreat-confirmation")
		await click("cancel_retreat")
		check(find_button("resume") != null and JSON.stringify(game.store.state) == before_retreat, "Cancelling retreat keeps the exact saved battle")
		var old_army: Array = game.store.state.army.duplicate(true)
		var old_xp: int = game.store.state.xp
		var old_gold: int = game.store.state.gold
		await click("retreat")
		await click("confirm_retreat")
		check(game.store.state.result.retreated and game.store.state.battle.is_empty(), "Confirmed retreat ends the encounter")
		check(game.store.state.army == old_army and game.store.state.xp == old_xp and game.store.state.gold == old_gold, "Retreat leaves army and rewards intact")
		await screenshot("retreat-result")
		await click("result_retry")
		await click("encounter_start")
		await click("deploy_start")
		await click("auto_battle")
		await click("pause")
		await create_timer(.52).timeout
		check(game.store.state.battle.activations == 0, "Pausing cancels pending player AI turn")
		await click("resume")
		for tick in 35:
			if game.store.state.battle.activations > 0:
				break
			await create_timer(.05).timeout
		check(game.store.state.battle.activations > 0 and game.auto_battle, "Player AI turns advance after resuming")
		await screenshot("auto-battle")
		await click("auto_battle")
		check(not game.auto_battle, "Player can take control mid-battle")
		await fight()
		await screenshot("duel")
		await click("result_leave")
		for key in ["pairs", "wave", "season"]:
			await encounter(key)
		var history: Array = game.store.state.history
		var wave_record: Dictionary = history[-2]
		check(wave_record.events.any(func(e): return e.get("wave", 0) == 3), "Three waves in one encounter")
		check(game.store.state.season.attempts == 1, "Seasonal attempt recorded")
		await click("journal")
		check(actions().filter(func(id): return id.begins_with("journal_entry_")).size() == 6, "Journal limits each page to six records")
		await click("journal_next")
		check(find_button("journal_entry_0") != null, "Second page shows the oldest first hunt")
		var filter: OptionButton = game.find_child("JournalFilter", true, false)
		filter.item_selected.emit(3)
		await frame()
		check(actions().filter(func(id): return id.begins_with("journal_entry_")).is_empty(), "Empty outcome filter renders no records")
		filter = game.find_child("JournalFilter", true, false)
		filter.item_selected.emit(4)
		await frame()
		var retreat_index: int = history.find_custom(func(record): return record.get("retreated", false))
		check(actions().filter(func(id): return id.begins_with("journal_entry_")).size() == 1, "Retreat filter hides other outcomes")
		await click("journal_entry_%d" % retreat_index)
		await screenshot("journal-retreat")
		await click("replay_%d" % retreat_index)
		await click("back")
		check(game.journal_filter == "retreat" and game.journal_selection == retreat_index, "Replay returns to the selected filtered record")
		filter = game.find_child("JournalFilter", true, false)
		filter.item_selected.emit(0)
		await frame()
		await click("journal_entry_%d" % (history.size() - 1))
		await screenshot("journal-result")
		await click("replay_%d" % (history.size() - 1))
		await click("replay_speed")
		await click("replay_step")
		check(game.tile_nodes.size() == 80, "Campaign replay board loaded")
		await screenshot("replay")
		await click("back")
		await click("castle")
		await click("buy_harbor_coat")
		await click("confirm_buy")
		await click("buy_beacon_badge")
		await click("confirm_buy")
		await click("hero")
		await click("equip_harbor_coat")
		await click("equip_beacon_badge")
		check(game.store.equipment_bonus("zireh","defense") == 1 and game.store.equipment_bonus("nişan","mana") == 2
			and game.store.bow_bonus() == 1, "Separate equipment slots apply simultaneously")
		await screenshot("equipment-slots")
		await click("captain")
		await click("faction_fog")
		await click("talent_bulwark")
		check(game.store.faction().recruit == "mistling" and game.store.talent_bonus("defense") == 1, "Faction and talent choices apply")
		await screenshot("faction-talents")
		await click("back")
		await click("mail")
		await click("letter_siege")
		check_speaker("engineer")
		check("siege" in game.store.state.mail_read, "Viewing siege correspondence marks it read")
		await screenshot("harbor-mail")
		await click("back")
		await click("castle")
		await click("recruit")
		check(game.store.state.army.any(func(stack): return stack.type == "mistling"), "Faction changes tower recruitment")
		await click("map")
		await click("cup")
		check(find_button("node_cup_final") != null and not game.store.available("cup_final"), "Cup final starts locked")
		await screenshot("beacon-cup")
		for key in ["cup_opening", "cup_semifinal", "cup_final"]:
			await encounter(key, true, "result_cup")
			check(key in game.store.state.flags and find_button("node_" + key).disabled, "Cup stage is won and cannot pay twice")
		await screenshot("beacon-cup-complete")
		await click("back")
		await click("hero")
		check(game.store.durability("harbor_coat") == 13 and game.store.durability("beacon_badge") == 11,
			"Three cup battles wear both equipped items once each")
		var repair_gold: int = game.store.state.gold
		await screenshot("equipment-durability")
		await click("repair_harbor_coat")
		check(game.store.durability("harbor_coat") == 16 and game.store.state.gold == repair_gold - 6,
			"Repair restores the item and charges for missing condition")
		await click("mail")
		check(find_button("letter_cup") != null, "Cup victory unlocks a letter")
		await click("back")
		await click("castle")
		await click("harbor_work")
		await screenshot("harbor-work")
		await click("job_dock")
		check(game.store.active_job().key == "dock" and game.store.job_remaining() > 0
			and find_button("job_mining") == null, "Working displays one active shift with a countdown")
		await screenshot("active-shift")
		await click("market")
		var merchant: TextureRect = game.find_child("HarborMerchant",true,false)
		check(merchant != null and merchant.texture.get_width() == 320, "The market has Nigar's original Blender portrait")
		var market_balance: int = game.store.state.gold
		await click("market_buy_wood")
		check(game.store.state.gold == market_balance, "Market waits for confirmation")
		var market_confirmation := find_button("market_confirm")
		market_confirmation.pressed.emit()
		market_confirmation.pressed.emit()
		check(game.store.material_count("wood") == 1 and game.store.state.gold == market_balance - 8, "Market confirms a purchase once")
		await screenshot("harbor-market")
		await click("online_market")
		check(is_instance_valid(game.overlay) and game.overlay.market_open, "Market opens the online exchange connection")
		game.overlay.queue_free()
		await process_frame
		await click("market_sell_wood")
		await click("market_confirm")
		check(game.store.material_count("wood") == 0 and game.store.state.gold == market_balance - 4, "Market sells material and credits gold")
		game.play_replay([{"seq":1,"action":"end","text":"Köhnə döyüş qeydi"}])
		check(game.tile_nodes.is_empty() and find_button("back") != null, "Legacy replay retained its event log")
		set_current_scene(null)
		game.queue_free()
		await frame()
	else:
		check(false, "Unknown phase")
	print("PASS UI ", phase)
	quit()
