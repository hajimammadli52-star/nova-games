extends SceneTree
const Profile = preload("res://profile.gd")
const Battle = preload("res://battle.gd")
var failures:Array = []
var seq:int = 0
var save_path = "user://test-profile-%s.json" % OS.get_process_id()

func check(value:bool, description:String):
	if not value:
		failures.append(description)
		printerr("FAIL ",description)

func finish(store, encounter:String, outcome:String = "win"):
	seq += 1
	var id = "battle-%d" % seq
	var events = [{"seq":1,"text":"Zərbə"}]
	check(store.persist_battle({"id":id,"node_id":encounter,"revision":1,"events":events}),"start "+encounter)
	check(store.finish_battle(id,encounter,outcome,events,1),"finish "+encounter)
	check(store.finish_battle(id,encounter,outcome,events,1),"retry "+encounter)
	return id

func clean(path:String):
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+ext))

func run_route(path:String,route:Array):
	clean(path)
	var s = Profile.new(path)
	check(not s.load_game(),"clean launch")
	check(s.create_profile("Ayla"),"create profile")
	check(s.state.army[0].count == 8 and s.state.army[1].count == 4,"starting recruits")
	check(not s.move_stack(0, -1) and s.move_stack(1, 0),"reorder army with valid bounds")
	var reordered = Profile.new(path)
	check(reordered.load_game() and reordered.state.army[0].type == "archer", "reordered army survives reopening")
	var deployment = preload("res://battle.gd").encounter(reordered.node("hunt"), reordered.state.army, 42)
	check(deployment.units[0].type == "archer" and deployment.units[0].cell == 20 and deployment.units[1].cell == 50, "stored order controls deployment")
	check(s.move_stack(0, 1), "restore starter order")
	check(not s.available("hunt"),"army confirmation required")
	check(s.split_stack(0,3) and s.state.army[0].count == 5 and s.state.army[2].count == 3,"split 3+5")
	check(s.merge_stacks(0,2) and s.state.army[0].count == 8,"merge")
	for i in 5:
		check(s.split_stack(0,1),"fill army")
	check(not s.split_stack(0,1),"reject eighth slot")
	for i in 5:
		check(s.merge_stacks(0,2),"restore full army")
	check(s.confirm_army(),"confirm army")
	finish(s,"hunt")
	var reopened = Profile.new(path)
	check(reopened.load_game(),"reopen at result")
	s = reopened
	check(s.state.screen == "result" and s.state.history.size() == 1 and s.state.xp == 40 and s.state.gold == 30,"exactly once reward")
	check(s.state.bag == ["bow"] and s.state.army[0].count == 8 and s.available(route[0]),"next point opens and army persists")
	check(s.equip("bow") and s.bow_bonus() == 1,"equip bow")
	check(s.next_level_xp() == 100 and s.campaign_next().size() == 2,"campaign and level recommendations")
	check(not s.leave_result("fort") and s.state.screen == "result" and s.state.xp == 40,"locked destination preserves reward screen")
	check(s.leave_result(route[0]),"leave result for branch")
	reopened = Profile.new(path)
	check(reopened.load_game() and reopened.state.screen == "encounter" and reopened.state.selected_node == route[0],"direct branch survives reload")
	s = reopened
	finish(s,route[0],"loss")
	check(not s.available("fort") and s.state.gold == 30 and s.state.xp == 40,"no reward on loss")
	finish(s,route[0])
	check(s.campaign_next().size() == 1 and s.campaign_next()[0].id == route[1],"finished branch removed from recommendation")
	check(s.level() == 2 and not s.available("guild"),"second level gate")
	check(s.build() and not s.build(),"unique tower")
	check(s.recruit() and s.state.army[-1].type == "ranger","ranger")
	check(s.buy("longbow","test-tx") and s.buy("longbow","test-tx") and s.state.bag.count("longbow") == 1,"idempotent purchase")
	check(s.equip("longbow") and s.bow_bonus() == 1 and s.equip("") and s.bow_bonus() == 0,"swap bonuses")
	check(s.sell("longbow"),"sell")
	finish(s,route[1])
	check(s.available("fort"),"fort gate")
	check(not s.available("patrol"), "Patrol gated by finale")
	finish(s,"fort")
	check(s.state.flags.has("harbor_free") and s.available("patrol"),"epilogue opens patrol")
	finish(s,"patrol")
	check(s.level() == 3 and s.available("guild"),"unlock guild")
	finish(s,"guild","loss")
	check(s.available("guild") and not s.state.guild,"failed admission")
	finish(s,"guild")
	check(s.state.guild and s.available("daily"),"membership")
	finish(s,"daily","loss")
	check(s.available("daily") and s.available("daily_ferry"),"a loss does not spend the daily win")
	finish(s,"daily")
	check(not s.available("daily") and not s.available("daily_ferry"),"one victory across the daily list")
	check(s.leave_result("", "guild_hall"),"return directly to the guild hall")
	reopened = Profile.new(path)
	check(reopened.load_game() and reopened.state.screen == "guild_hall" and reopened.daily_complete(),"guild hall and daily result survive a reload")
	s = reopened
	check(s.buy("harbor_coat","coat-tx") and s.buy("beacon_badge","badge-tx")
		and s.equip("harbor_coat") and s.equip("beacon_badge"),"equip armor and badge")
	reopened = Profile.new(path)
	check(reopened.load_game() and reopened.equipment_bonus("zireh","defense") == 1
		and reopened.equipment_bonus("nişan","mana") == 2,"separate equipment slots survive reload")
	s = reopened
	check(s.sell("harbor_coat") and s.equipped_item("zireh").is_empty()
		and s.equipped_item("nişan") == "beacon_badge","selling equipped armor clears just its slot")
	s.state.daily_date = "2000-01-01"
	check(s.available("daily") and s.available("daily_ferry"),"previous UTC day reopens both contracts")
	var xp_before = int(s.state.xp)
	for i in 3:
		finish(s,"season")
	check(s.state.season.points == 36 and s.state.xp == xp_before and not s.available("season"),"separate seasonal progression, daily limit")
	s.state.season.date = "2000-01-01"
	var pending = {"id":"season-expiry","node_id":"season","revision":1,"events":[]}
	check(s.persist_battle(pending),"start before seasonal deadline")
	s.state.season.ends_at = Time.get_unix_time_from_system() - 1
	check(s.finish_battle(pending.id,pending.node_id,"win",[],0),"finish after seasonal deadline")
	check(s.state.season.frozen and s.state.season.points == 36 and not s.available("season"),"points freeze at seasonal deadline")
	check(s.leave_result(),"stage backup")
	var good = s.state.duplicate(true)
	check(s.set_screen("hero"),"new primary")
	var file = FileAccess.open(path,FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	s = Profile.new(path)
	check(s.load_game() and s.state.screen == good.screen and s.state.xp == good.xp,"recover backup")
	check(s.set_screen("map"),"write over broken primary")
	s = Profile.new(path)
	check(s.load_game() and s.state.screen == "map","verify healed save")
	clean(path)

func replay_with_reopens() -> void:
	clean(save_path)
	var profile := Profile.new(save_path)
	if not profile.create_profile("Ayla") or not profile.confirm_army():
		check(false, "prepare battle saved each turn")
		return
	var uninterrupted := Battle.encounter(profile.node("hunt"), profile.state.army, 42, {"id":"each-turn"})
	uninterrupted.phase = "active"
	Battle.start_replay(uninterrupted)
	uninterrupted.equipment_loadout = []
	if not profile.persist_battle(uninterrupted):
		check(false, "persist opening turn")
		return
	while uninterrupted.outcome.is_empty():
		var reloaded := Profile.new(save_path)
		if not reloaded.load_game():
			check(false, "load battle before turn %d" % uninterrupted.activations)
			return
		var resumed: Dictionary = reloaded.state.battle
		var action := Battle.ai(uninterrupted)
		var resumed_action := Battle.ai(resumed)
		check(action.action == resumed_action.action and int(action.target) == int(resumed_action.target),
			"same action chosen after reopening")
		if not Battle.apply(uninterrupted, action) or not Battle.apply(resumed, resumed_action):
			check(false, "execute same legal action after reopening")
			return
		var expected: Dictionary = JSON.parse_string(JSON.stringify(uninterrupted, "", true, true))
		var actual: Dictionary = JSON.parse_string(JSON.stringify(resumed, "", true, true))
		check(expected == actual, "turn %d matches without reopening" % resumed.activations)
		if not reloaded.persist_battle(resumed):
			check(false, "persist battle after turn %d" % resumed.activations)
			return
		profile = reloaded
	check(uninterrupted.outcome == "win", "battle still ends in a victory")
	check(profile.finish_battle(uninterrupted.id, "hunt", uninterrupted.outcome, uninterrupted.events),
		"finish matching battle")
	check(profile.load_game() and profile.state.history.size() == 1 and profile.state.gold == 30
		and profile.state.xp == 40, "reopen result after saving every turn")
	clean(save_path)

func actual_defeat() -> void:
	var profile := Profile.new(save_path)
	if not profile.create_profile("Ayla") or not profile.confirm_army():
		check(false, "prepare real defeat")
		return
	var battle := Battle.encounter(profile.node("hunt"), [{"type":"archer","count":1}], 42, {"id":"first-defeat"})
	battle.phase = "active"
	battle.units[0].cell = 28
	battle.units[0].hp = 1
	Battle.start_replay(battle)
	check(Battle.apply(battle, Battle.DEFEND) and Battle.apply(battle, {"action":"attack","target":28}),
		"enemy takes the action that causes defeat")
	check(battle.outcome == "loss" and battle.units[0].hp == 0, "last allied stack causes a defeat")
	check(profile.persist_battle(battle) and profile.finish_battle(battle.id, "hunt", battle.outcome, battle.events, 1),
		"record real defeat")
	var reopened := Profile.new(save_path)
	check(reopened.load_game() and reopened.state.result.get("outcome") == "loss"
		and reopened.state.gold == 0 and reopened.state.xp == 0 and reopened.available("hunt")
		and not reopened.available("forest"), "reopen defeat with retry and no branch unlock")
	clean(save_path)

func _initialize():
	replay_with_reopens()
	actual_defeat()
	run_route(save_path,["forest","coast"])
	run_route(save_path,["coast","forest"])
	var report_save = Profile.new(save_path)
	check(report_save.create_profile("Ayla") and report_save.confirm_army(),"prepare casualty report")
	var units = [
		{"type":"spear","team":0,"initial_count":3,"hp":14},
		{"type":"spear","team":0,"initial_count":5,"hp":0},
		{"type":"bandit","team":1,"initial_count":3,"hp":8},
	]
	check(report_save.persist_battle({"id":"test-report","node_id":"hunt","activations":9,"units":units}),"stage casualty report")
	check(report_save.finish_battle("test-report","hunt","draw",[],6),"commit casualty report")
	var report: Dictionary = report_save.state.result.report
	check(report.allied.spear == {"survived":2,"lost":6} and report.allied.size() == 1,"combine split stacks and count partially injured survivors")
	check(report.opposing_losses == 2 and report.turns == 9 and report_save.state.xp == 0,"count opposing losses on a draw without reward")
	clean(save_path)
	var retreat_save = Profile.new(save_path)
	check(retreat_save.create_profile("Ayla") and retreat_save.confirm_army(),"prepare retreat test")
	var battle = preload("res://battle.gd").encounter(retreat_save.node("hunt"), retreat_save.state.army, 64, {"id":"retreat-test"})
	check(retreat_save.persist_battle(battle) and not retreat_save.retreat_battle("stale-id"),"reject mismatched battle ID")
	check(retreat_save.retreat_battle("retreat-test") and not retreat_save.retreat_battle("retreat-test"),"save retreat exactly once")
	var reopened = Profile.new(save_path)
	check(reopened.load_game() and reopened.state.result.retreated and reopened.state.history.size() == 1,"recover single retreat result")
	check(reopened.state.result.events.back().action == "retreat" and reopened.state.result.events.back().has("frame"),"deployment retreat has replay frames")
	check(reopened.state.xp == 0 and reopened.state.gold == 0 and reopened.state.flags.is_empty() and reopened.available("hunt"),"retreat leaves rewards and eligibility unchanged")
	clean(save_path)
	var gear_save = Profile.new(save_path)
	check(gear_save.create_profile("Ayla") and gear_save.confirm_army(),"prepare equipment wear test")
	finish(gear_save,"hunt")
	check(gear_save.equip("bow") and gear_save.durability("bow") == 12,"old reward starts with full condition")
	for index in 12:
		var id := "wear-%d" % index
		check(gear_save.persist_battle({"id":id,"node_id":"duel","activations":1}),"stage equipment wear")
		check(gear_save.finish_battle(id,"duel","loss",[]) and gear_save.finish_battle(id,"duel","loss",[]),"wear applies once per result")
		check(gear_save.durability("bow") == 11 - index,"one point of wear")
	check(gear_save.bow_bonus() == 0 and not gear_save.equip("bow"),"broken equipment grants no bonus")
	check(gear_save.buy("bow","duplicate-bow") and gear_save.bow_bonus() == 1,"buying a second copy doesn't overwrite the old condition")
	var gold: int = gear_save.state.gold
	check(gear_save.repair("bow") and gear_save.state.gold == gold - 12,"repair charges only for lost condition")
	check(not gear_save.repair("bow"),"repair cannot charge again at full condition")
	reopened = Profile.new(save_path)
	check(reopened.load_game() and reopened.item_condition(reopened.state,"bow") == [12,12],"both repaired copies persist")
	clean(save_path)
	var harbor = Profile.new(save_path)
	check(harbor.create_profile("Ayla") and harbor.material_count("wood") == 0, "new harbor starts without stock")
	check(harbor.start_job("dock",100) and not harbor.start_job("mining",101), "one harbor job at a time")
	var first_shift: String = harbor.active_job().id
	reopened = Profile.new(save_path)
	check(reopened.load_game() and reopened.job_remaining(150) == 25, "active harbor work persists across restart")
	harbor = reopened
	check(not harbor.claim_job(first_shift,174) and harbor.state.gold == 0, "earnings cannot be claimed early")
	check(harbor.claim_job(first_shift,175) and not harbor.claim_job(first_shift,176) and harbor.state.gold == 12, "work pays exactly once")
	check(harbor.start_job("woodcutting",176) and not harbor.claim_job(first_shift,221), "old claim cannot collect a different job")
	check(harbor.claim_job(harbor.active_job().id,221) and harbor.material_count("wood") == 2, "wood gathering credits inventory")
	check(harbor.start_job("mining",222) and harbor.claim_job(harbor.active_job().id,282)
		and harbor.material_count("ore") == 2, "mining credits ore")
	check(not harbor.build_storehouse() and not harbor.trade_material("wood","buy",20,"unaffordable")
		and not harbor.trade_material("ore","sell",3,"no-stock"), "unaffordable harbor commands leave state intact")
	check(harbor.start_job("dock",300) and harbor.claim_job(harbor.active_job().id,375), "new shift after gathering")
	check(harbor.trade_material("wood","buy",1,"buy-wood") and harbor.trade_material("wood","buy",1,"buy-wood")
		and not harbor.trade_material("ore","buy",1,"buy-wood"), "trade receipt cannot be replayed for a different purchase")
	check(harbor.material_count("wood") == 3 and harbor.state.gold == 16, "duplicate market purchase charges once")
	check(harbor.build_storehouse() and not harbor.build_storehouse() and harbor.state.gold == 1
		and harbor.material_count("wood") == 0 and harbor.material_count("ore") == 0, "storehouse consumes currency and materials once")
	check(harbor.start_job("woodcutting",376) and harbor.claim_job(harbor.active_job().id,421)
		and harbor.material_count("wood") == 3, "storehouse improves new gathering jobs")
	check(harbor.trade_material("wood","sell",2,"sell-wood") and harbor.trade_material("wood","sell",2,"sell-wood"), "market sale is replay-safe")
	reopened = Profile.new(save_path)
	check(reopened.load_game() and reopened.state.gold == 9 and reopened.material_count("wood") == 1
		and reopened.active_job().is_empty() and reopened.state.economy[-1].quantity == -2, "harbor balances and signed trade quantity persist")
	clean(save_path)
	if failures.is_empty():
		print("PASS profile / campaign / guild / equipment / harbor economy / replay record / seasonal state / recovery (both routes)")
	quit(0 if failures.is_empty() else 1)
