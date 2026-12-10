extends SceneTree
const Battle = preload("res://battle.gd")
var failures:Array = []
var checks = 0

func check(ok:bool, msg:String) -> void:
	checks += 1
	if not ok:
		failures.append(msg)
		printerr("FAIL: ",msg)

func _initialize() -> void:
	var b = Battle.create()
	check(Battle.active(b).type=="archer","initiative")
	var ready := Battle.queue(b,3)
	check(ready == [1,0,2], "initiative predicts both sides in activation order")
	var after_loss := b.duplicate(true)
	after_loss.units[2].hp = 0
	var before_queue := after_loss.duplicate(true)
	check(Battle.queue(after_loss,3) == [1,0,1] and after_loss == before_queue,
		"initiative skips defeated stacks without changing the battle")
	check(Battle.deploy(b,0,11),"deployment")
	check(not Battle.deploy(b,0,29),"deployment zone")
	check(not Battle.apply(b,{"action":"attack","target":11}),"friendly fire")
	var cmd = Battle.ai(b)
	check(cmd.action=="attack","ranged AI")
	check(Battle.apply(b,cmd) and b.units[1].shots==5,"consume shot")
	var original = b.duplicate(true)
	var interrupted = JSON.parse_string(JSON.stringify(b,"",true,true))
	while original.outcome=="":
		var step = Battle.ai(original)
		if not Battle.apply(original,step) or not Battle.apply(interrupted,step):
			check(false,"restart command validation")
			break
		interrupted = JSON.parse_string(JSON.stringify(interrupted,"",true,true))
	check(original.outcome=="win","first hunt")
	check(JSON.parse_string(JSON.stringify(original.events))==interrupted.events,"restart deterministic log")
	check(original.units[2].hp==interrupted.units[2].hp,"restart HP")
	var blocked = Battle.create()
	blocked.blocks=[21]
	check(Battle.paths(blocked,20)[22]==4,"BFS detour")
	var route = Battle.movement_route(blocked, 20, 22)
	check(route.size() == 4 and route.back() == 22 and 21 not in route, "route traces the shortest walk around the obstacle")
	check(Battle.movement_route(blocked, 20, 21).is_empty() and Battle.movement_route(blocked, 20, 29).is_empty(), "route excludes blocked and occupied targets")
	var charge := Battle.create([{"type":"spear","count":4,"cell":20}],[{"type":"bandit","count":6,"cell":23}],42,{"blocks":[21]})
	var strike_order := {"action":"attack","target":23}
	var plan := Battle.preview(charge,strike_order)
	check(plan.get("approach") == 13 and plan.get("route") == [10,11,12,13] and not plan.ranged,
		"Charge uses the shortest open path with a stable tie break")
	check(Battle.legal(charge).has(strike_order) and Battle.ai(charge) == strike_order,
		"The player's and the AI's legal lists agree on approaching an enemy")
	Battle.start_replay(charge)
	check(Battle.apply(charge,strike_order) and charge.activations == 1 and charge.revision == 1
		and charge.units[0].cell == 13 and charge.units[0].shots == 0,
		"Approach and strike use one activation without spending ammunition")
	check(charge.events.map(func(entry): return entry.action) == ["start","move","attack","counter"]
		and charge.events[1].frame.units[0].cell == 13 and charge.events[2].damage >= plan.min
		and charge.events[2].damage <= plan.max and not charge.events[2].ranged,
		"Replay records the route, strike and retaliation in sequence with the previewed damage")
	var unreachable := Battle.create([{"type":"spear","count":4,"cell":20}],
		[{"type":"bandit","count":6,"cell":23}],42,{"blocks":[21,13,33],"walls":{"22":2,"24":2}})
	var unchanged := unreachable.duplicate(true)
	check(not Battle.apply(unreachable,strike_order) and unreachable == unchanged,
		"Standing out of reach or behind blocked approach cells prevents the attack")
	var ammoless := Battle.create([{"type":"archer","count":3,"cell":20}],
		[{"type":"bandit","count":6,"cell":25}],42,{"blocks":[]})
	var edge_order := {"action":"attack","target":25}
	check(Battle.preview(ammoless,edge_order).ranged,"A clear ranged attack keeps its existing behavior")
	ammoless.units[0].shots = 0
	var edge_plan := Battle.preview(ammoless,edge_order)
	check(edge_plan.get("route",[]).size() == 4 and not edge_plan.ranged,
		"An archer without arrows can close at the exact movement limit")
	ammoless.units[1].cell = 26
	check(not Battle.legal(ammoless).has({"action":"attack","target":26}),
		"One extra step beyond the limit prevents approaching and striking")
	var saved_terrain: Dictionary = JSON.parse_string(JSON.stringify(blocked))
	check(Battle.is_obstacle(saved_terrain,21) and Battle.paths(saved_terrain,20)[22] == 4,
		"restored JSON obstacles preserve the movement detour")
	check(not Battle.deploy(saved_terrain,0,21), "cannot deploy onto a restored JSON obstacle")
	check(not Battle.can_deploy(saved_terrain,0,29) and not Battle.can_deploy(saved_terrain,2,20),
		"deployment preview rejects the enemy side and enemy stacks")
	check(Battle.can_deploy(saved_terrain,0,50) and Battle.deploy(saved_terrain,0,50)
		and saved_terrain.units[0].cell == 50 and saved_terrain.units[1].cell == 20,
		"deployment preview and execution agree on allied swaps")
	var waiting = Battle.create()
	Battle.apply(waiting,Battle.WAIT)
	check(waiting.units[1].waiting,"wait")
	waiting.units[1].time=0
	check(not Battle.legal(waiting).has(Battle.WAIT),"double wait")
	var corner = Battle.create()
	corner.units[1].shots=0
	check(not Battle.legal(corner).has({"action":"attack","target":29}),"empty quiver")
	corner.units[2].cell=51
	corner.units[1].shots=4
	check(Battle.preview(corner,{"action":"attack","target":51}).distance==1,"melee distance")
	Battle.apply(corner,{"action":"attack","target":51})
	check(corner.units[1].shots==4 and corner.events.any(func(e):return e.action=="counter"),"retaliation")
	var sample = Battle.create([{"type":"spear","count":5}],[{"type":"bandit","count":3}])
	sample.units[1].hp=14
	check(Battle.count(sample.units[1])==2,"survivors")
	var poison = Battle.create([{"type":"archer","count":1}],[{"type":"bandit","count":1}],8,{"mana":2})
	poison.units[1].hp=3
	Battle.start_replay(poison)
	check(Battle.apply(poison,{"action":"spell","target":29}) and poison.outcome=="win" and poison.events[-2].action=="poison","poison death")
	check(poison.events[1].frame.units[1].poison == Battle.POISON_TICKS and poison.events.back().text == "Qələbə", "replay archives the spell status and localized outcome")
	var draw = Battle.create()
	for i in 100: Battle.apply(draw,Battle.DEFEND)
	check(draw.outcome=="draw","100 turn draw")
	var walls = Battle.create([{"type":"spear","count":5}],[{"type":"bandit","count":3}],1,{"walls":{"21":1}})
	check(Battle.apply(walls,{"action":"break","target":21}) and not walls.walls.has("21"),"destroy wall")
	var allies = Battle.create([{"type":"archer","count":1,"owner":0},{"type":"spear","count":2,"owner":2}],[{"type":"bandit","count":2,"owner":1},{"type":"bandit","count":2,"owner":3}])
	allies.units[0].hp=0
	Battle.end_check(allies)
	check(allies.outcome=="","living ally keeps team alive")
	var world = preload("res://data/world.json").data
	var campaign = {}
	for entry in world.nodes:
		if entry.mode == "campaign" or entry.id == "guild":
			campaign[entry.id] = Battle.encounter(entry, world.starting_army, 42)
	check(campaign.forest.blocks != campaign.coast.blocks, "campaign routes have distinct terrain")
	check(campaign.fort.walls.has("36") and campaign.fort.units.any(func(u): return u.type == "warden"), "fort siege and guard authored from content")
	check(campaign.coast.units.any(func(u): return u.team == 1 and u.shots > 0), "coastal enemy archers loaded")
	for id in campaign:
		var legal_placement := true
		var occupied := []
		for unit in campaign[id].units:
			legal_placement = legal_placement and not unit.cell in occupied and not Battle.is_obstacle(campaign[id],int(unit.cell)) and not campaign[id].walls.has(str(unit.cell))
			occupied.append(unit.cell)
		check(legal_placement, id + " has clear and distinct starting cells")
	var ranged = Battle.create([{"type":"archer","count":4,"cell":20}],[{"type":"bandit","count":3,"cell":29}])
	var far = Battle.preview(ranged, {"action":"attack","target":29})
	ranged.units[1].cell = 25
	var near = Battle.preview(ranged, {"action":"attack","target":25})
	check(far.reduced and far.ranged and far.max < near.max and not near.reduced, "ranged preview exposes distance penalty")

	var engagement = Battle.create([{"type":"archer","count":1,"cell":20}],[{"type":"warden","count":3,"cell":21}], 1, {"blocks":[34]})
	check(Battle.ai(engagement).action == "attack", "AI takes a legal melee attack when pinned")
	var choices = Battle.create([{"type":"spear","count":4,"cell":21}],
		[{"type":"bandit","count":100,"cell":20},{"type":"warden","count":5,"cell":22}])
	choices.units[0].time = 0
	check(Battle.ai(choices).target == 20, "AI prefers the higher possible damage despite retaliation")
	var capped_wave = Battle.encounter(world.nodes.filter(func(n): return n.id == "wave")[0],
		[{"type":"archer","count":12}], 79)
	capped_wave.activations = 99
	capped_wave.units[1].hp = 1
	check(Battle.apply(capped_wave, {"action":"attack","target":capped_wave.units[1].cell}) and
		capped_wave.outcome == "draw" and capped_wave.wave == 1, "turn limit never wins an unfinished wave")
	var siege = campaign.fort.duplicate(true)
	siege.units[0].time = 0
	siege.units[0].cell = 33
	var siege_order := {"action":"siege","target":36}
	check(Battle.legal(siege).has(siege_order) and Battle.apply(siege,siege_order)
		and not siege.walls.has("36") and siege.siege_charges == 1, "siege attack spends one charge and breaks a two-HP wall")
	siege.units[0].time = 0
	siege.siege_charges = 0
	check(not Battle.legal(siege).any(func(order): return order.action == "siege"), "empty siege machine cannot attack")
	var reaction = Battle.preview(engagement, {"action":"attack","target":21})
	var archer_hp: int = engagement.units[0].hp
	Battle.apply(engagement, {"action":"attack","target":21})
	var reply = engagement.events.filter(func(e): return e.action == "counter")[0]
	check(reaction.counter_min > 0 and reply.damage >= reaction.counter_min and reply.damage <= reaction.counter_max
		and engagement.units[0].hp == maxi(0, archer_hp - int(reply.damage)), "retaliation preview brackets the actual damage")

	var cast = Battle.create([{"type":"spear","count":1}],[{"type":"warden","count":2}],2,{"mana":Battle.SPELL_COST})
	var spell = Battle.ai(cast)
	var ticks = Battle.preview(cast, spell)
	check(spell.action == "spell" and ticks.mana == Battle.SPELL_COST and ticks.turns == Battle.POISON_TICKS, "AI casts when an immediate hit is unavailable")
	cast.units[1].poison = 1
	check(Battle.ai(cast).action != "spell", "AI saves mana against an already poisoned target")
	print("Battle checks: ", checks, " Failures: ", failures)
	quit(1 if not failures.is_empty() else 0)
