extends RefCounted
## Local game aggregate. Persist a complete transaction before publishing it to the UI.
const WORLD = preload("res://data/world.json")
const Battle = preload("res://battle.gd")
signal saved(snapshot: String)
var state:Dictionary = {}
var last_error:String = ""
var path:String

func _init(save_path:String = "user://profile.json"):
	path = ProjectSettings.globalize_path(save_path)

func _fail(reason:String) -> bool:
	last_error = reason
	return false

func _read(file_name:String) -> Dictionary:
	if not FileAccess.file_exists(file_name):
		return {}
	var source = FileAccess.open(file_name, FileAccess.READ)
	if not source:
		return {}
	return decode_snapshot(source.get_as_text())

func decode_snapshot(snapshot: String) -> Dictionary:
	var parsed = JSON.new()
	if parsed.parse(snapshot) != OK:
		return {}
	var envelope = parsed.data
	if not envelope is Dictionary or not envelope.get("payload") is String:
		return {}
	var payload:String = envelope.payload
	if payload.sha256_text() != envelope.get("sha",""):
		return {}
	if parsed.parse(payload) != OK:
		return {}
	var record = parsed.data
	if not record is Dictionary or record.get("schema",0) != 1:
		return {}
	return record

func snapshot() -> String:
	if state.is_empty():
		return ""
	for candidate in [path,path + ".bak"]:
		var raw := FileAccess.get_file_as_string(candidate)
		if not decode_snapshot(raw).is_empty():
			return raw
	return ""

func import_snapshot(raw: String) -> bool:
	var record := decode_snapshot(raw)
	return not record.is_empty() and _commit(record,raw)

func _encode(record: Dictionary) -> String:
	var payload := JSON.stringify(record,"",true,true)
	return JSON.stringify({"sha":payload.sha256_text(),"payload":payload})

func load_game() -> bool:
	state = _read(path)
	if state.is_empty():
		state = _read(path + ".bak")
	return not state.is_empty()

func _commit(next:Dictionary, snapshot_override: String = "") -> bool:
	var encoded := _encode(next) if snapshot_override.is_empty() else snapshot_override
	var temp_path = path + ".tmp"
	var file = FileAccess.open(temp_path,FileAccess.WRITE)
	if file == null:
		return _fail("Saxlama faylı açıla bilmədi.")
	file.store_string(encoded)
	file.flush()
	file.close()
	if _read(temp_path).is_empty():
		return _fail("Yazı yoxlaması uğursuz oldu.")
	if not _read(path).is_empty():
		if DirAccess.rename_absolute(path,path+".bak") != OK:
			return _fail("Ehtiyat nüsxə saxlanmadı.")
	if DirAccess.rename_absolute(temp_path,path) != OK:
		return _fail("Yazı tamamlanmadı.")
	state = next
	last_error = ""
	saved.emit(encoded)
	return true

func _day() -> String:
	return Time.get_date_string_from_system(true)

func daily_complete() -> bool:
	return state.get("daily_date", "") == _day()

func create_profile(hero_name:String) -> bool:
	if not state.is_empty() or hero_name.strip_edges().is_empty():
		return _fail("Qəhrəman adı daxil et.")
	var season = {"points":0,"level":1,"attempts":0,"date":_day(),"ends_at":int(Time.get_unix_time_from_system())+int(WORLD.data.season.duration_days)*86400,"frozen":false,"best":0}
	return _commit({"schema":1,"name":hero_name.strip_edges().left(32),"xp":0,"gold":0,"army":WORLD.data.starting_army.duplicate(true),"army_confirmed":false,"bag":[],"equipped":"","flags":[],"buildings":[],"guild":false,"history":[],"economy":[],"battle":{},"result":{},"screen":"castle","daily_date":"","season":season})

func nodes() -> Array:
	return WORLD.data.nodes

func node(id:String) -> Dictionary:
	for entry in nodes():
		if entry.id == id:
			return entry
	return {}

func level() -> int:
	var current = 0
	for threshold in WORLD.data.levels:
		if state.get("xp",0) >= threshold:
			current += 1
	return current

func next_level_xp() -> int:
	var thresholds: Array = WORLD.data.levels
	var current := level()
	return int(thresholds[current]) if current < thresholds.size() else 0

func campaign_complete(encounter: Dictionary) -> bool:
	if encounter.mode not in ["hunt", "campaign"] or encounter.flags.is_empty():
		return false
	return encounter.flags.all(func(flag): return flag in state.flags)

func campaign_next() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for encounter in nodes():
		if encounter.mode in ["hunt", "campaign"] and not campaign_complete(encounter) and available(encounter.id):
			options.append(encounter)
	if options.is_empty() and available("guild"):
		options.append(node("guild"))
	return options

func requirement(id:String) -> String:
	var def = node(id)
	if def.is_empty():
		return "Görüş tapılmadı."
	if not state.get("army_confirmed",false):
		return "Qalada ordunu təsdiqlə."
	if level() < int(def.level):
		return "Səviyyə %d tələb olunur." % int(def.level)
	for flag in def.requires:
		if not state.flags.has(flag):
			return {"hunt":"Əvvəl köhnə keçidi aç.","herb_key":"Meşədə bitki açarını tap.","ship_ticket":"Sahildən gəmi biletini al.","guild":"Əvvəl gildiya sınağını keç.","harbor_free":"Əvvəl liman qalasını azad et."}.get(flag,"Əvvəlki görüşü bitir.")
	if id == "guild" and state.guild:
		return "Gildiya üzvüsən."
	if def.mode == "daily" and daily_complete():
		return "Bugünkü keşik tamamlanıb."
	if def.mode == "tournament" and id in state.flags:
		return "Bu mərhələ artıq tamamlanıb."
	if id == "season":
		if state.season.frozen or Time.get_unix_time_from_system() >= state.season.ends_at:
			return "Fənər gecəsi bitib."
		if state.season.date == _day() and state.season.attempts >= WORLD.data.season.attempts:
			return "Bugünkü cəhdlər bitib."
	return ""

func available(id:String) -> bool:
	return requirement(id).is_empty()

func confirm_army() -> bool:
	var next = state.duplicate(true)
	next.army_confirmed = true
	next.screen = "map"
	return _commit(next)

func set_screen(value:String, encounter_id: String = "") -> bool:
	var next = state.duplicate(true)
	next.screen = value
	if not encounter_id.is_empty():
		next.selected_node = encounter_id
	return _commit(next)

func split_stack(index:int,amount:int) -> bool:
	if state.army.size() >= 7 or index < 0 or index >= state.army.size():
		return _fail("Boş ordu yuvası lazımdır.")
	var next = state.duplicate(true)
	var stack:Dictionary = next.army[index]
	if amount < 1 or amount >= stack.count:
		return _fail("Dəstədə ən azı bir döyüşçü saxla.")
	stack.count -= amount
	next.army.append({"type":stack.type,"count":amount})
	return _commit(next)

func merge_stacks(a:int,b:int) -> bool:
	if a == b or mini(a,b) < 0 or maxi(a,b) >= state.army.size() or state.army[a].type != state.army[b].type:
		return _fail("Eyni növdən iki ayrı dəstə seç.")
	var next = state.duplicate(true)
	next.army[a].count += next.army[b].count
	next.army.remove_at(b)
	return _commit(next)

func move_stack(from_index: int, to_index: int) -> bool:
	if from_index < 0 or from_index >= state.army.size() or to_index < 0 or to_index >= state.army.size():
		return _fail("Dəstə yuvası tapılmadı.")
	var next = state.duplicate(true)
	var stack = next.army.pop_at(from_index)
	next.army.insert(to_index, stack)
	return _commit(next)

func bow_bonus() -> int:
	return equipment_bonus("əl", "ranged")

func equipped_item(slot: String) -> String:
	return state.get("equipped", "") if slot == "əl" else state.get("gear", {}).get(slot, "")

func equipment_bonus(slot: String, attribute: String) -> int:
	var key := equipped_item(slot)
	return int(WORLD.data.items[key].get(attribute, 0)) if durability(key) > 0 else 0

func item_condition(profile: Dictionary, key: String) -> Array:
	var maximum: int = int(WORLD.data.items.get(key, {}).get("durability", 0))
	var count: int = profile.bag.count(key)
	var condition: Array = profile.get("durability", {}).get(key, []).duplicate()
	condition.resize(count)
	for index in count:
		condition[index] = maximum if condition[index] == null else clampi(condition[index], 0, maximum)
	return condition

func set_condition(profile: Dictionary, key: String, condition: Array) -> void:
	var saved: Dictionary = profile.get("durability", {})
	if condition.is_empty():
		saved.erase(key)
	else:
		saved[key] = condition
	profile.durability = saved

func durability(key: String) -> int:
	var condition := item_condition(state, key)
	return 0 if condition.is_empty() else int(condition.max())

func repair_price(key: String) -> int:
	var condition := item_condition(state, key)
	if condition.is_empty():
		return 0
	var item: Dictionary = WORLD.data.items[key]
	return (int(item.durability) - int(condition.min())) * int(item.repair_per_point)

func repair(key: String) -> bool:
	if not WORLD.data.items.has(key):
		return _fail("Əşya tapılmadı.")
	var price := repair_price(key)
	if price == 0:
		return _fail("Təmirə ehtiyac yoxdur.")
	if state.gold < price:
		return _fail("Təmir üçün qızıl çatmır.")
	var next := state.duplicate(true)
	var condition := item_condition(next, key)
	condition[condition.find(condition.min())] = int(WORLD.data.items[key].durability)
	set_condition(next, key, condition)
	next.gold -= price
	_entry(next, "repair", -price, key)
	return _commit(next)

func faction() -> Dictionary:
	return WORLD.data.factions.get(state.get("faction", "harbor"), WORLD.data.factions.harbor)

func select_faction(key: String) -> bool:
	var choice: Dictionary = WORLD.data.factions.get(key, {})
	if choice.is_empty() or level() < int(choice.level):
		return _fail("Bu fraksiya hələ açılmayıb.")
	var next = state.duplicate(true)
	next.faction = key
	return _commit(next)

func select_talent(key: String) -> bool:
	var choice: Dictionary = WORLD.data.talents.get(key, {})
	if choice.is_empty() or level() < int(choice.level):
		return _fail("Bu istedad hələ açılmayıb.")
	var next = state.duplicate(true)
	next.talent = key
	return _commit(next)

func talent_bonus(attribute: String) -> int:
	return int(WORLD.data.talents.get(state.get("talent", ""), {}).get(attribute, 0))

func mail() -> Array:
	return WORLD.data.mail.filter(func(letter):
		return ((not letter.has("requires") or letter.requires in state.flags) and
			(not letter.has("also_requires") or letter.also_requires in state.flags)))

func read_letter(id: String) -> bool:
	if not mail().any(func(letter): return letter.id == id):
		return _fail("Məktub tapılmadı.")
	var next = state.duplicate(true)
	var read: Array = next.get("mail_read", [])
	if id in read:
		return true
	read.append(id)
	next.mail_read = read
	return _commit(next)

func _entry(next:Dictionary,action:String,amount:int,resource:String,transaction_id:String = "", quantity: int = 0):
	var receipt = {"action":action,"gold":amount,"item":resource,"transaction_id":transaction_id,"time":Time.get_datetime_string_from_system(true)}
	if quantity != 0:
		receipt.quantity = quantity
	next.economy.append(receipt)

func material_count(key: String) -> int:
	return int(state.get("materials", {}).get(key, 0))

func active_job() -> Dictionary:
	return state.get("harbor_job", {})

func job_remaining(now: int = -1) -> int:
	var timestamp := int(Time.get_unix_time_from_system()) if now == -1 else now
	return maxi(0, int(active_job().get("ends_at", 0)) - timestamp)

func start_job(key: String, now: int = -1) -> bool:
	var definition: Dictionary = WORLD.data.harbor_economy.jobs.get(key, {})
	if definition.is_empty():
		return _fail("İş tapılmadı.")
	if not active_job().is_empty():
		return _fail("Cari işin qazancını al.")
	var timestamp := int(Time.get_unix_time_from_system()) if now == -1 else now
	var next := state.duplicate(true)
	next.harbor_job = {"id":Crypto.new().generate_random_bytes(16).hex_encode(), "key":key,
		"ends_at":timestamp + int(definition.seconds), "gold":int(definition.get("gold",0)),
		"material":definition.get("material",""), "quantity":job_yield(key)}
	return _commit(next)

func job_yield(key: String) -> int:
	var definition: Dictionary = WORLD.data.harbor_economy.jobs.get(key, {})
	if not definition.has("material"):
		return 0
	return int(definition.quantity) + (int(WORLD.data.harbor_economy.storehouse.gather_bonus) if "storehouse" in state.buildings else 0)

func claim_job(id: String, now: int = -1) -> bool:
	var job := active_job()
	if id.is_empty() or job.is_empty() or job.id != id:
		return _fail("Bu işin qazancı əlçatan deyil.")
	if job_remaining(now) > 0:
		return _fail("İş hələ bitməyib.")
	var next := state.duplicate(true)
	next.gold += int(job.gold)
	if job.material != "":
		var materials: Dictionary = next.get("materials", {})
		materials[job.material] = material_count(job.material) + int(job.quantity)
		next.materials = materials
	_entry(next, "harbor_job", int(job.gold), job.material if job.material else job.key, "", int(job.quantity))
	next.harbor_job = {}
	return _commit(next)

func trade_material(key: String, direction: String, quantity: int, transaction_id: String) -> bool:
	var item: Dictionary = WORLD.data.harbor_economy.materials.get(key, {})
	if item.is_empty() or direction not in ["buy","sell"] or quantity < 1 or quantity > 20 or transaction_id.is_empty():
		return _fail("Bazar əmri yanlışdır.")
	var action := "market_" + direction
	var count := quantity if direction == "buy" else -quantity
	for receipt in state.economy:
		if receipt is Dictionary and receipt.get("transaction_id", "") == transaction_id:
			return receipt.action == action and receipt.item == key and int(receipt.get("quantity",0)) == count
	var gold := -count * int(item[direction])
	var stock := material_count(key) + count
	if state.gold + gold < 0:
		return _fail("Alış üçün qızıl çatmır.")
	if stock < 0:
		return _fail("Satış üçün resurs çatmır.")
	var next := state.duplicate(true)
	var materials: Dictionary = next.get("materials", {})
	materials[key] = stock
	next.materials = materials
	next.gold += gold
	_entry(next, action, gold, key, transaction_id, count)
	return _commit(next)

func build_storehouse() -> bool:
	var definition: Dictionary = WORLD.data.harbor_economy.storehouse
	if "storehouse" in state.buildings:
		return _fail("Anbar artıq tikilib.")
	if state.gold < int(definition.gold) or material_count("wood") < int(definition.wood) or material_count("ore") < int(definition.ore):
		return _fail("Anbar üçün qızıl, ağac və filiz çatmır.")
	var next := state.duplicate(true)
	next.gold -= int(definition.gold)
	next.materials.wood -= int(definition.wood)
	next.materials.ore -= int(definition.ore)
	next.buildings.append("storehouse")
	_entry(next, "build", -int(definition.gold), "storehouse")
	return _commit(next)

func equip(item:String, slot: String = "əl") -> bool:
	if item != "" and (not state.bag.has(item) or not WORLD.data.items.has(item)):
		return _fail("Əşya çantada yoxdur.")
	if item != "" and durability(item) == 0:
		return _fail("Əşyanı əvvəl təmir et.")
	if item != "":
		slot = WORLD.data.items[item].slot
	if slot not in ["əl", "zireh", "nişan"]:
		return _fail("Təchizat yuvası tapılmadı.")
	var previous := equipped_item(slot)
	if previous == item:
		return true
	var next = state.duplicate(true)
	if slot == "əl":
		next.equipped = item
	else:
		var gear: Dictionary = next.get("gear", {})
		if item.is_empty():
			gear.erase(slot)
		else:
			gear[slot] = item
		next.gear = gear
	_entry(next,"equip" if item else "unequip",0,item if item else previous)
	return _commit(next)

func buy(item:String,transaction_id:String) -> bool:
	if transaction_id.is_empty() or not WORLD.data.items.has(item):
		return _fail("Alış əmri düzgün deyil.")
	for entry in state.economy:
		if entry.transaction_id == transaction_id:
			return entry.item == item and entry.action == "buy"
	var price = int(WORLD.data.items[item].price)
	if state.gold < price:
		return _fail("Qızıl çatmır.")
	var next = state.duplicate(true)
	next.gold -= price
	next.bag.append(item)
	_entry(next,"buy",-price,item,transaction_id)
	return _commit(next)

func sell(item:String) -> bool:
	if not state.bag.has(item) or not WORLD.data.items.has(item):
		return _fail("Əşya çantada yoxdur.")
	var next = state.duplicate(true)
	var condition := item_condition(next, item)
	condition.remove_at(condition.find(condition.min()))
	set_condition(next, item, condition)
	next.bag.erase(item)
	var slot: String = WORLD.data.items[item].slot
	if equipped_item(slot) == item and not next.bag.has(item):
		if slot == "əl":
			next.equipped = ""
		else:
			next.gear.erase(slot)
	var sale = int(WORLD.data.items[item].sale)
	next.gold += sale
	_entry(next,"sell",sale,item)
	return _commit(next)

func build() -> bool:
	var tower:Dictionary = WORLD.data.tower
	if state.buildings.has("tower"):
		return _fail("Qüllə artıq tikilib.")
	if level() < int(tower.level):
		return _fail("Qüllə üçün səviyyə 2 tələb olunur.")
	if state.gold < tower.cost:
		return _fail("Qüllə üçün 30 qızıl lazımdır.")
	var next = state.duplicate(true)
	next.buildings.append("tower")
	next.gold -= int(tower.cost)
	_entry(next,"build",-int(tower.cost),"tower")
	return _commit(next)

func recruit() -> bool:
	var price = int(WORLD.data.tower.recruit_cost)
	if not state.buildings.has("tower") or state.gold < price:
		return _fail("Qüllə və 10 qızıl lazımdır.")
	var next = state.duplicate(true)
	var target = {}
	var recruit_type: String = faction().recruit
	for stack in next.army:
		if stack.type == recruit_type:
			target = stack
			break
	if target.is_empty():
		if next.army.size() >= 7:
			return _fail("Ordu yuvaları doludur.")
		next.army.append({"type":recruit_type,"count":1})
	else:
		target.count += 1
	next.gold -= price
	_entry(next,"recruit",-price,recruit_type)
	return _commit(next)

func persist_battle(battle:Dictionary) -> bool:
	if battle.is_empty() or not battle.has("id"):
		return _fail("Döyüş tanınmadı.")
	var next = state.duplicate(true)
	if next.battle.is_empty():
		if not available(battle.get("node_id","")):
			return _fail(requirement(battle.get("node_id","")))
		for result in next.history:
			if str(result.id) == str(battle.id):
				return _fail("Döyüş artıq bitib.")
		if battle.get("node_id","") == "season":
			if next.season.date != _day():
				next.season.date = _day()
				next.season.attempts = 0
			next.season.attempts += 1
	elif str(next.battle.id) != str(battle.id):
		return _fail("Yarımçıq döyüş var.")
	var saved := battle.duplicate(true)
	if next.battle.is_empty():
		var loadout: Array = []
		for slot in ["əl", "zireh", "nişan"]:
			var item := equipped_item(slot)
			if durability(item) > 0:
				loadout.append(item)
		saved.equipment_loadout = loadout
	else:
		saved.equipment_loadout = next.battle.get("equipment_loadout", [])
	next.battle = saved
	next.screen = "battle"
	return _commit(next)

func retreat_battle(battle_id: String) -> bool:
	var battle: Dictionary = state.battle.duplicate(true)
	if battle.is_empty() or str(battle.id) != battle_id or not battle.outcome.is_empty():
		return _fail("Aktiv döyüş tapılmadı.")
	if battle.events.is_empty():
		Battle.start_replay(battle)
	Battle.event(battle, "retreat", "Ordu döyüş meydanından geri çəkildi.")
	return finish_battle(battle_id, battle.node_id, "loss", battle.events)

func finish_battle(battle_id:String,node_id:String,outcome,events:Array,losses:int = 0) -> bool:
	for past in state.history:
		if str(past.id) == battle_id:
			return true
	if state.battle.is_empty() or str(state.battle.id) != battle_id or state.battle.node_id != node_id:
		return _fail("Döyüş tapılmadı.")
	var def = node(node_id)
	if def.is_empty():
		return _fail("Görüş tapılmadı.")
	var won:bool = outcome == true if outcome is bool else str(outcome) == "win"
	var outcome_name:String = ("win" if won else "loss") if outcome is bool else str(outcome)
	var next = state.duplicate(true)
	var gold:int = int(def.gold) if won else 0
	var xp:int = int(def.xp) if won else 0
	var result = {"id":battle_id,"node":node_id,"outcome":outcome_name,"won":won,"gold":gold,"xp":xp,"losses":losses,"events":events.duplicate(true),"date":Time.get_datetime_string_from_system(true)}
	if int(next.battle.get("activations", 0)) > 0:
		var wear: Array = []
		for key in next.battle.get("equipment_loadout", []):
			var condition := item_condition(next, key)
			if not condition.is_empty() and int(condition.max()) > 0:
				var index := condition.find(condition.max())
				condition[index] -= 1
				set_condition(next, key, condition)
				wear.append({"item":key,"remaining":int(condition.max())})
		if not wear.is_empty():
			result.wear = wear
	if not events.is_empty() and events.back().get("action", "") == "retreat":
		result.retreated = true
	if next.battle.has("units"):
		var allied := {}
		var allied_losses := 0
		var opposing_losses := 0
		for unit in next.battle.units:
			var survivors := Battle.count(unit)
			var lost := int(unit.initial_count) - survivors
			if unit.team == 0:
				if not allied.has(unit.type):
					allied[unit.type] = {"survived": 0, "lost": 0}
				allied[unit.type].survived += survivors
				allied[unit.type].lost += lost
				allied_losses += lost
			else:
				opposing_losses += lost
		result.report = {"allied": allied, "opposing_losses": opposing_losses, "turns": int(next.battle.get("activations", 0))}
		result.losses = allied_losses
	if won:
		next.xp += xp
		next.gold += gold
		if node_id == "hunt" and not next.flags.has("hunt"):
			next.bag.append("bow")
		for flag in def.flags:
			if not next.flags.has(flag):
				next.flags.append(flag)
		if node_id == "guild":
			next.guild = true
		if def.mode == "daily":
			next.daily_date = _day()
		if node_id == "season" and Time.get_unix_time_from_system() < next.season.ends_at and not next.season.frozen:
			next.season.points += int(WORLD.data.season.win_points)
			next.season.level = 1 + floori(float(next.season.points)/float(WORLD.data.season.level_points))
			next.season.best = maxi(int(next.season.points),int(next.season.best))
	if Time.get_unix_time_from_system() >= next.season.ends_at:
		next.season.frozen = true
	next.history.append(result)
	next.result = result
	next.battle = {}
	next.screen = "result"
	return _commit(next)

func leave_result(encounter_id: String = "", return_screen: String = "map") -> bool:
	var next = state.duplicate(true)
	next.result = {}
	next.screen = return_screen
	if not encounter_id.is_empty():
		if not available(encounter_id):
			return _fail(requirement(encounter_id))
		next.screen = "encounter"
		next.selected_node = encounter_id
	return _commit(next)
