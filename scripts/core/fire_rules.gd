class_name FireRules
extends RefCounted
## A Burning Arrow level's fire settings (see LevelData's fire_* fields and
## FireSpread). Pure data, shared by the board and its copies.

## Seconds a burning arrow takes to set its next linked arrow alight.
const DEFAULT_DELAY := 7.0
## Seconds until a newly lit arrow grows from Ignition to Burning, and
## from Burning to Critical.
const DEFAULT_STAGES := Vector2(4.0, 12.0)
## Most arrows allowed to burn at once, by the board's arrow count: up to
## 10 arrows 3, up to 15 -> 5, bigger boards 6. Never fewer than LIMIT_MIN
## or more than LIMIT_MAX (user's choice, 2026-12-09), however big the
## board.
const LIMIT_TABLE: Array[Vector2i] = [Vector2i(10, 3), Vector2i(15, 5)]
const LIMIT_MIN := 3
const LIMIT_MAX := 6

var delay: float = DEFAULT_DELAY
## Most arrows burning at once; one more fails the level (0: by the table).
var limit: int = 0
## How many links away from a starting fire the fire may reach (0: no limit).
var max_depth: int = 0
var stages: Vector2 = DEFAULT_STAGES
## Off: the fires burn (and must still be put out) but never spread.
var spreads: bool = true


## The recommended limit for a board of [param arrows] arrows.
static func limit_for(arrows: int) -> int:
	for row: Vector2i in LIMIT_TABLE:
		if arrows <= row.x:
			return clampi(row.y, LIMIT_MIN, LIMIT_MAX)
	return LIMIT_MAX


## The limit in force on a board that started with [param arrows] arrows.
func limit_on(arrows: int) -> int:
	return limit if limit > 0 else limit_for(arrows)


func duplicate_rules() -> FireRules:
	var copy := FireRules.new()
	copy.delay = delay
	copy.limit = limit
	copy.max_depth = max_depth
	copy.stages = stages
	copy.spreads = spreads
	return copy
