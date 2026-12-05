extends SceneTree
const Auction = preload("res://net/auction.gd")
const Room = preload("res://net/room.gd")
const Season = preload("res://net/season.gd")
const World = preload("res://data/world.json")
const PORT = 28472
const ACCOUNTS = "user://relay_accounts.cfg"
var listener := TCPServer.new()
var sessions := []
var accounts := ConfigFile.new()
var queues := {2: [], 4: []}
var rooms := {}
var last_room := {}
var crypto := Crypto.new()
var seasons := Season.new()
var auction := Auction.new()

func _initialize():
	accounts.load(ACCOUNTS)
	var port := PORT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.trim_prefix("--port="))
	if listener.listen(port) != OK:
		printerr("Port açılmadı: ", port)
		quit(2)
	else:
		print("Duman relay port ", port)

func send(s: Dictionary, body: Dictionary):
	var data := (JSON.stringify(body) + "\n").to_utf8_buffer()
	if s.out.size() + data.size() > 1000000:
		s.peer.disconnect_from_host()
	else:
		s.out.append_array(data)

func broadcast(room):
	for s in sessions:
		if s.watch == room.id:
			send(s, {"room":room.snapshot()})

func send_season(s: Dictionary, previous: bool = false) -> void:
	var now := int(Time.get_unix_time_from_system())
	var progress = seasons.progress(s.account, now)
	var board_id = int(progress.id)
	if previous:
		board_id -= int(progress.endsAt) - int(progress.id)
	var rows = seasons.rankings(board_id)
	var own_rank := 0
	for row in rows:
		if row.player == s.account:
			own_rank = row.rank
		row.erase("player")
	progress["rank"] = own_rank
	send(s, {"season":progress,"seasonRows":rows.slice(0,20),"seasonArchive":previous})

func enter_season(s: Dictionary) -> void:
	var now := int(Time.get_unix_time_from_system())
	var progress = seasons.progress(s.account, now)
	for room in rooms.values():
		if s.account in room.players and room.state.outcome == "":
			s.watch = room.id
			send(s, {"room":room.snapshot()})
			return
	if progress.remaining == 0:
		send(s, {"error":"Bugünkü mövsüm cəhdləri bitib."})
		return
	if not seasons.enter(s.account, accounts.get_value(s.account, "name"), now):
		send(s, {"error":"Mövsüm cəhdi saxlanmadı."})
		return
	for queue in queues.values():
		queue.erase(s.account)
	var code := crypto.generate_random_bytes(6).hex_encode()
	var stamp := Time.get_ticks_msec()
	var room = Room.new(code, [s.account], randi(), stamp)
	var content: Dictionary = World.data.nodes.filter(func(node): return node.id == "season")[0]
	room.configure_season(content, progress, randi(), stamp)
	rooms[code] = room
	last_room[s.account] = code
	s.watch = code
	broadcast(room)

func queue_match(s: Dictionary, count: int) -> void:
	for room in rooms.values():
		if s.account in room.players and room.state.outcome == "":
			s.watch = room.id
			send(s, {"room":room.snapshot()})
			return
	for size in queues:
		if size != count:
			queues[size].erase(s.account)
	var queue: Array = queues[count]
	if s.account not in queue:
		queue.append(s.account)
	if queue.size() < count:
		send(s, {"notice":"Oyunçular gözlənilir · %d / %d" % [queue.size(), count]})
		return
	var code := crypto.generate_random_bytes(6).hex_encode()
	var room = Room.new(code, queue, randi(), Time.get_ticks_msec())
	rooms[code] = room
	queue.clear()
	for player in room.players:
		last_room[player] = code
	for other in sessions:
		if other.account in room.players:
			other.watch = code
	broadcast(room)

func handle(s: Dictionary, req: Dictionary):
	var kind = req.get("kind")
	if kind == "login":
		var token = req.get("token","")
		if typeof(token) != TYPE_STRING or token.length() > 64:
			return
		if token == "":
			token = crypto.generate_random_bytes(32).hex_encode()
			var name := str(req.get("name","")).strip_edges().left(24)
			if name.is_empty():
				send(s, {"error":"Oyunçu adı yazın."})
				return
			accounts.set_value(token.sha256_text(),"name",name)
			accounts.set_value(token.sha256_text(),"rating",1000)
			accounts.save(ACCOUNTS)
		var account: String = token.sha256_text()
		if not accounts.has_section(account):
			send(s, {"error":"Hesab açarı qəbul edilmədi."})
			return
		s.account = account
		send(s, {"token":token,"account":account,"name":accounts.get_value(account,"name"),"rating":accounts.get_value(account,"rating")})
		if last_room.has(account):
			var room = rooms[last_room[account]]
			s.watch = room.id
			send(s, {"room":room.snapshot()})
		return
	if s.account == "":
		send(s, {"error":"Əvvəl daxil olun."})
		return
	match kind:
		"market_status", "market_build", "market_list", "market_cancel", "market_buy", "market_bid":
			send(s, auction.respond(s.account, accounts.get_value(s.account, "name"), req, int(Time.get_unix_time_from_system())))
		"season_status":
			send_season(s, req.get("previous", false) == true)
		"season_start":
			enter_season(s)
		"queue":
			queue_match(s, 2)
		"queue_pairs":
			queue_match(s, 4)
		"watch":
			var id := str(req.get("battleId",""))
			if rooms.has(id):
				s.watch = id
				send(s, {"room":rooms[id].snapshot()})
			else:
				send(s, {"error":"Otaq tapılmadı."})
		"command":
			var room = rooms.get(str(req.get("battleId","")))
			if room == null:
				return
			if room.timeout(Time.get_ticks_msec()):
				settle(room)
				broadcast(room)
			var before: int = room.state.revision
			var result: Dictionary = room.command(s.account, req, Time.get_ticks_msec())
			send(s,result)
			if before != room.state.revision:
				settle(room)
				broadcast(room)
		"lobby":
			var open := []
			for room in rooms.values():
				if room.season_id == 0 and room.state.outcome == "":
					open.append(room.id)
			send(s,{"rooms":open,"rating":accounts.get_value(s.account,"rating")})

func settle(room):
	if room.settled or room.state.outcome == "":
		return
	if room.season_id != 0:
		if room.state.outcome == "win" and not seasons.award(room.players[0], room.season_id, room.id, int(Time.get_unix_time_from_system())):
			return
		room.settled = true
		for session in sessions:
			if session.account == room.players[0]:
				send_season(session)
		return
	room.settled = true
	for index in room.players.size():
		var account: String = room.players[index]
		var delta := 0
		if room.state.outcome != "draw":
			delta = 16 if (room.state.outcome == "win") == (index % 2 == 0) else -16
		accounts.set_value(account,"rating",int(accounts.get_value(account,"rating")) + delta)
	accounts.save(ACCOUNTS)

func _process(_dt):
	while listener.is_connection_available():
		var p = listener.take_connection()
		if sessions.size() < 64:
			sessions.append({"peer":p,"account":"","watch":"","buf":PackedByteArray(),"out":PackedByteArray()})
		else:
			p.disconnect_from_host()
	for s in sessions.duplicate():
		var p: StreamPeerTCP = s.peer
		p.poll()
		if p.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			sessions.erase(s)
			if not sessions.any(func(other): return other.account == s.account):
				for queue in queues.values():
					queue.erase(s.account)
			continue
		var count := mini(p.get_available_bytes(),8192)
		if count:
			var pkt := p.get_partial_data(count)
			if pkt[0] == OK:
				s.buf.append_array(pkt[1])
			if s.buf.size() > 16384:
				p.disconnect_from_host()
				continue
			var end: int = s.buf.find(10)
			while end >= 0:
				var req = JSON.parse_string(s.buf.slice(0,end).get_string_from_utf8())
				s.buf = s.buf.slice(end+1)
				if req is Dictionary:
					handle(s,req)
				end = s.buf.find(10)
		if s.out.size():
			var sent := p.put_partial_data(s.out)
			if sent[0] == OK:
				s.out = s.out.slice(sent[1])
	var now := Time.get_ticks_msec()
	for room in rooms.values():
		if room.advance_ai(now) or room.timeout(now):
			settle(room)
			broadcast(room)
		elif room.season_id != 0 and not room.settled and room.state.outcome != "":
			settle(room)
	return false
