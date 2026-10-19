class_name Campaign
## The nine levels of the long way home, in order.
##
##   1 Grassy Plains        golden afternoon, the storm building
##   2 Destroyed Forest     night storm, rain and lightning
##   3 Storm Village        grey morning that clears
##   4 Waterfall Cliffside  bright midday
##   5 Mushroom Trip        endless purple night
##   6 Giants' Village      misty morning
##   7 First Frost Pass     night, the first snow, the northern lights
##   8 The Old Squall       Stormcrag, a storm-dark morning (the boss)
##   9 Sunny Forest         afternoon to sunset to violet dusk, and home

const LEVELS := 9


static func make(n: int) -> LevelDef:
	match n:
		2: return LevelStorm.new()
		3: return LevelVillage.new()
		4: return LevelFalls.new()
		5: return LevelDream.new()
		6: return LevelGiants.new()
		7: return LevelFrost.new()
		8: return LevelSquall.new()
		9: return LevelHome.new()
	return LevelPlains.new()


static func title_of(n: int) -> String:
	return make(n).title
