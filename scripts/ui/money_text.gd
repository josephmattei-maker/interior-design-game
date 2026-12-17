# Writes dollar amounts the way the panels show them: 12500 becomes $12,500.
class_name MoneyText
extends RefCounted


static func of(amount: int) -> String:
	var text := str(absi(amount))
	for at in range(text.length() - 3, 0, -3):
		text = text.insert(at, ",")
	return ("-$" if amount < 0 else "$") + text
