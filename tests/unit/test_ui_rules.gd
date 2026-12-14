extends GutTest


func test_wind_levels() -> void:
	assert_eq(WindGauge.level_of(0.0), 0)
	assert_eq(WindGauge.level_of(0.3), 1)
	assert_eq(WindGauge.level_of(-0.3), 1, "direction does not change strength")
	assert_eq(WindGauge.level_of(1.0), 2)
	assert_eq(WindGauge.level_of(2.0), 3)
	assert_eq(Str.WIND_WORDS.size(), WindGauge.STEPS.size() + 1)


func test_each_player_block_has_its_own_texture() -> void:
	var bal: SiegeBalance = load("res://data/balance.tres")
	var seen: Dictionary = {}
	for def: BlockDef in bal.blocks:
		seen[BlockArt.pattern_for(bal, def)] = true
	assert_eq(seen.size(), bal.blocks.size())
