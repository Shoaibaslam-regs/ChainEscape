class_name FirebaseLeaderboard
extends LeaderboardSource
## The online leaderboard (Firebase, free plan): the screens ask it exactly
## as they ask DemoLeaderboard.
##
## Firestore:
##   players/{uid}                   who they are + all_points (All time)
##   weeks/{week}/scores/{uid}       the week's points + who they are + group
##   weeks/{week}/groups/{tier}      {count}: players who joined that tier's
##                                   groups this week (groups of GROUP_SIZE)
## Each phone writes only its own documents (firebase/firestore.rules). The
## Monday tier move is worked out by each phone from its group's places
## (LeaderboardStore keeps it waiting until the phone is online).
## Built so a server (Blaze plan) can later write ready-made boards instead.

const SHOWN := 100
const GROUP_SIZE := 100
## A board fetched this recently is shown again without asking (saves reads).
const CACHE_SECONDS := 180
## The player's own documents are written at most this often.
const UPLOAD_GAP_SECONDS := 60
## Who they are: the fields every score and player document has.
const PROFILE_FIELDS: Array[String] = ["name", "country", "avatar", "frame", "plate", "tier", "level", "streak", "prizes", "prizes_total", "all_points"]

var client: FirebaseClient
var store: LeaderboardStore
## The place in the tier's group of 100 last worked out (0: none).
var group_rank := 0

var _serial := 0
var _cache: Dictionary = {}
var _last_upload := 0
var _last_sent := ""
var _uploading := false


func _init(p_client: FirebaseClient, p_store: LeaderboardStore) -> void:
	client = p_client
	store = p_store


func request(scope: String, period: String, me: Dictionary) -> void:
	_serial += 1
	_fetch(_serial, scope, period, me)


## Marks the boards kept as old (the player's points changed): they still
## show at once, then the fresh ones replace them.
func forget() -> void:
	for key: String in _cache:
		_cache[key]["at"] = 0


func _cache_key(scope: String, period: String, me: Dictionary) -> String:
	return "%s/%s/%s" % [scope, period, me.get("country", "")]


static func _is_fresh(kept: Dictionary) -> bool:
	return LeaderboardWeek.now() - int(kept["at"]) < CACHE_SECONDS


# --- The player's own documents -----------------------------------------------------

## Writes the player's week score and profile (joined players only; at most
## every UPLOAD_GAP_SECONDS unless [param now]). [param me] is the WEEK player.
func upload(me: Dictionary, now: bool = false) -> bool:
	if store == null or not store.joined or _uploading:
		return false
	var data := profile_of(me)
	data["points"] = int(me.get("points", 0))
	# The photo goes up first; without it others see the default badge.
	if data["avatar"] == AvatarCatalog.PHOTO and not await PhotoCache.upload_own():
		data["avatar"] = AvatarCatalog.BADGE
		data["photo"] = 0
	var sent := JSON.stringify(data)
	var unix := LeaderboardWeek.now()
	if sent == _last_sent and (not now or unix - _last_upload < 5):
		return true
	if not now and unix - _last_upload < UPLOAD_GAP_SECONDS:
		return false
	_uploading = true
	var ok := await _upload(data, unix)
	_uploading = false
	if ok:
		_last_sent = sent
		_last_upload = unix
		forget()
	return ok


func _upload(data: Dictionary, unix: int) -> bool:
	if not await client.ensure_signed_in():
		return false
	var week := LeaderboardWeek.index_of(unix)
	var group := store.group_of(week)
	if group.is_empty():
		var tier := Tiers.valid(int(data.get("tier", Tiers.BRONZE)))
		var joined_as := await client.increment("weeks/%d/groups/%d" % [week, tier], "count")
		if joined_as < 1:
			return false
		group = group_id(tier, joined_as)
		store.set_group(week, group)
	var score := data.duplicate()
	score["group"] = group
	score["updated"] = unix
	if not await client.set_doc("weeks/%d/scores/%s" % [week, client.uid], score):
		return false
	var profile := profile_of(data)
	profile["updated"] = unix
	await client.set_doc("players/%s" % client.uid, profile)
	var points := int(data["points"])
	if points > 0:
		var above := await client.count("weeks/%d" % week, FirebaseClient.query("scores", "points", 0, {"group": group}, points))
		if above >= 0:
			group_rank = above + 1
	return true


## "2-0" is tier 2's first group of 100: the [param number]th player to
## join it this week goes in group (number - 1) / GROUP_SIZE.
static func group_id(tier: int, number: int) -> String:
	return "%d-%d" % [tier, (maxi(number, 1) - 1) / GROUP_SIZE]


## What other players see of [param me] (no points).
static func profile_of(me: Dictionary) -> Dictionary:
	var data := {}
	for field: String in PROFILE_FIELDS:
		var value: Variant = me.get(field, "" if field in ["name", "country", "avatar", "frame", "plate"] else 0)
		data[field] = String(value).left(24) if value is String else int(value)
	# The own photo: its version, so others fetch the right one (PhotoCache).
	data["photo"] = int(me.get("photo", 0)) if data["avatar"] == AvatarCatalog.PHOTO else 0
	return data


func last_top(news: Dictionary, me: Dictionary) -> Array:
	var group := String(news.get("group", ""))
	if group.is_empty() or not await client.ensure_signed_in():
		return []
	var found: Variant = await client.run_query("weeks/%d" % int(news["week"]), FirebaseClient.query("scores", "points", 4, {"group": group}))
	if not found is Array:
		return []
	var three: Array = []
	for row: Dictionary in found:
		if String(row["id"]) == client.uid:
			continue
		var player: Dictionary = (row["data"] as Dictionary).duplicate()
		player["id"] = row["id"]
		player["points"] = int(player.get("points", 0))
		three.append(player)
	var own := me.duplicate()
	own["tier"] = int(news.get("from", 0))
	return with_me_at(three, own, int(news.get("rank", 0)))


# --- The Monday tier move -----------------------------------------------------------

## A finished week waiting for its tier move: its place in its group, then
## LeaderboardStore moves the tier. Stays waiting when offline.
func settle_pending() -> bool:
	if store == null or not store.has_pending_settle():
		return false
	var pending := store.get_pending_settle()
	var earned := int(pending["earned"])
	var rank := 0
	if earned > 0:
		var group := String(pending["group"])
		if group.is_empty():
			# Points but never online that week: no place to read; the tier stays.
			var tier := Tiers.valid(int(pending["from"]))
			rank = clampi(Tiers.UP[tier] + 1, 1, Tiers.STAY[tier])
		else:
			var above := await client.count("weeks/%d" % int(pending["week"]), FirebaseClient.query("scores", "points", 0, {"group": group}, earned))
			if above < 0:
				return false
			rank = above + 1
	store.finish_settle(rank)
	return true


# --- Boards -------------------------------------------------------------------------

func _fetch(serial: int, scope: String, period: String, me: Dictionary) -> void:
	# A board seen before shows at once, even when it is old; the fresh one
	# follows only if it differs.
	var kept: Variant = _cache.get(_cache_key(scope, period, me))
	var shown := ""
	if kept is Dictionary and not _is_fresh(kept):
		var old := _with_me(kept["board"], me)
		shown = JSON.stringify(old)
		loaded.emit(old)
	var board: Variant = await build_online(scope, period, me)
	if serial != _serial:
		return
	if board == null:
		if shown.is_empty():
			failed.emit()
	elif JSON.stringify(board) != shown:
		loaded.emit(board)


## The board from Firestore, or null when it could not be read.
func build_online(scope: String, period: String, me: Dictionary) -> Variant:
	var week := LeaderboardWeek.index_of(LeaderboardWeek.now())
	if (period == WEEK or scope == TIER) and store != null and store.joined:
		if scope == TIER and store.group_of(week).is_empty():
			# The group board needs the group, which the first upload gives.
			await upload(me)
		else:
			# The player's own row is drawn from their fresh data, so the
			# board need not wait for the upload.
			upload(me)
	var cache_key := _cache_key(scope, period, me)
	var kept: Variant = _cache.get(cache_key)
	if kept is Dictionary and _is_fresh(kept):
		return _with_me(kept["board"], me)
	if not await client.ensure_signed_in():
		return null
	var all_time := period == ALL_TIME
	var parent := "" if all_time else "weeks/%d" % (week - 1 if period == LAST_WEEK else week)
	var collection := "players" if all_time else "scores"
	var order := "all_points" if all_time else "points"
	var equal := {}
	if scope == COUNTRY:
		equal["country"] = String(me.get("country", ""))
	elif scope == TIER:
		var group := store.group_of(week) if store != null else ""
		if group.is_empty():
			return _alone(scope, period, me)
		equal["group"] = group
	var mine := int(me.get("all_points" if all_time else "points", 0))
	# The rows, the total and the player's place are asked for together.
	var asked := {"found": client.run_query.bind(parent, FirebaseClient.query(collection, order, SHOWN, equal)),
		"total": client.count.bind(parent, FirebaseClient.query(collection, order, 0, equal))}
	if mine > 0:
		asked["above"] = client.count.bind(parent, FirebaseClient.query(collection, order, 0, equal, mine))
	var answers := await _all(asked)
	var found: Variant = answers["found"]
	if found == null:
		return null
	var total := int(answers["total"])
	var rank := 0
	if mine > 0:
		var above := int(answers["above"])
		if above < 0:
			return null
		rank = above + 1
	var board := assemble(scope, period, me, found, maxi(total, 1), rank, client.uid, order)
	if scope == TIER:
		group_rank = rank
	_cache[cache_key] = {"at": LeaderboardWeek.now(), "board": board}
	return board


## Runs every call in [param asked] (name: awaitable Callable) at the same
## time and gives their answers by name.
func _all(asked: Dictionary) -> Dictionary:
	var answers := {}
	var left := [asked.size()]
	for key: String in asked:
		var run := func() -> void:
			answers[key] = await (asked[key] as Callable).call()
			left[0] -= 1
		run.call()
	while left[0] > 0:
		await client.get_tree().process_frame
	return answers


## The board from what Firestore found: the player's own row is always
## their fresh data, at their place.
static func assemble(scope: String, period: String, me: Dictionary, found: Array, total: int, rank: int, uid: String, order: String = "points") -> Dictionary:
	var players: Array[Dictionary] = []
	for row: Dictionary in found:
		if String(row["id"]) == uid:
			continue
		var player: Dictionary = (row["data"] as Dictionary).duplicate()
		player["id"] = row["id"]
		player["points"] = int(player.get(order, 0))
		player["move"] = 0
		players.append(player)
	if rank > 0 and rank <= SHOWN:
		var own := me.duplicate()
		own["me"] = true
		own["move"] = 0
		players.insert(mini(rank - 1, players.size()), own)
	players.resize(mini(players.size(), SHOWN))
	for index: int in players.size():
		players[index]["rank"] = index + 1
	total = maxi(total, rank)
	var board := {"tier": Tiers.valid(int(me.get("tier", Tiers.BRONZE))), "scope": scope, "period": period, "country": String(me.get("country", "")), "total": total, "players": players, "rank": rank, "percent": clampi(ceili(rank * 100.0 / total), 1, 100) if rank > 0 else 100, "next_rank": 0, "next_points": 0, "online": true}
	var mine := int(me.get("points", 0))
	if rank != 1 and not players.is_empty():
		# A goal within reach: the player just above, or the top 100's last.
		var goal_index := (rank - 2) if rank > 1 and rank - 2 < players.size() else players.size() - 1
		var goal: Dictionary = players[goal_index]
		if not goal.get("me", false):
			board["next_rank"] = int(goal["rank"])
			board["next_points"] = maxi(int(goal["points"]) - mine + 1, 1)
	return board


## A board of one (the tier group before the player's first score).
func _alone(scope: String, period: String, me: Dictionary) -> Dictionary:
	return assemble(scope, period, me, [], 1, 1 if int(me.get("points", 0)) > 0 else 0, client.uid)


## A kept board with the player's fresh row (their points may have moved).
func _with_me(board: Dictionary, me: Dictionary) -> Dictionary:
	var fresh := board.duplicate(true)
	for index: int in (fresh["players"] as Array).size():
		var player: Dictionary = fresh["players"][index]
		if player.get("me", false):
			var own := me.duplicate()
			own["me"] = true
			own["move"] = 0
			own["rank"] = player["rank"]
			fresh["players"][index] = own
	return fresh
