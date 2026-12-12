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


func make_game(level: int) -> Control:
	var view: BattleView = BattleView.new()
	view.setup(balance, level)
	return view
