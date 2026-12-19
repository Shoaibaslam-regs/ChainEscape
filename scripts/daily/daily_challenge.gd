class_name DailyChallenge
extends RefCounted
## Today's puzzle: generated from the date, so every player gets the same
## board on the same day, offline. Some days carry twists on a weekly rotation,
## picked only from the twists the player has already met (a new player gets
## a plain board).

const SEED_SALT := "chain-escape-daily-v1"
const DIFFICULTY := 0.7
## How many twists each weekday mixes, Sunday first.
const WEEKDAY_TWIST_COUNTS: Array[int] = [2, 0, 1, 0, 1, 0, 1]


## [param known]: the twists the player has met (in LevelSequence.TWIST_ORDER).
static func twists_for(date_key: String, known: Array[String] = LevelSequence.TWIST_ORDER) -> PackedStringArray:
	var count := mini(WEEKDAY_TWIST_COUNTS[DailyDate.weekday(date_key)], known.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s:%s:twists" % [SEED_SALT, date_key]).hash()
	return LevelSequence.pick_distinct(known, count, rng)


static func level_for(date_key: String, known: Array[String] = LevelSequence.TWIST_ORDER) -> LevelData:
	return LevelGenerator.generate_from_seed("%s:%s" % [SEED_SALT, date_key], DIFFICULTY, twists_for(date_key, known))
