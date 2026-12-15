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


func chapter_names() -> PackedStringArray:
	return balance.chapters


func levels_per_chapter() -> int:
	return balance.levels_per_chapter


func make_game(level: int) -> Control:
	var view: BattleView = BattleView.new()
	view.setup(balance, level, not Save.tutorial_done() and level == 0)
	return view
