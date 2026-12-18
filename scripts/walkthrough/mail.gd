# Picks the next letter. In a client's house it is mostly their post, so you learn who they are;
# at home it is notes from the people you built for. Junk turns up either way.
class_name Mail
extends RefCounted

const BOOK: MailBook = preload("res://data/mail_book.tres")

## How often the post is only junk.
var junk_chance := 0.2

# Letters already shown this session, so they do not come round again straight away.
var _read: Dictionary[String, bool] = {}


## {"from", "to", "text"} for the house being walked in.
func next_letter(client: ClientMode) -> Dictionary:
	var to := "You"
	var pool := PackedStringArray()
	if client.brief != null:
		to = _first_name(client.brief)
		pool = _letters_to(client.brief)
	else:
		for done: ClientBrief in client.clients:
			if client.is_finished(done):
				pool.append_array(_letters_from(done))
		# Nobody built for yet: post about the neighbours you will meet.
		if pool.is_empty():
			to = "a neighbour, delivered here by mistake"
			var next: ClientBrief = client.clients.pick_random()
			pool = _letters_to(next)
	if pool.is_empty() or randf() < junk_chance:
		pool = BOOK.junk
	var fresh: Array = Array(pool).filter(func(line: String) -> bool: return not _read.has(line))
	if fresh.is_empty():
		for line in pool:
			_read.erase(line)
		fresh = Array(pool)
	var picked: String = fresh.pick_random()
	_read[picked] = true
	var parts := picked.split("|")
	return {"from": parts[0], "to": to, "text": parts[1]}


func _letters_to(brief: ClientBrief) -> PackedStringArray:
	var found: PackedStringArray = BOOK.to_client.get(String(brief.id), PackedStringArray())
	if found.is_empty():
		found = BOOK.by_job.get(_job(brief), PackedStringArray())
	var filled := PackedStringArray()
	for line in found:
		filled.append(line.replace("{name}", _first_name(brief)))
	return filled


# A finished client's thank-you; those without one send on a bit of their own post.
func _letters_from(brief: ClientBrief) -> PackedStringArray:
	if BOOK.thanks.has(String(brief.id)):
		return PackedStringArray([BOOK.thanks[String(brief.id)]])
	var reaction: String = brief.reactions[-1] if not brief.reactions.is_empty() else "Thank you."
	return PackedStringArray(["%s|%s We are settling in. Come by when you're passing."
			% [_first_name(brief), reaction]])


func _job(brief: ClientBrief) -> String:
	var parts := brief.display_name.split(", the ")
	return parts[1].get_slice(" (", 0) if parts.size() > 1 else ""


func _first_name(brief: ClientBrief) -> String:
	return brief.display_name.get_slice(",", 0)
