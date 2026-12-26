class_name LevelSequence
extends RefCounted
## The endless list of levels, numbered from 1: the hand-made catalog first,
## then generated levels that grow harder up to the generator's limits.
##
## Among the generated levels (everything seeded, the same for every player):
## - A new twist debuts on fixed levels: 25, then every 50 levels (75, 125 …
##   725), in TWIST_ORDER.
## - Vault challenges (a treasure chest each) on CHALLENGE_LEVELS, further
##   apart as the game goes on (the 21st on level 1000, then every 100). They
##   use the newest twist met; later ones mix two to five known twists.
## - After a debut, the next PRACTICE_LEVELS levels use that twist alone.
## - The level after the second twist's practice is the first merge (both).
## - From then on ordinary levels randomly get one known twist
##   (SINGLE_TWIST_CHANCE) or, once merging has started, two to five known
##   twists together (MERGE_CHANCE; bigger mixes are rarer, MERGE_SIZE_WEIGHTS).
##   Outside debuts and practice, no twist appears two levels in a row.
## - Every 50th level hides a master arrow.

## Generated levels it takes to reach the generator's hardest settings.
const DIFFICULTY_RAMP_LEVELS := 30
## The Vaults (a treasure chest each): 21,
## one for each Vault prize, close together at first and further apart
## as the game goes on, the last at level 1000; then one every
## LATE_CHALLENGE_GAP levels.
const CHALLENGE_LEVELS: Array[int] = [15, 30, 50, 70, 95, 120, 150, 180, 215, 250, 290, 335, 385, 440, 500, 565, 635, 710, 795, 890, 1000]
const FIRST_CHALLENGE_LEVEL := 15
const LATE_CHALLENGE_GAP := 100
## A new twist (TWIST_ORDER) on fixed levels: the first on TWIST_FIRST_LEVEL,
## then one every TWIST_GAP levels (between the master levels on the 50s).
const TWIST_FIRST_LEVEL := 25
const TWIST_GAP := 50
const CHALLENGE_SEED_SALT := "chain-escape-vaults-v1"
const CHALLENGE_DIFFICULTY_BONUS := 0.2
## Vaults from this one on mix twists already met, one more every
## CHALLENGE_MERGE_STEP challenges, up to MAX_MERGE.
const COMBINE_FROM_CHALLENGE := 15
const CHALLENGE_MERGE_STEP := 3
## The most twists merged on one level.
const MAX_MERGE := 5
## How likely a merged ordinary level mixes 2, 3, 4 or 5 twists (only as
## many as the player knows).
const MERGE_SIZE_WEIGHTS: Array[float] = [0.5, 0.28, 0.15, 0.07]
const PRACTICE_LEVELS := 2
const SINGLE_TWIST_CHANCE := 0.25
const MERGE_CHANCE := 1.0 / 6.0
const TWIST_SEED_SALT := "chain-escape-twists-v1"
const MASTER_INTERVAL := 50
## Hardness for ordinary levels starts at HARDNESS_START_LEVEL and climbs
## steeply at first (square-root curve), reaching LATE_HARDNESS_MAX after
## LATE_HARDNESS_LEVELS more levels. Vault challenges stay clearly harder:
## each is at least CHALLENGE_HARDNESS_MARGIN above the levels around it.
## Difficulty curve: levels 1-5 are the hand-made tutorial; 6 to
## WARMUP_END_LEVEL warm up steadily from gentle; from there levels are truly
## hard and keep getting harder (difficulty peaks DIFFICULTY_RAMP_LEVELS
## later; hardness keeps climbing for LATE_HARDNESS_LEVELS).
const WARMUP_END_LEVEL := 15
const WARMUP_DIFFICULTY_START := 0.25
const WARMUP_DIFFICULTY_END := 0.6
const WARMUP_HARDNESS_END := 0.25
const HARDNESS_START_LEVEL := WARMUP_END_LEVEL
const LATE_HARDNESS_LEVELS := 250
## Ordinary levels start at HARDNESS_FLOOR and climb to LATE_HARDNESS_MAX.
const HARDNESS_FLOOR := WARMUP_HARDNESS_END
const LATE_HARDNESS_MAX := 0.9
## An EXTREME level every 3-4 levels: from EXTREME_START, the levels 0 and 3
## steps into each 7-level cycle (so 3 apart, then 4, then 3, ...). They get
## the hardest settings, a bigger board and a hardness boost.
const EXTREME_START := 18
const EXTREME_CYCLE := 7
const EXTREME_OFFSETS: Array[int] = [0, 3]
const EXTREME_HARDNESS_BOOST := 0.45
const EXTREME_MIN_HARDNESS := 0.75
const EXTREME_SIZE_BOOST := 0.35
## Wrong moves allowed per level: usually 3, but from MOVES_VARY_FROM some
## levels allow only 2 (MOVES_TWO_CHANCE) or just 1 (MOVES_ONE_CHANCE).
## Vault challenges allow 2; EXTREME and Master levels keep 3 (hard but fair).
const MOVES_VARY_FROM := 15
const MOVES_ONE_CHANCE := 10
const MOVES_TWO_CHANCE := 25
const MOVES_SEED_SALT := "chain-escape-moves-v1"
## Board shapes: from SHAPES_FROM the board changes every 3 or 4 levels.
## About a quarter of those stretches are plain rectangles; of the shaped
## ones about a third are named shapes (in turn, varied each time) and the
## rest generated shapes (never the same twice).
const SHAPES_FROM := 10
## INSANE levels (the EXTREME slots, every 3-4 levels): rock traps, a
## single free arrow at the start, 1 wrong move, hidden chains this often.
const INSANE_HIDDEN_CHANCE := 0.5
const SHAPE_RUN_MIN := 3
const SHAPE_RUN_MAX := 4
const SHAPE_PLAIN_CHANCE := 25
const SHAPE_NAMED_CHANCE := 25
const SHAPE_SEED_SALT := "chain-escape-shapes-v1"
## Big boards are easy to mis-tap on a phone: from this board size there is
## never a 1-move level, and the very biggest always allow 3.
const MOVES_NO_ONE_FROM_SIZE := 0.45
const MOVES_ALWAYS_THREE_FROM_SIZE := 0.8
const CHALLENGE_HARDNESS_START := 0.2
const CHALLENGE_HARDNESS_STEP := 0.07
const CHALLENGE_HARDNESS_MARGIN := 0.25
## Boards grow beyond 8 x 10 from BOARD_GROWTH_START_LEVEL, reaching their
## largest size BOARD_GROWTH_LEVELS later.
const BOARD_GROWTH_START_LEVEL := 15
const BOARD_GROWTH_LEVELS := 200
## The order in which twists are introduced.
## The special arrows come right after the first three (levels up to the
## fourth Vault challenge are unchanged).
const TWIST_ORDER: Array[String] = [
	LevelData.TWIST_DOUBLE_LOCKS,
	LevelData.TWIST_WALLS,
	LevelData.TWIST_LONG_CHAINS,
	LevelData.TWIST_WIND,
	LevelData.TWIST_TIME_FREEZE,
	LevelData.TWIST_TWINS,
	LevelData.TWIST_HIDDEN_LINKS,
	LevelData.TWIST_BLACK_HOLES,
	LevelData.TWIST_MIRRORS,
	LevelData.TWIST_BOMBS,
	LevelData.TWIST_HEAVY,
	LevelData.TWIST_BURNING,
	LevelData.TWIST_GHOST,
	LevelData.TWIST_MAGNETIC,
	LevelData.TWIST_ELECTRIC,
]

var _handmade: LevelCatalog
## Generated levels kept ready (hard levels take a moment to generate, so
## the next one is prepared in the background while the player plays).
var _cache: Dictionary[int, LevelData] = {}
var _cache_mutex := Mutex.new()
var _prefetch_tasks: Dictionary[int, int] = {}
const CACHE_SIZE := 4


## Generated levels are also saved to disk (when a folder is given), so a
## level built once opens instantly afterwards. Saved levels live in a folder
## per GENERATION_VERSION: raise it whenever level output changes (the
## fingerprint test in test_level_generator.gd fails until you do), and old
## folders are removed.
const GENERATION_VERSION := 11
var _disk_dir: String = ""


func _init(handmade: LevelCatalog, disk_cache_dir: String = "") -> void:
	_handmade = handmade if handmade != null else LevelCatalog.new()
	if not disk_cache_dir.is_empty():
		_disk_dir = disk_cache_dir.path_join("v%d" % GENERATION_VERSION)
		DirAccess.make_dir_recursive_absolute(_disk_dir)
		_remove_old_versions(disk_cache_dir)


func _remove_old_versions(root: String) -> void:
	var keep := "v%d" % GENERATION_VERSION
	for folder: String in DirAccess.get_directories_at(root):
		if folder == keep:
			continue
		var old := root.path_join(folder)
		for file: String in DirAccess.get_files_at(old):
			DirAccess.remove_absolute(old.path_join(file))
		DirAccess.remove_absolute(old)


## A generated level from disk if it was built before, otherwise built now
## (and saved for next time).
func _load_or_generate(level_number: int) -> LevelData:
	if not _disk_dir.is_empty():
		var path := _disk_path(level_number)
		if FileAccess.file_exists(path):
			var saved := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as LevelData
			if saved != null and saved.build_board() != null:
				if OS.is_debug_build():
					print("[levels] loaded level %d from disk" % level_number)
				return saved
	var level := _generate(level_number)
	if level != null and not _disk_dir.is_empty():
		var saved_ok := ResourceSaver.save(level, _disk_path(level_number))
		if saved_ok != OK:
			push_warning("LevelSequence: could not save level %d (%s)." % [level_number, error_string(saved_ok)])
	return level


func _disk_path(level_number: int) -> String:
	return _disk_dir.path_join("level_%d.tres" % level_number)


func is_saved_on_disk(level_number: int) -> bool:
	return not _disk_dir.is_empty() and FileAccess.file_exists(_disk_path(level_number))


func handmade_count() -> int:
	return _handmade.count()


func is_generated(level_number: int) -> bool:
	return level_number > _handmade.count()


## Returns the level, or null for numbers below 1 (or a generator failure).
## Generated levels come from the cache when prefetched (or played before).
func get_level(level_number: int) -> LevelData:
	if level_number < 1:
		return null
	if not is_generated(level_number):
		return _handmade.get_level(level_number - 1)
	_wait_for_prefetch(level_number)
	_cache_mutex.lock()
	var cached: LevelData = _cache.get(level_number)
	_cache_mutex.unlock()
	if cached != null:
		return cached
	var level := _load_or_generate(level_number)
	_store(level_number, level)
	return level


## Starts generating [param level_number] on a worker thread, if needed.
func prefetch(level_number: int) -> void:
	if not is_generated(level_number) or _prefetch_tasks.has(level_number):
		return
	_cache_mutex.lock()
	var cached := _cache.has(level_number)
	_cache_mutex.unlock()
	if cached:
		return
	_prefetch_tasks[level_number] = WorkerThreadPool.add_task(func() -> void:
		_store(level_number, _load_or_generate(level_number)))


func is_cached(level_number: int) -> bool:
	_cache_mutex.lock()
	var cached := _cache.has(level_number)
	_cache_mutex.unlock()
	return cached


## Waits for every background generation (call before quitting).
func finish_prefetch() -> void:
	for level_number: int in _prefetch_tasks.keys():
		_wait_for_prefetch(level_number)


func _wait_for_prefetch(level_number: int) -> void:
	if _prefetch_tasks.has(level_number):
		WorkerThreadPool.wait_for_task_completion(_prefetch_tasks[level_number])
		_prefetch_tasks.erase(level_number)


func _store(level_number: int, level: LevelData) -> void:
	if level == null:
		return
	_cache_mutex.lock()
	_cache[level_number] = level
	while _cache.size() > CACHE_SIZE:
		_cache.erase(_cache.keys().min())
	_cache_mutex.unlock()


func _generate(level_number: int) -> LevelData:
	var challenge := challenge_index(level_number)
	var twists := twists_for_level(level_number)
	var difficulty := difficulty_for(level_number)
	if challenge >= 0:
		difficulty = minf(difficulty + CHALLENGE_DIFFICULTY_BONUS, 1.0)
	var started_usec := Time.get_ticks_usec()
	var level := LevelGenerator.generate(level_number, difficulty, twists, is_master_level(level_number), hardness_for(level_number), size_for(level_number), shape_for(level_number), is_extreme(level_number))
	# Debug builds only: lets us read real build times from the phone's log.
	if OS.is_debug_build():
		print("[levels] built level %d in %d ms" % [level_number, (Time.get_ticks_usec() - started_usec) / 1000])
	if level == null:
		return null
	if challenge >= 0:
		level.is_challenge = true
	var debut := debut_index(level_number)
	if debut >= 0:
		level.new_twist = TWIST_ORDER[debut]
	level.is_extreme = is_extreme(level_number)
	level.is_first_merge = level_number == first_merge_level()
	level.is_first_master = level_number == first_master_level()
	return level


## Twists used by [param level_number] (empty for hand-made levels).
func twists_for_level(level_number: int) -> PackedStringArray:
	if not is_generated(level_number):
		return PackedStringArray()
	var twists := base_twists_for_level(level_number)
	if is_extreme(level_number):
		# INSANE levels: rock traps, and hidden chains about half the time;
		# at most two other twists (their start stays narrow).
		if twists.size() > 2:
			twists.resize(2)
		twists.append(LevelData.TWIST_ROCKS)
		var dice := RandomNumberGenerator.new()
		dice.seed = ("%s:insane:%d" % [TWIST_SEED_SALT, level_number]).hash()
		if dice.randf() < INSANE_HIDDEN_CHANCE and not twists.has(LevelData.TWIST_HIDDEN_LINKS):
			twists.append(LevelData.TWIST_HIDDEN_LINKS)
	return twists


## The regular twist schedule, without what INSANE levels add on top.
func base_twists_for_level(level_number: int) -> PackedStringArray:
	var scheduled: Variant = _scheduled_twists(level_number)
	if scheduled != null:
		return scheduled
	var twists := _random_twists(level_number)
	var previous: Variant = _scheduled_twists(level_number - 1)
	var previous_twists: PackedStringArray = previous if previous != null else _random_twists(level_number - 1)
	var filtered := PackedStringArray()
	for twist: String in twists:
		if not previous_twists.has(twist):
			filtered.append(twist)
	return filtered


## Level where twist [param twist_index] (in TWIST_ORDER) debuts.
func debut_level(twist_index: int) -> int:
	return TWIST_FIRST_LEVEL + twist_index * TWIST_GAP


## The twist (index in TWIST_ORDER) that debuts on [param level_number], or -1.
func debut_index(level_number: int) -> int:
	if not is_generated(level_number) or level_number < TWIST_FIRST_LEVEL:
		return -1
	var since := level_number - TWIST_FIRST_LEVEL
	if since % TWIST_GAP != 0 or since / TWIST_GAP >= TWIST_ORDER.size():
		return -1
	return since / TWIST_GAP


## Level number of the Vault challenge with [param index].
func challenge_level(index: int) -> int:
	var level := FIRST_CHALLENGE_LEVEL
	for step: int in index:
		level += challenge_gap(step)
	return level


func first_merge_level() -> int:
	return debut_level(1) + PRACTICE_LEVELS + 1


func first_master_level() -> int:
	var level := MASTER_INTERVAL
	while not is_generated(level):
		level += MASTER_INTERVAL
	return level


## Twists fixed by the schedule (challenge, practice, first merge), or null
## if the level is left to chance.
func _scheduled_twists(level_number: int) -> Variant:
	if not is_generated(level_number):
		return PackedStringArray()
	var debut := debut_index(level_number)
	if debut >= 0:
		return PackedStringArray([TWIST_ORDER[debut]])
	var challenge := challenge_index(level_number)
	if challenge >= 0:
		return twists_for_challenge(challenge)
	for index: int in TWIST_ORDER.size():
		var since_debut := level_number - debut_level(index)
		if since_debut >= 1 and since_debut <= PRACTICE_LEVELS:
			return PackedStringArray([TWIST_ORDER[index]])
	if level_number == first_merge_level():
		return PackedStringArray([TWIST_ORDER[0], TWIST_ORDER[1]])
	return null


## The seeded random roll for an ordinary level, before the "not the same
## twist two levels in a row" rule.
func _random_twists(level_number: int) -> PackedStringArray:
	var known: Array[String] = []
	for index: int in TWIST_ORDER.size():
		if debut_level(index) < level_number:
			known.append(TWIST_ORDER[index])
	if known.is_empty() or not is_generated(level_number):
		return PackedStringArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s:%d" % [TWIST_SEED_SALT, level_number]).hash()
	var roll := rng.randf()
	var can_merge := known.size() >= 2 and level_number > first_merge_level()
	if can_merge and roll < MERGE_CHANCE:
		# The size has its own dice, so the first two picks stay as before.
		var size_dice := RandomNumberGenerator.new()
		size_dice.seed = ("%s:size:%d" % [TWIST_SEED_SALT, level_number]).hash()
		return pick_distinct(known, _merge_size(known.size(), size_dice), rng)
	if roll < (MERGE_CHANCE if can_merge else 0.0) + SINGLE_TWIST_CHANCE:
		return pick_distinct(known, 1, rng)
	return PackedStringArray()


## How many twists a merged level mixes: 2 to MAX_MERGE, never more than
## [param known].
static func _merge_size(known: int, rng: RandomNumberGenerator) -> int:
	var largest := mini(MAX_MERGE, known)
	var total := 0.0
	for count: int in range(2, largest + 1):
		total += MERGE_SIZE_WEIGHTS[count - 2]
	var pick := rng.randf() * total
	for count: int in range(2, largest + 1):
		pick -= MERGE_SIZE_WEIGHTS[count - 2]
		if pick <= 0.0:
			return count
	return largest


static func pick_distinct(pool: Array[String], count: int, rng: RandomNumberGenerator) -> PackedStringArray:
	var remaining := pool.duplicate()
	var picked := PackedStringArray()
	for index: int in mini(count, remaining.size()):
		picked.append(remaining.pop_at(rng.randi_range(0, remaining.size() - 1)))
	return picked


## 0.0 for the first generated level, rising to 1.0 over DIFFICULTY_RAMP_LEVELS.
func difficulty_for(level_number: int) -> float:
	if is_extreme(level_number):
		return 1.0
	if level_number <= WARMUP_END_LEVEL:
		return lerpf(WARMUP_DIFFICULTY_START, WARMUP_DIFFICULTY_END, _warmup_progress(level_number))
	return lerpf(WARMUP_DIFFICULTY_END, 1.0, clampf(float(level_number - WARMUP_END_LEVEL) / DIFFICULTY_RAMP_LEVELS, 0.0, 1.0))


## 0 at the first generated level, 1 at the end of the warm-up.
func _warmup_progress(level_number: int) -> float:
	var first := _handmade.count() + 1
	return clampf(float(level_number - first) / maxf(WARMUP_END_LEVEL - first, 1.0), 0.0, 1.0)


## The board shape for [param level_number] (see BoardShapes), or {} for a
## plain rectangle. Every level of a 3-4 level stretch shares its shape.
func shape_for(level_number: int) -> Dictionary:
	if not is_generated(level_number) or level_number < SHAPES_FROM:
		return {}
	var run := 0
	var start := SHAPES_FROM
	var named_runs := 0
	var generated_runs := 0
	while true:
		# Hashes of similar text come out close together, so mix them through
		# a random generator before rolling.
		var dice := RandomNumberGenerator.new()
		dice.seed = ("%s:run:%d" % [SHAPE_SEED_SALT, run]).hash()
		var length := dice.randi_range(SHAPE_RUN_MIN, SHAPE_RUN_MAX)
		var roll := dice.randi_range(0, 99)
		var named := roll >= SHAPE_PLAIN_CHANCE and roll < SHAPE_PLAIN_CHANCE + SHAPE_NAMED_CHANCE
		if level_number < start + length:
			if roll < SHAPE_PLAIN_CHANCE:
				return {}
			var seed := dice.randi()
			if named:
				return {"kind": "named", "name": BoardShapes.NAMED[named_runs % BoardShapes.NAMED.size()], "seed": seed}
			return {"kind": "generated", "name": BoardShapes.GENERATED[generated_runs % BoardShapes.GENERATED.size()], "seed": seed}
		if named:
			named_runs += 1
		elif roll >= SHAPE_PLAIN_CHANCE:
			generated_runs += 1
		start += length
		run += 1
	return {}


## Wrong moves allowed on numbered level [param level_number] (1 to 3).
func moves_for(level_number: int) -> int:
	if is_extreme(level_number):
		# INSANE: guessing is punished (2 on the biggest boards, easy to mis-tap).
		return 1 if size_for(level_number) < MOVES_NO_ONE_FROM_SIZE else 2
	if not is_generated(level_number) or is_master_level(level_number):
		return WrongMoveBudget.DEFAULT_LIMIT
	if size_for(level_number) >= MOVES_ALWAYS_THREE_FROM_SIZE:
		return WrongMoveBudget.DEFAULT_LIMIT
	if challenge_index(level_number) >= 0:
		return 2
	if level_number < MOVES_VARY_FROM:
		return WrongMoveBudget.DEFAULT_LIMIT
	var roll := absi(("%s:%d" % [MOVES_SEED_SALT, level_number]).hash()) % 100
	if roll < MOVES_ONE_CHANCE:
		return 1 if size_for(level_number) < MOVES_NO_ONE_FROM_SIZE else 2
	if roll < MOVES_ONE_CHANCE + MOVES_TWO_CHANCE:
		return 2
	return WrongMoveBudget.DEFAULT_LIMIT


## True for the EXTREME levels (every 3-4 levels; never a Vault or Master
## level, which are special already).
func is_extreme(level_number: int) -> bool:
	if not is_generated(level_number) or level_number < EXTREME_START:
		return false
	if is_master_level(level_number) or challenge_index(level_number) >= 0 or debut_index(level_number) >= 0:
		return false
	return EXTREME_OFFSETS.has((level_number - EXTREME_START) % EXTREME_CYCLE)


## Extra hardness (0..1) beyond the difficulty ramp. Ordinary levels start
## at 0 and rise slowly once the ramp is complete; Vault challenge number k
## gets CHALLENGE_HARDNESS_START + k * CHALLENGE_HARDNESS_STEP (capped at 1).
func hardness_for(level_number: int) -> float:
	var ordinary := _ordinary_hardness(level_number)
	var challenge := challenge_index(level_number)
	if challenge >= 0:
		var scheduled := CHALLENGE_HARDNESS_START + challenge * CHALLENGE_HARDNESS_STEP
		return minf(maxf(scheduled, ordinary + CHALLENGE_HARDNESS_MARGIN), 1.0)
	if is_extreme(level_number):
		return minf(maxf(ordinary + EXTREME_HARDNESS_BOOST, EXTREME_MIN_HARDNESS), 1.0)
	return ordinary


func _ordinary_hardness(level_number: int) -> float:
	if not is_generated(level_number):
		return 0.0
	if level_number < WARMUP_END_LEVEL:
		return lerpf(0.0, WARMUP_HARDNESS_END, _warmup_progress(level_number))
	var t := clampf(float(level_number - HARDNESS_START_LEVEL) / LATE_HARDNESS_LEVELS, 0.0, 1.0)
	return lerpf(HARDNESS_FLOOR, LATE_HARDNESS_MAX, sqrt(t))


## 0..1: how far the board has grown past 8 x 10 (more, smaller arrows).
func size_for(level_number: int) -> float:
	if not is_generated(level_number):
		return 0.0
	var growth := clampf(float(level_number - BOARD_GROWTH_START_LEVEL) / BOARD_GROWTH_LEVELS, 0.0, 1.0)
	if is_extreme(level_number):
		growth = minf(growth + EXTREME_SIZE_BOOST, 1.0)
	return growth


## 0-based index of the Vault challenge at [param level_number], or -1.
func challenge_index(level_number: int) -> int:
	if not is_generated(level_number) or level_number < FIRST_CHALLENGE_LEVEL:
		return -1
	var challenge_level := FIRST_CHALLENGE_LEVEL
	var index := 0
	while challenge_level < level_number:
		challenge_level += challenge_gap(index)
		index += 1
	return index if challenge_level == level_number else -1


## The next special level after [param level_number]: {"level": n,
## "kind": "vault" or "master"}. A master level wins if both coincide.
func next_special_after(level_number: int) -> Dictionary:
	var next_master := (level_number / MASTER_INTERVAL + 1) * MASTER_INTERVAL
	while not is_generated(next_master):
		next_master += MASTER_INTERVAL
	var next_vault := FIRST_CHALLENGE_LEVEL
	var index := 0
	while next_vault <= level_number:
		next_vault += challenge_gap(index)
		index += 1
	if next_master <= next_vault:
		return {"level": next_master, "kind": "master"}
	return {"level": next_vault, "kind": "vault"}


## Short countdown text, e.g. "NEXT VAULT IN 8" or "MASTER LEVEL NEXT".
func next_special_label(level_number: int) -> String:
	var special := next_special_after(level_number)
	var name := "MASTER LEVEL" if special["kind"] == "master" else "VAULT"
	var distance: int = special["level"] - level_number
	if distance <= 1:
		return "%s NEXT" % name
	return "NEXT %s IN %d" % [name, distance]


## Label for the Play button before playing [param level_number]: the
## special level itself ("VAULT CHALLENGE") or how far away the next one is.
func upcoming_label(level_number: int) -> String:
	var special := next_special_after(level_number - 1)
	var name := "MASTER LEVEL" if special["kind"] == "master" else "VAULT"
	var distance: int = special["level"] - level_number
	if distance == 0:
		return "MASTER LEVEL" if special["kind"] == "master" else "VAULT CHALLENGE"
	return "%s IN %d" % [name, distance]


func is_challenge(level_number: int) -> bool:
	return challenge_index(level_number) >= 0


func is_master_level(level_number: int) -> bool:
	return is_generated(level_number) and level_number % MASTER_INTERVAL == 0


## Levels between challenge [param index] and the next one.
static func challenge_gap(index: int) -> int:
	if index + 1 < CHALLENGE_LEVELS.size():
		return CHALLENGE_LEVELS[index + 1] - CHALLENGE_LEVELS[index]
	return LATE_CHALLENGE_GAP


## Vault [param index]'s twists, from those already met: the newest one
## alone at first; from COMBINE_FROM_CHALLENGE on, several mixed, one more
## every CHALLENGE_MERGE_STEP Vaults (up to MAX_MERGE). None before the
## first twist.
func twists_for_challenge(index: int) -> PackedStringArray:
	var level := challenge_level(index)
	var known: Array[String] = []
	for twist: int in TWIST_ORDER.size():
		if debut_level(twist) < level:
			known.append(TWIST_ORDER[twist])
	if known.is_empty():
		return PackedStringArray()
	if index < COMBINE_FROM_CHALLENGE or known.size() < 2:
		return PackedStringArray([known[known.size() - 1]])
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s:twists:%d" % [CHALLENGE_SEED_SALT, index]).hash()
	var count := mini(mini(2 + (index - COMBINE_FROM_CHALLENGE) / CHALLENGE_MERGE_STEP, MAX_MERGE), known.size())
	return pick_distinct(known, count, rng)
