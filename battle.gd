extends RefCounted
## Stateless command processor. All mutable data is JSON-safe and belongs to the battle.
const DEFINITIONS = preload("res://data/units.json")
const ROWS = 8
const COLS = 10
const FULL_SHOT_RANGE = 5
const SPELL_COST = 2
const POISON_TICKS = 2
const POISON_DAMAGE = 3
const WAIT = {"action":"wait","target":-1}
const DEFEND = {"action":"defend","target":-1}

static func default_cell(index: int, team: int) -> int:
	return ((2 + index * 3) % ROWS) * COLS + (0 if team == 0 else COLS - 1)

static func create(army:Array = [{"type":"spear","count":8},{"type":"archer","count":4}], enemies:Array = [{"type":"bandit","count":3}], seed_value:int = 42, options:Dictionary = {}) -> Dictionary:
	var b = {"units":[],"blocks":options.get("blocks",[34,44]).duplicate(),"events":[],"revision":0,"rules":1,"rng":seed_value & 0x7fffffff,"outcome":"","activations":0,"bow_bonus":int(options.get("bow_bonus",0)),"mode":options.get("mode","hunt"),"mana":{},"walls":options.get("walls",{}).duplicate(),"id":str(options.get("id",seed_value))}
	for team in [0,1]:
		var roster:Array = army if team == 0 else enemies
		for i in roster.size():
			var stack:Dictionary = roster[i]
			var kind:String = stack.type
			var def:Dictionary = DEFINITIONS.data[kind]
			var cell:int = int(stack.get("cell",default_cell(i, team)))
			var owner:int = int(stack.get("owner",team))
			var equipment_applies: bool = team == 0 and owner == 0
			b.mana[str(owner)] = int(options.get("mana",0)) + (int(options.get("hero_mana",0)) if equipment_applies else 0)
			b.units.append({"id":b.units.size(),"owner":owner,"team":team,"type":kind,"cell":cell,"initial_count":int(stack.count),"hp":int(stack.count)*int(def.hp),"shots":int(def.shots),"time":100.0 / float(def.initiative),"counter":true,"waiting":false,"guard":false,"poison":0,"defense_bonus":int(options.get("hero_defense",0)) if equipment_applies else 0})
	return b

## Construct authored encounters through a single entry point for phone and test clients.
static func encounter(node:Dictionary, army:Array, seed_value:int, options:Dictionary = {}) -> Dictionary:
	var settings = options.duplicate(true)
	settings.mode = node.mode
	if node.has("blocks"):
		settings.blocks = node.blocks
	if node.has("walls"):
		settings.walls = node.walls
	var allies = army.duplicate(true)
	var enemies = node.enemies.duplicate(true)
	match node.mode:
		"pairs":
			# The guest and rival captain each command a distinct army.
			allies.append({"type":"ranger","count":4,"owner":2})
			enemies.append({"type":"archer","count":3,"owner":3})
			settings.mana = 4
		"wave":
			settings.walls = {"23":2,"43":2,"63":2}
		"season":
			var season_level = maxi(1,int(options.get("season_level",1)))
			allies = [{"type":"ranger","count":3+season_level},{"type":"spear","count":4+season_level}]
			enemies = [{"type":"mistling","count":4+season_level}]
			settings.mana = 4
	var b = create(allies,enemies,seed_value,settings)
	b.node_id = node.id
	if node.has("siege_charges"):
		b.siege_charges = int(node.siege_charges)
	if node.mode == "wave":
		b.wave = 1
		b.total_waves = 3
	return b

static func count(u:Dictionary) -> int:
	return ceili(float(u.hp)/float(DEFINITIONS.data[u.type].hp))

static func is_obstacle(b: Dictionary, cell: int) -> bool:
	# Authored JSON and restored profiles may represent whole cell numbers as floats.
	return b.blocks.has(cell) or b.blocks.has(float(cell))

static func alive_at(b:Dictionary, cell:int) -> Dictionary:
	for u in b.units:
		if u.hp > 0 and int(u.cell) == cell:
			return u
	return {}

static func active(b:Dictionary) -> Dictionary:
	if not b.outcome.is_empty():
		return {}
	var result:Dictionary = {}
	for u in b.units:
		if u.hp > 0 and (result.is_empty() or u.time < result.time or (u.time == result.time and u.id < result.id)):
			result = u
	return result

static func queue(b:Dictionary,n:int = 5) -> Array:
	var snapshot = {"units":b.units.duplicate(true),"outcome":b.outcome}
	var ids:Array = []
	for i in n:
		var u = active(snapshot)
		if u.is_empty():
			break
		ids.append(int(u.id))
		u.time += 100.0 / float(DEFINITIONS.data[u.type].initiative)
	return ids

static func distance(a:int,b:int) -> int:
	return absi(a % COLS-b % COLS) + absi(floori(float(a)/COLS)-floori(float(b)/COLS))

static func neighbors(cell:int) -> Array:
	var dest:Array = []
	for next:int in [cell-COLS,cell-1,cell+1,cell+COLS]:
		if next >= 0 and next < COLS*ROWS and distance(cell,next) == 1:
			dest.append(next)
	return dest

static func paths(b:Dictionary,source:int) -> Dictionary:
	var cost = {source:0}
	var todo = [source]
	var head = 0
	while head < todo.size():
		var here:int = todo[head]
		head += 1
		for next in neighbors(here):
			if cost.has(next) or is_obstacle(b,next) or b.walls.has(str(next)) or not alive_at(b,next).is_empty():
				continue
			cost[next] = cost[here]+1
			todo.append(next)
	return cost

static func movement_route(b: Dictionary, source: int, target: int) -> Array[int]:
	var cost := paths(b, source)
	var route: Array[int] = []
	if not cost.has(target):
		return route
	var cell := target
	while cell != source:
		route.append(cell)
		for previous in neighbors(cell):
			if cost.get(previous, -1) == cost[cell] - 1:
				cell = previous
				break
	route.reverse()
	return route

static func outcome_label(outcome: String) -> String:
	return {"win":"Qələbə", "loss":"Məğlubiyyət", "draw":"Heç-heçə"}.get(outcome, outcome)

static func can_deploy(b: Dictionary, id: int, cell: int) -> bool:
	if b.activations != 0 or cell < 0 or cell >= COLS * ROWS or cell % COLS > 1 \
			or id < 0 or id >= b.units.size() or is_obstacle(b,cell) or b.walls.has(str(cell)):
		return false
	var unit: Dictionary = b.units[id]
	if unit.team != 0 or unit.hp <= 0:
		return false
	var other := alive_at(b,cell)
	return other.is_empty() or other.team == 0

static func deploy(b: Dictionary, id: int, cell: int) -> bool:
	if not can_deploy(b,id,cell):
		return false
	var unit: Dictionary = b.units[id]
	var other := alive_at(b,cell)
	if not other.is_empty():
		other.cell = unit.cell
	unit.cell = cell
	return true

static func _can_shoot(b: Dictionary, unit: Dictionary) -> bool:
	if unit.shots <= 0:
		return false
	for rival in b.units:
		if rival.hp > 0 and rival.team != unit.team and distance(unit.cell,rival.cell) == 1:
			return false
	return true

static func _melee_position(cost: Dictionary, target: int, stride: int) -> int:
	var best := -1
	var shortest := stride + 1
	for cell in neighbors(target):
		var steps := int(cost.get(cell,stride + 1))
		if steps < shortest or (best >= 0 and steps == shortest and cell < best):
			best = cell
			shortest = steps
	return best

static func legal(b:Dictionary) -> Array:
	var u = active(b)
	if u.is_empty():
		return []
	var cmds:Array = [DEFEND.duplicate()]
	if not u.waiting:
		cmds.append(WAIT.duplicate())
	var cost = paths(b,u.cell)
	var can_shoot := _can_shoot(b,u)
	var stride := int(DEFINITIONS.data[u.type].speed)
	for c in COLS*ROWS:
		if c != int(u.cell) and cost.get(c,999) <= stride:
			cmds.append({"action":"move","target":c})
		var target = alive_at(b,c)
		if b.walls.has(str(c)):
			var wall_distance := distance(u.cell,c)
			if wall_distance == 1:
				cmds.append({"action":"break","target":c})
			elif wall_distance <= FULL_SHOT_RANGE and u.team == 0 and u.owner == 0 and b.get("siege_charges",0) > 0:
				cmds.append({"action":"siege","target":c})
		if target.is_empty() or target.team == u.team:
			continue
		if can_shoot or _melee_position(cost,c,stride) >= 0:
			cmds.append({"action":"attack","target":c})
		if b.mana.get(str(int(u.owner)),0) >= SPELL_COST:
			cmds.append({"action":"spell","target":c})
	return cmds

static func damage(attacker:Dictionary,defender:Dictionary,base:int,bow:int = 0) -> int:
	var ad:Dictionary = DEFINITIONS.data[attacker.type]
	var dd:Dictionary = DEFINITIONS.data[defender.type]
	var dist = distance(attacker.cell,defender.cell)
	var atk:int = int(ad.attack)+(bow if dist>1 and attacker.team == 0 and int(attacker.get("owner",0)) == 0 else 0)
	var defense:int = int(dd.defense)+int(defender.get("defense_bonus",0))+(2 if defender.guard else 0)
	var ratio = clampf(1.0+0.05*(atk-defense),0.5,2.0)
	return maxi(1,floori(count(attacker)*base*ratio*(0.5 if dist > FULL_SHOT_RANGE else 1.0)))

static func attack_range(attacker: Dictionary, defender: Dictionary, bow: int = 0) -> Vector2i:
	var bases = DEFINITIONS.data[attacker.type].base
	return Vector2i(damage(attacker, defender, int(bases[0]), bow), damage(attacker, defender, int(bases[1]), bow))

static func counter_damage(defender: Dictionary, attacker: Dictionary, incoming: int, base: int) -> int:
	var surviving = defender.duplicate()
	surviving.hp = maxi(0, int(defender.hp) - incoming)
	return damage(surviving, attacker, base) if surviving.hp > 0 else 0

static func preview(b:Dictionary,cmd:Dictionary) -> Dictionary:
	var attacker = active(b)
	if attacker.is_empty():
		return {}
	var target_cell = int(cmd.get("target", -1))
	var result = {"distance": distance(attacker.cell, target_cell) if target_cell >= 0 else 0, "min": 0, "max": 0}
	match cmd.action:
		"attack":
			var target = alive_at(b, target_cell)
			if target.is_empty() or target.team == attacker.team:
				return {}
			var ranged: bool = result.distance > 1 and _can_shoot(b,attacker)
			var origin := int(attacker.cell)
			var position := origin
			if not ranged and result.distance > 1:
				position = _melee_position(paths(b,origin),target_cell,int(DEFINITIONS.data[attacker.type].speed))
				if position < 0:
					return {}
			var striker: Dictionary = attacker.duplicate()
			striker.cell = position
			striker.guard = false
			var hit = attack_range(striker, target, b.bow_bonus)
			result.min = hit.x
			result.max = hit.y
			result.ranged = ranged
			result.distance = distance(position,target_cell)
			result.reduced = ranged and result.distance > FULL_SHOT_RANGE
			if position != origin:
				result.approach = position
				result.route = movement_route(b,origin,position)
			result.counter_min = 0
			result.counter_max = 0
			if not result.ranged and target.counter:
				var bases = DEFINITIONS.data[target.type].base
				result.counter_min = counter_damage(target, striker, hit.y, int(bases[0]))
				result.counter_max = counter_damage(target, striker, hit.x, int(bases[1]))
		"move":
			result.distance = paths(b, attacker.cell).get(target_cell, -1)
		"spell":
			result.min = POISON_DAMAGE
			result.max = POISON_DAMAGE
			result.turns = POISON_TICKS
			result.mana = SPELL_COST
		"break", "siege":
			result.wall_hp = int(b.walls.get(str(target_cell), 0))
			result.max = 2 if cmd.action == "siege" else 1
	return result

static func _move_stack(b: Dictionary, unit: Dictionary, cell: int, approach: bool = false) -> void:
	var origin := int(unit.cell)
	var route := movement_route(b,origin,cell)
	unit.cell = cell
	var detail := {"actor":unit.id,"from":origin,"to":cell,"route":route}
	if approach:
		detail.approach = true
	event(b,"move","%s · %d → %d" % [DEFINITIONS.data[unit.type].label,origin,cell],detail)

## Only local encounters store frames. Network clients keep their existing event payloads.
static func start_replay(b: Dictionary) -> void:
	b["record_replay"] = true
	event(b, "start", "Döyüş başladı")

static func replay_frame(b: Dictionary) -> Dictionary:
	var units: Array = []
	for unit in b.units:
		if unit.hp > 0:
			units.append({"id": unit.id, "type": unit.type, "cell": unit.cell, "hp": unit.hp,
				"initial_count": unit.initial_count, "team": unit.team, "guard": unit.guard, "poison": unit.poison})
	return {"units": units, "blocks": b.blocks.duplicate(), "walls": b.walls.duplicate()}

static func event(b:Dictionary,kind:String,text:String,extra:Dictionary = {}) -> void:
	var entry = {"seq":b.events.size()+1,"action":kind,"text":text}
	entry.merge(extra)
	if b.get("record_replay", false):
		entry.frame = replay_frame(b)
	if entry.has("actor"):
		entry.actor_cell = int(b.units[int(entry.actor)].cell)
	if entry.has("target"):
		if kind in ["break", "siege"]:
			entry.target_cell = int(entry.target)
		else:
			var target = b.units[int(entry.target)]
			entry.target_cell = int(target.cell)
			entry.target_type = target.type
			entry.target_team = int(target.team)
	b.events.append(entry)

static func strike(b:Dictionary,u:Dictionary,target:Dictionary,counter:bool) -> void:
	var bases = DEFINITIONS.data[u.type].base
	b.rng = (1103515245*int(b.rng)+12345) & 0x7fffffff
	var base = int(bases[0]) + ((int(b.rng)>>8) % (int(bases[1])-int(bases[0])+1))
	var amount = damage(u,target,base,b.bow_bonus)
	var before = count(target)
	target.hp = maxi(0,int(target.hp)-amount)
	var kind = "counter" if counter else "attack"
	var lost = before-count(target)
	event(b,kind,"%s → %s · %d zərər, %d itki%s" % [DEFINITIONS.data[u.type].label,DEFINITIONS.data[target.type].label,amount,lost," (cavab)" if counter else ""],{"actor":u.id,"target":target.id,"damage":amount,"loss":lost,"hp":target.hp,"ranged":distance(u.cell,target.cell)>1})

static func end_check(b:Dictionary) -> void:
	var teams = [false,false]
	for v in b.units:
		if v.hp>0:
			teams[int(v.team)] = true
	if teams[0] and not teams[1] and b.get("wave",0)>0 and b.wave<b.total_waves:
		if b.activations >= 100:
			b.outcome = "draw"
			return
		b.wave += 1
		var occupied:Array = []
		for ally in b.units:
			if ally.hp > 0: occupied.append(int(ally.cell))
		var arrival_cell = -1
		for idx in ROWS*COLS:
			var test_cell = ROWS*COLS-1-idx
			if not occupied.has(test_cell) and not is_obstacle(b,test_cell) and not b.walls.has(str(test_cell)):
				arrival_cell = test_cell
				break
		if arrival_cell < 0:
			b.outcome = "draw"
			return
		var wave_unit:Dictionary = create([], [{"type":"bandit","count":int(b.wave)+1}]).units[0]
		wave_unit.id = b.units.size()
		wave_unit.cell = arrival_cell
		wave_unit.time += float(active(b).time)
		b.units.append(wave_unit)
		event(b,"wave","Dalğa %d / %d" % [b.wave,b.total_waves],{"wave":b.wave,"cell":arrival_cell})
	elif not teams[1]: b.outcome = "win"
	elif not teams[0]: b.outcome = "loss"
	elif b.activations >= 100: b.outcome = "draw"

static func apply(b:Dictionary,cmd:Dictionary) -> bool:
	if typeof(cmd.get("action")) != TYPE_STRING or typeof(cmd.get("target")) not in [TYPE_INT,TYPE_FLOAT] or float(cmd.target) != floor(float(cmd.target)): return false
	var normalized = {"action":cmd.action,"target":int(cmd.target)}
	if not legal(b).has(normalized): return false
	var u = active(b)
	var c:int = normalized.target
	var target = alive_at(b,c)
	u.waiting = cmd.action == "wait"
	u.guard = cmd.action == "defend"
	match cmd.action:
		"attack":
			var move := preview(b,normalized)
			if move.has("approach"):
				_move_stack(b,u,int(move.approach),true)
			if move.ranged:
				u.shots -= 1
			strike(b,u,target,false)
			if not move.ranged and target.hp > 0 and target.counter:
				target.counter = false
				strike(b,target,u,true)
		"move":
			_move_stack(b,u,c)
		"spell":
			b.mana[str(int(u.owner))] -= SPELL_COST
			target.poison = POISON_TICKS
			event(b,"spell","Duman sehri · iki növbə",{"actor":u.id,"target":target.id})
		"break", "siege":
			var siege: bool = cmd.action == "siege"
			if siege:
				b.siege_charges -= 1
			var wall_damage := 2 if siege else 1
			b.walls[str(c)] -= wall_damage
			if b.walls[str(c)] <= 0: b.walls.erase(str(c))
			event(b,cmd.action,"Mancanaq barrikadaya dəydi" if siege else "Barrikada zədələndi",
				{"actor":u.id,"target":c,"damage":wall_damage,"ranged":siege})
		_:
			event(b,cmd.action,"Gözləmə" if u.waiting else "Müdafiə",{"actor":u.id})
	u.time += (50.0 if u.waiting else 100.0) / float(DEFINITIONS.data[u.type].initiative)
	b.activations += 1
	b.revision += 1
	end_check(b)
	while b.outcome.is_empty():
		var next = active(b)
		next.counter = true
		if next.poison <= 0: break
		next.poison -= 1
		next.hp = maxi(0,int(next.hp)-POISON_DAMAGE)
		event(b,"poison","Zəhər · %d zərər" % POISON_DAMAGE,{"target":next.id,"hp":next.hp,"damage":POISON_DAMAGE})
		end_check(b)
		if next.hp > 0: break
	if not b.outcome.is_empty():
		event(b,"end",outcome_label(b.outcome))
	return true

static func ai(b:Dictionary) -> Dictionary:
	var u = active(b)
	if u.is_empty(): return {}
	var moves = legal(b)
	var chosen:Dictionary = {}
	var best_spell: Dictionary = {}
	var best_spell_damage := -1
	var best_lethal := false
	var best_damage := -1

	for cmd in moves:
		if cmd.action not in ["attack", "spell"]:
			continue
		var target = alive_at(b, cmd.target)
		if cmd.action == "spell":
			var spell_damage := mini(target.hp, POISON_DAMAGE * POISON_TICKS)
			if target.poison == 0 and spell_damage > best_spell_damage:
				best_spell_damage = spell_damage
				best_spell = cmd
			continue
		var forecast := preview(b,cmd)
		var lethal: bool = forecast.max >= target.hp
		if (lethal and not best_lethal) or (lethal == best_lethal and forecast.max > best_damage):
			best_lethal = lethal
			best_damage = forecast.max
			chosen = cmd

	if not chosen.is_empty():
		return chosen
	if not best_spell.is_empty():
		return best_spell
	var costs:Dictionary = {}
	# Multi-source BFS backwards from all enemies, respecting occupied cells.
	var todo:Array = []
	for v in b.units:
		if v.hp > 0 and v.team != u.team:
			costs[int(v.cell)] = 0
			todo.append(int(v.cell))
	var head = 0
	while head < todo.size():
		var c:int = todo[head]
		head += 1
		for n in neighbors(c):
			if costs.has(n) or is_obstacle(b,n) or b.walls.has(str(n)): continue
			if n != int(u.cell) and not alive_at(b,n).is_empty(): continue
			costs[n] = costs[c]+1
			todo.append(n)
	var closest:int = costs.get(int(u.cell),999)
	for cmd in moves:
		if cmd.action=="move" and costs.get(cmd.target,999)<closest:
			closest = costs[cmd.target]
			chosen = cmd
	if chosen.is_empty():
		for cmd in moves:
			if cmd.action in ["break", "siege"]: return cmd
	return DEFEND.duplicate() if chosen.is_empty() else chosen
