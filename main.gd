extends Shell

var balance: SiegeBalance = load("res://data/balance.tres")


func app_title() -> String:
	return "Siege Stack"


func tagline() -> String:
	return "Stack your tower, fire at theirs, and keep your crown up."


func accent() -> Color:
	return Color("#d9733f")


func level_count() -> int:
	return balance.levels.size()


func level_name(level: int) -> String:
	return balance.levels[level].title


func make_game(_level: int) -> Control:
	var c: Control = Control.new()
	c.add_user_signal("finished", [{"name": "won", "type": TYPE_BOOL}, {"name": "stars", "type": TYPE_INT}, {"name": "text", "type": TYPE_STRING}])
	return c
