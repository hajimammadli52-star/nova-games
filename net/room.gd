extends RefCounted
const Battle = preload("res://battle.gd")
const TURN_MS = 60000
var id: String
var players: Array
var state: Dictionary
var receipts := {}
var deadline: int
var settled := false
var season_id := 0
var ai_at := 0
var event_boundaries: Array[int] = [0]

func _init(room_id: String, seats: Array, seed_value: int, now: int):
	id = room_id
	players = seats.duplicate()
	var army := [{"type":"spear","count":8},{"type":"archer","count":4}]
	if seats.size() == 4:
		var allied: Array = [
			{"type":"spear","count":5,"owner":0,"cell":10},
			{"type":"archer","count":3,"owner":0,"cell":30},
			{"type":"spear","count":5,"owner":2,"cell":50},
			{"type":"archer","count":3,"owner":2,"cell":70},
		]
		var rivals: Array = allied.duplicate(true)
		for unit in rivals:
			unit.owner += 1
			unit.cell += 9
		state = Battle.create(allied, rivals, seed_value, {"mode":"pairs","mana":4})
	else:
		state = Battle.create(army, army.duplicate(true), seed_value)
	deadline = now + TURN_MS

func configure_season(node: Dictionary, progress: Dictionary, seed_value: int, now: int) -> void:
	season_id = int(progress.id)
	state = Battle.encounter(node, [], seed_value, {"id":id,"season_level":progress.level})
	ai_at = now + 450

func advance_ai(now: int) -> bool:
	if season_id == 0 or active_seat() != 1 or now < ai_at:
		return false
	var ok = apply_action(Battle.ai(state))
	if ok:
		deadline = now + TURN_MS
		ai_at = now + 450
	return ok

func snapshot() -> Dictionary:
	var moves := []
	if state.outcome == "":
		moves = Battle.legal(state)
	return {"battleId":id, "seasonId":season_id, "state":state.duplicate(true), "players":players.duplicate(),
		"actorId":Battle.active(state).get("id",-1), "activeSeat":active_seat(), "moves":moves, "deadlineSeconds":maxi(0, ceili((deadline - Time.get_ticks_msec()) / 1000.0))}

func active_seat() -> int:
	return -1 if state.outcome != "" else int(Battle.active(state).owner)

func command(account: String, req: Dictionary, now: int) -> Dictionary:
	if account not in players or req.get("battleId") != id:
		return {"error":"Bu otaqda oyunçu deyilsiniz."}
	if typeof(req.get("commandId")) != TYPE_STRING or req.commandId.is_empty() or req.commandId.length() > 100:
		return {"error":"Əmr ID-si etibarsızdır."}
	var key := account + "/" + str(req.commandId)
	if receipts.has(key):
		return receipts[key].duplicate(true)
	var revision = req.get("expectedRevision")
	if typeof(revision) not in [TYPE_FLOAT, TYPE_INT] or revision != state.revision:
		var events_since: Array = []
		if typeof(revision) in [TYPE_FLOAT, TYPE_INT] and revision >= 0 and revision < state.revision and floor(revision) == revision:
			events_since = state.events.slice(event_boundaries[int(revision)])
		return {"error":"Vəziyyət yeniləndi.", "room":snapshot(), "eventsSince":events_since}
	if active_seat() != players.find(account) or req.get("actorId") != Battle.active(state).id:
		return {"error":"Növbə sizdə deyil.", "room":snapshot()}
	if typeof(req.get("target")) not in [TYPE_FLOAT, TYPE_INT] or int(req.target) != req.target:
		return {"error":"Hədəf yanlışdır."}
	var action := {"action":req.get("action",""),"target":int(req.target)}
	var first_event: int = state.events.size()
	if not apply_action(action):
		return {"error":"Qanunsuz əmr."}
	deadline = now + TURN_MS
	ai_at = now + 450
	var result := {"ack":req.commandId,"revision":state.revision,"eventCount":state.events.size(),"events":state.events.slice(first_event)}
	receipts[key] = result.duplicate(true)
	return result

func timeout(now: int) -> bool:
	if state.outcome != "" or now < deadline or (season_id != 0 and active_seat() == 1):
		return false
	var ok: bool = apply_action(Battle.DEFEND)
	deadline = now + TURN_MS
	return ok


func apply_action(action: Dictionary) -> bool:
	if not Battle.apply(state, action):
		return false
	event_boundaries.append(state.events.size())
	return true
