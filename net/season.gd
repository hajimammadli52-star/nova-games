extends RefCounted
## Ranked seasons share a UTC calendar. All scores come from completed server battles.
const World = preload("res://data/world.json")
const DAY := 86400
const FIRST_SEASON := 1796083200 # 2026-12-01 00:00 UTC
const DATA_PATH := "user://ranked_seasons.cfg"
var data := ConfigFile.new()
var path: String

func _init(storage_path: String = DATA_PATH):
	path = ProjectSettings.globalize_path(storage_path)
	data.load(path)

func id_at(now: int) -> int:
	var duration = int(World.data.season.duration_days) * DAY
	return FIRST_SEASON + maxi(0, floori(float(now - FIRST_SEASON) / duration)) * duration

func section(season_id: int, account: String) -> String:
	return "%d/%s" % [season_id, account]

func progress(account: String, now: int) -> Dictionary:
	var id = id_at(now)
	var key = section(id, account)
	var points: int = data.get_value(key, "points", 0)
	var attempts: int = data.get_value(key, "attempts", 0) if data.get_value(key, "day", -1) == now / DAY else 0
	return {"id":id, "endsAt":id + int(World.data.season.duration_days) * DAY,
		"points":points, "level":1 + floori(float(points) / World.data.season.level_points),
		"remaining":maxi(0, int(World.data.season.attempts) - attempts)}

func rankings(season_id: int) -> Array:
	var rows: Array = []
	var prefix := "%d/" % season_id
	for key in data.get_sections():
		if key.begins_with(prefix):
			rows.append({"player":key.trim_prefix(prefix), "name":data.get_value(key, "name"),
				"points":data.get_value(key, "points", 0)})
	rows.sort_custom(func(a, b): return a.points > b.points if a.points != b.points else a.player < b.player)
	for index in rows.size():
		rows[index]["rank"] = index + 1
	return rows

func clone_data() -> ConfigFile:
	var next := ConfigFile.new()
	next.parse(data.encode_to_text())
	return next

func save(next: ConfigFile) -> bool:
	var temp = path + ".tmp"
	if next.save(temp) != OK or DirAccess.rename_absolute(temp, path) != OK:
		return false
	data = next
	return true

func enter(account: String, name: String, now: int) -> bool:
	var current = progress(account, now)
	if current.remaining == 0:
		return false
	var key = section(current.id, account)
	var next = clone_data()
	next.set_value(key, "name", name)
	next.set_value(key, "day", now / DAY)
	next.set_value(key, "attempts", int(World.data.season.attempts) - current.remaining + 1)
	return save(next)

func award(account: String, season_id: int, battle_id: String, now: int) -> bool:
	if id_at(now) != season_id:
		return true
	var key = section(season_id, account)
	var recorded: Array = data.get_value(key, "wins", [])
	if battle_id in recorded:
		return true
	var next = clone_data()
	next.set_value(key, "wins", recorded + [battle_id])
	next.set_value(key, "points", int(data.get_value(key, "points", 0)) + int(World.data.season.win_points))
	return save(next)
