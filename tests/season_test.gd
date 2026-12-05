extends SceneTree
const Seasons = preload("res://net/season.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _initialize():
	var path = "user://season-test-%d.cfg" % OS.get_process_id()
	var seasons = Seasons.new(path)
	var now = Seasons.FIRST_SEASON + 10
	var id = seasons.id_at(now)
	var end_at = seasons.progress("A", now).endsAt
	for i in 3:
		check(seasons.enter("A", "Ayla", now), "daily entry %d" % i)
	check(not seasons.enter("A", "Ayla", now), "fourth attempt refused")
	check(seasons.progress("A", now + Seasons.DAY).remaining == 3, "daily limit resets at UTC rollover")
	check(seasons.award("A", id, "one", now) and seasons.award("A", id, "one", now), "award and retry")
	check(seasons.enter("B", "Əli", now), "second entrant")
	check(seasons.award("A", id, "two", end_at - 1), "award before close")
	check(seasons.award("B", id, "late", end_at), "late settlement")
	var rows = seasons.rankings(id)
	check(rows.size() == 2 and rows[0].name == "Ayla" and rows[0].points == 24 and rows[1].points == 0, "old ranking froze and duplicate did not add points")
	check(seasons.progress("A", end_at - 1).level == 2, "season level grows independently")
	check(seasons.progress("A", end_at).points == 0 and seasons.progress("A", end_at).level == 1, "new season resets progress")
	var reopened = Seasons.new(path)
	check(reopened.rankings(id) == rows, "rankings survive restart")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if failures == 0:
		print("PASS season daily rollover, idempotent points, level, expiry, saved leaderboard")
	quit(failures > 0)
