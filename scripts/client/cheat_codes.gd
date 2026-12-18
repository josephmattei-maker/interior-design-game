# Secret codes typed into the Misc page, and what each one does.
class_name CheatCodes
extends RefCounted

## Code to the minutes of "unlock everything" it gives.
const UNLOCKS := {"unlockall10": 10.0}


## Code to graphics options it sets: a look, not an unlock.
const LOOKS := {
	"horror": {"vignette": 0.8, "grain": 0.4, "contrast": 0.8, "saturation": 0.5,
			"brightness": 0.78, "chroma": 0.3, "fog": 2, "fog_density": 0.6, "bloom_strength": 0.4,
			"white_point": 3.0, "flare": 0.0, "blur": 1.2, "motion_blur": 0.3},
}


## The graphics options a code sets, or empty if it is not a look.
static func look_for(text: String) -> Dictionary:
	return LOOKS.get(text.strip_edges().to_lower(), {})


## Tries a code. Returns what to tell the player.
static func redeem(text: String, client: ClientMode) -> String:
	var code := text.strip_edges().to_lower()
	if code.is_empty():
		return "Type a code first."
	if UNLOCKS.has(code):
		client.unlock_all(UNLOCKS[code])
		return "Every item is open for %d minutes, or until you close the game." % int(UNLOCKS[code])
	match code:
		"tinyplayer":
			Walkthrough.tiny_next = true
			return "You will be half your size the next time you walk."
		"pickyclient":
			client.make_next_picky()
			return "Your next random client will be very hard to please, and pays double."
	return "That code does nothing."
