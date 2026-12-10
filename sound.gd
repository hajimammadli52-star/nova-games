extends AudioStreamPlayer

const BoardTile = preload("res://tile.gd")
var muted := false
var ambience: AudioStreamPlayer
var ambience_track := ""
var ambience_streams := {}
const SOUNDS := {
	"move": preload("res://audio/move.wav"),
	"attack": preload("res://audio/attack.wav"),
	"shot": preload("res://audio/shot.wav"),
}

func _ready() -> void:
	ambience = AudioStreamPlayer.new()
	add_child(ambience)
	var tracks := {
		"harbor": preload("res://audio/harbor_surf.ogg"),
		"forest": preload("res://audio/forest_wind.ogg"),
	}
	for entry in tracks:
		var stream_copy: AudioStreamOggVorbis = tracks[entry].duplicate()
		stream_copy.loop = true
		ambience_streams[entry] = stream_copy

func set_ambience(track: String, volume: float = 0.0) -> void:
	ambience.volume_db = volume
	if track != ambience_track:
		ambience.stop()
		ambience.stream = ambience_streams.get(track)
		ambience_track = track
	if ambience.stream != null and not muted:
		if not ambience.playing:
			ambience.play()
	elif ambience.playing:
		ambience.stop()

func play_events(events: Array, speed: float = 1.0) -> void:
	for index in events.size():
		var event: Dictionary = events[index]
		match event.get("action", ""):
			"move":
				cue("move")
				if index + 1 < events.size():
					var gap := BoardTile.presentation_gap(event)
					if gap > 0.0:
						await get_tree().create_timer(gap / speed).timeout
			"attack", "counter", "siege":
				var contact := BoardTile.contact_delay(event)
				if event.get("ranged", false):
					await get_tree().create_timer(BoardTile.SHOT_RELEASE / speed).timeout
					cue("shot")
					contact -= BoardTile.SHOT_RELEASE
				await get_tree().create_timer(contact / speed).timeout
				cue("attack")
				if index + 1 < events.size():
					await get_tree().create_timer(.10 / speed).timeout
			"break", "poison":
				cue("attack")

func cue(action: String) -> void:
	if not muted and SOUNDS.has(action):
		stream = SOUNDS[action]
		play()
