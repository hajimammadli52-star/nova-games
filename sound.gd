extends AudioStreamPlayer

var muted := false
const SOUNDS := {
	"move": preload("res://audio/move.wav"),
	"attack": preload("res://audio/attack.wav"),
	"shot": preload("res://audio/shot.wav"),
}

func play_events(events: Array) -> void:
	for event in events:
		match event.get("action", ""):
			"move":
				cue("move")
			"attack", "counter", "siege":
				if event.get("ranged", false):
					cue("shot")
					await get_tree().create_timer(0.19).timeout
				cue("attack")
				await get_tree().create_timer(0.14).timeout
			"break", "poison":
				cue("attack")

func cue(action: String) -> void:
	if not muted and SOUNDS.has(action):
		stream = SOUNDS[action]
		play()
