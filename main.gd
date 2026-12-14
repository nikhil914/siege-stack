extends Shell

var balance: SiegeBalance = load("res://data/balance.tres")


func app_title() -> String:
	return Str.APP


func tagline() -> String:
	return Str.TAGLINE


func accent() -> Color:
	return Ui.PRIMARY


func level_count() -> int:
	return balance.levels.size()


func level_name(level: int) -> String:
	return balance.levels[level].title


func make_game(level: int) -> Control:
	var view: BattleView = BattleView.new()
	view.setup(balance, level, not Save.tutorial_done() and level == 0)
	return view
