class_name ShopStore
extends RefCounted
## The Shop's offline state, saved in user://shop.cfg: what the player owns,
## their coins and diamonds, the 7-day check-in and when the Starter Bundle's
## month began. Hints and Streak Freezes bought here go straight into
## HintStore and DailyStore.
##
## Payment is not connected yet: while [member test_purchases] is true a
## purchase completes at once with no charge, so the Shop can be tried out.
## Google Play / App Store billing replaces [method buy]'s payment step later.

signal changed
## Items just bought (or granted): [param items] as in PRODUCTS' "items".
signal items_granted(items: Array)

const DEFAULT_PATH := "user://shop.cfg"
const SECTION := "shop"
const FORMAT_VERSION := 1
## The Starter Bundle is offered for this long after the Shop first opens.
const STARTER_SECONDS := 30 * 24 * 3600
## Diamonds every new player starts with.
## Coins for a level's first clear, by stars (1, 2, 3).
const LEVEL_COINS: Array[int] = [5, 10, 15]
## Coins for solving the day's Daily (once a day).
const DAILY_COINS := 15
## Daily streak milestones: days -> coins.
const STREAK_COINS := {7: 30, 30: 100, 100: 400}
## Out of moves: one more move for this many coins.
const MOVE_COINS := 200
const WELCOME_DIAMONDS := 10
## The 7-day check-in: coins for days 1-6, diamonds on day 7. Missing a day
## starts again at day 1.
const CHECKIN_COINS: Array[int] = [20, 30, 50, 70, 80, 100, 0]
const CHECKIN_DIAMONDS: Array[int] = [0, 0, 0, 0, 0, 0, 10]
## An achievement: coins by its medal (bronze, silver, gold), and diamonds.
const ACHIEVEMENT_COINS: Array[int] = [10, 20, 40]
const ACHIEVEMENT_DIAMONDS := 2
## Diamonds for a week finished in the top 10 of a tier's group of 100, by
## tier: Bronze to Amethyst the same for every top-10 place; Diamond and
## Legend by place (1st, 2nd...), nothing past the list.
const TIER_DIAMONDS: Array[Array] = [[3], [5], [8], [10], [30, 20, 10], [50, 30, 25, 10, 10, 10, 10, 10, 10, 10]]
## A free Sovereign Crown for a Daily streak this long.
const CROWN_STREAK := 100

const HINTS_5 := "hints_5"
const HINTS_20 := "hints_20"
const HINTS_100 := "hints_100"
const FREEZE_1 := "freeze_1"
const FREEZE_3 := "freeze_3"
const REMOVE_ADS := "remove_ads"
const STARTER := "starter_bundle"
const ROYAL_SET := "royal_set"
const SOVEREIGN_CROWN := "sovereign_crown"
## No longer sold; kept so earlier
## owners keep it.
const THEME_SOVEREIGN := "theme_sovereign"
const ROYAL_PLATE := "royal_plate"
const THEME_EMBER := "theme_ember_forge"
const THEME_MOONLIT := "theme_moonlit"
const THEME_CORAL := "theme_coral_reef"
const THEME_BLACK := "theme_black"
const CHAIN_BUTTERFLY := "chain_butterfly_court"
const CHAIN_PHOENIX := "chain_phoenix_flight"
## Paid with coins only.
const HINT_COIN := "hint_coins"
const FREEZE_COIN := "freeze_coins"
const COINS_600 := "coins_600"
const COINS_1300 := "coins_1300"
const COINS_2800 := "coins_2800"
const COINS_6000 := "coins_6000"
const COINS_12000 := "coins_12000"
const GEMS_12 := "diamonds_12"
const GEMS_40 := "diamonds_40"
const GEMS_85 := "diamonds_85"
const GEMS_225 := "diamonds_225"

## How a product is paid for.
const MONEY := "money"
const COINS := "coins"
const DIAMONDS := "diamonds"

## Every product. "price" is the US placeholder shown until the store gives
## local prices (no "price": not sold for money). "coin_cost" /
## "diamond_cost": its price in coins or diamonds. "once": bought one time
## (owned for good). "hints" / "freezes" / "coins" / "diamonds": what a
## purchase adds. "items": what it unlocks.
const PRODUCTS: Dictionary[String, Dictionary] = {
	HINTS_5: {"name": "5 Hints", "price": "$0.99", "hints": 5},
	HINTS_20: {"name": "20 Hints", "price": "$2.99", "hints": 20},
	HINTS_100: {"name": "100 Hints", "price": "$9.99", "hints": 100},
	FREEZE_1: {"name": "1 Streak Freeze", "price": "$0.99", "freezes": 1},
	FREEZE_3: {"name": "3 Streak Freezes", "price": "$1.99", "freezes": 3},
	REMOVE_ADS: {"name": "Remove Ads", "price": "$3.99", "once": true, "items": [REMOVE_ADS]},
	STARTER: {"name": "Welcome pack", "price": "$4.99", "worth": "$7.97", "once": true, "hints": 20, "freezes": 1, "items": [REMOVE_ADS]},
	ROYAL_SET: {"name": "The Royal Set", "price": "$15.99", "worth": "$17.98", "once": true, "items": [SOVEREIGN_CROWN, ROYAL_PLATE]},
	SOVEREIGN_CROWN: {"name": "Sovereign Crown", "price": "$14.99", "once": true, "items": [SOVEREIGN_CROWN]},
	ROYAL_PLATE: {"name": "Royal Name Plate", "price": "$2.99", "once": true, "items": [ROYAL_PLATE]},
	THEME_EMBER: {"name": "Ember Forge", "price": "$5.99", "diamond_cost": 180, "once": true, "items": [THEME_EMBER]},
	THEME_MOONLIT: {"name": "Moonlit", "price": "$3.99", "coin_cost": 3500, "once": true, "items": [THEME_MOONLIT]},
	THEME_CORAL: {"name": "Coral Reef", "price": "$3.99", "coin_cost": 3500, "once": true, "items": [THEME_CORAL]},
	THEME_BLACK: {"name": "Astralite Cosmic", "price": "$5.99", "diamond_cost": 180, "once": true, "items": [THEME_BLACK]},
	CHAIN_BUTTERFLY: {"name": "Butterfly Court", "price": "$3.99", "diamond_cost": 70, "once": true, "items": [CHAIN_BUTTERFLY]},
	CHAIN_PHOENIX: {"name": "Phoenix Flight", "price": "$3.99", "diamond_cost": 70, "once": true, "items": [CHAIN_PHOENIX]},
	HINT_COIN: {"name": "1 Hint", "coin_cost": 100, "hints": 1},
	FREEZE_COIN: {"name": "1 Streak Freeze", "coin_cost": 400, "freezes": 1},
	COINS_600: {"name": "600 Coins", "price": "$0.99", "coins": 600},
	COINS_1300: {"name": "1,300 Coins", "price": "$1.99", "coins": 1300},
	COINS_2800: {"name": "2,800 Coins", "price": "$3.99", "coins": 2800},
	COINS_6000: {"name": "6,000 Coins", "price": "$7.99", "coins": 6000},
	COINS_12000: {"name": "12,000 Coins", "price": "$14.99", "coins": 12000},
	GEMS_12: {"name": "12 Diamonds", "price": "$0.99", "diamonds": 12},
	GEMS_40: {"name": "40 Diamonds", "price": "$2.99", "diamonds": 40},
	GEMS_85: {"name": "85 Diamonds", "price": "$5.99", "diamonds": 85},
	GEMS_225: {"name": "225 Diamonds", "price": "$14.99", "diamonds": 225},
}

## The diamond packs, smallest first (for "get more").
const GEM_PACKS: Array[String] = [GEMS_12, GEMS_40, GEMS_85, GEMS_225]
const COIN_PACKS: Array[String] = [COINS_600, COINS_1300, COINS_2800, COINS_6000, COINS_12000]

## For testing only: purchases complete at once, free. Set false (and
## connect store billing) for anything players get.
static var test_purchases := true
## The tester's build (BuildKind) owns every theme, chain skin, frame and
## plate of the Shop. Hints, freezes and Remove Ads are still bought.
static var unlock_all := BuildKind.is_unlocked()
## The running game's Shop (set by Main): the catalogs ask it what is owned.
static var current: ShopStore

## The Daily streaks, for the free Sovereign Crown (set by Main).
var daily: DailyStore

var path: String
var _owned: Dictionary[String, bool] = {}
var _bought: Dictionary[String, bool] = {}
var _starter_start: int = 0
var _coins := 0
var _diamonds := WELCOME_DIAMONDS
## Check-in days claimed in the current run (0-7) and the last day claimed.
var _check_count := 0
var _check_day: String = ""


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


func load_shop() -> void:
	_owned.clear()
	_bought.clear()
	_starter_start = 0
	_coins = 0
	_diamonds = WELCOME_DIAMONDS
	_check_count = 0
	_check_day = ""
	if not FileAccess.file_exists(path):
		return
	var file := ConfigFile.new()
	if file.load(path) != OK:
		push_warning("ShopStore: could not read %s; starting fresh." % path)
		return
	for key: String in ["owned", "bought"]:
		var list: Variant = file.get_value(SECTION, key, [])
		if list is Array:
			for id: Variant in list:
				if id is String:
					(_owned if key == "owned" else _bought)[id] = true
	_coins = _count(file.get_value(SECTION, "coins", 0))
	_diamonds = _count(file.get_value(SECTION, "diamonds", WELCOME_DIAMONDS))
	_check_count = clampi(_count(file.get_value(SECTION, "check_count", 0)), 0, 7)
	var day: Variant = file.get_value(SECTION, "check_day", "")
	_check_day = day if day is String else ""
	var start: Variant = file.get_value(SECTION, "starter_start", 0)
	_starter_start = maxi(start, 0) if start is int else 0


func save_shop() -> bool:
	var file := ConfigFile.new()
	file.set_value(SECTION, "version", FORMAT_VERSION)
	file.set_value(SECTION, "owned", _owned.keys())
	file.set_value(SECTION, "bought", _bought.keys())
	file.set_value(SECTION, "coins", _coins)
	file.set_value(SECTION, "diamonds", _diamonds)
	file.set_value(SECTION, "check_count", _check_count)
	file.set_value(SECTION, "check_day", _check_day)
	file.set_value(SECTION, "starter_start", _starter_start)
	var result := file.save(path)
	if result != OK:
		push_warning("ShopStore: could not save %s (%s)." % [path, error_string(result)])
	return result == OK


static func _count(value: Variant) -> int:
	return maxi(value, 0) if value is int else 0


func coins() -> int:
	return _coins


func diamonds() -> int:
	return _diamonds


## Adds earned coins (levels, the Daily, chests...).
## Coins for a level cleared for the first time with [param stars].
static func level_coins(stars: int) -> int:
	return LEVEL_COINS[clampi(stars, 1, LEVEL_COINS.size()) - 1]


## Coins for the day's first Daily solve that brings the streak to
## [param streak] (the milestone bonus on 7, 30 and 100 days).
static func daily_coins(streak: int) -> int:
	return DAILY_COINS + int(STREAK_COINS.get(streak, 0))


## Coins for an achievement of [param medal] (1 bronze, 2 silver, 3 gold).
static func achievement_coins(medal: int) -> int:
	return ACHIEVEMENT_COINS[clampi(medal, 1, ACHIEVEMENT_COINS.size()) - 1]


## Diamonds for finishing a week at [param rank] of the group in [param tier].
static func tier_diamonds(tier: int, rank: int) -> int:
	if rank < 1 or rank > 10:
		return 0
	var prizes: Array = TIER_DIAMONDS[Tiers.valid(tier)]
	if prizes.size() == 1:
		return int(prizes[0])
	return int(prizes[rank - 1]) if rank <= prizes.size() else 0


## Spends [param amount] coins (e.g. one more move); false if too few.
## [param item]: what they pay for (Analytics).
func spend_coins(amount: int, item: String = "") -> bool:
	if amount <= 0 or _coins < amount:
		return false
	_coins -= amount
	save_shop()
	changed.emit()
	Analytics.event("spend_virtual_currency", {"virtual_currency_name": COINS, "value": amount, "item_name": item})
	return true


## [param source]: where they come from (level, daily, achievement...), for
## Analytics.
func add_coins(amount: int, source: String = "") -> void:
	if amount <= 0:
		return
	_coins += amount
	save_shop()
	changed.emit()
	Analytics.event("earn_virtual_currency", {"virtual_currency_name": COINS, "value": amount, "source": source})


func add_diamonds(amount: int, source: String = "") -> void:
	if amount <= 0:
		return
	_diamonds += amount
	save_shop()
	changed.emit()
	Analytics.event("earn_virtual_currency", {"virtual_currency_name": DIAMONDS, "value": amount, "source": source})


## What [param product] costs in [param currency] (COINS or DIAMONDS); 0
## when it is not sold that way.
static func cost_of(product: String, currency: String) -> int:
	var info: Dictionary = PRODUCTS.get(product, {})
	match currency:
		COINS:
			return int(info.get("coin_cost", 0))
		DIAMONDS:
			return int(info.get("diamond_cost", 0))
	return 0


## How many more coins or diamonds [param product] needs (0: enough).
func short_of(product: String, currency: String) -> int:
	var have := _coins if currency == COINS else _diamonds
	return maxi(cost_of(product, currency) - have, 0)


## The smallest diamond pack that covers [param missing] diamonds.
static func pack_for(missing: int) -> String:
	for pack: String in GEM_PACKS:
		if int(PRODUCTS[pack]["diamonds"]) >= missing:
			return pack
	return GEM_PACKS[-1]


## True when [param item] (a product id or an item a bundle unlocks) is owned.
func owns(item: String) -> bool:
	return _owned.has(item) or (unlock_all and item != REMOVE_ADS and item != STARTER)


## True when the player has [param item]: owned here, or the Sovereign Crown
## earned with a long Daily streak.
func holds(item: String) -> bool:
	if item == SOVEREIGN_CROWN:
		return owns_crown(daily.best_streak() if daily != null else 0)
	return owns(item)


## [method holds] on the running game's Shop (false without one).
static func player_has(item: String) -> bool:
	return current != null and current.holds(item)


## True when the one-time product [param product] was already bought.
func bought(product: String) -> bool:
	return _bought.has(product)


## True when the Sovereign Crown is the player's and the Royal Name Plate is
## not: the Royal Set then sells just the plate.
func only_plate_left() -> bool:
	return holds(SOVEREIGN_CROWN) and not owns(ROYAL_PLATE)


## The Royal Set's price for a player who already owns the Sovereign Crown.
const ROYAL_UPGRADE_PRICE := "$2.99"


## The price shown for [param product] (the Royal Set drops once the
## Sovereign Crown is owned).
func price_of(product: String) -> String:
	if product == ROYAL_SET and holds(SOVEREIGN_CROWN):
		return ROYAL_UPGRADE_PRICE
	if product == ROYAL_SET and owns(ROYAL_PLATE):
		return PRODUCTS[SOVEREIGN_CROWN]["price"]
	return PRODUCTS.get(product, {}).get("price", "")


## True when everything [param product] unlocks is owned already.
func owns_all(product: String) -> bool:
	var items: Array = PRODUCTS.get(product, {}).get("items", [])
	if items.is_empty():
		return false
	for item: String in items:
		if not owns(item):
			return false
	return true


func ads_removed() -> bool:
	return owns(REMOVE_ADS)


## True when the Sovereign Crown is the player's: bought, in the Royal Set,
## or earned with a CROWN_STREAK-day Daily streak.
func owns_crown(best_streak: int) -> bool:
	return owns(SOVEREIGN_CROWN) or best_streak >= CROWN_STREAK


## True when [param product] can be bought now: a one-time product not yet
## bought, and Streak Freezes only when they fit under the most held.
## Paid in coins or diamonds ([param currency]), the balance is not checked
## here: see [method short_of].
func can_buy(product: String, freezes_held: int = 0, currency: String = MONEY) -> bool:
	if not PRODUCTS.has(product):
		return false
	var info: Dictionary = PRODUCTS[product]
	if currency == MONEY and not info.has("price"):
		return false
	if currency != MONEY and cost_of(product, currency) <= 0:
		return false
	if info.get("once", false) and bought(product):
		return false
	# Nothing left to unlock (e.g. Remove Ads that came in the Welcome pack).
	if product != STARTER and owns_all(product):
		return false
	if int(info.get("freezes", 0)) > 0 and product != STARTER:
		return freezes_held + int(info["freezes"]) <= DailyStore.MAX_FREEZES
	return true


## Buys [param product] (with money, or with coins or diamonds:
## [param currency]) and hands out what it holds. Returns the grant
## ({product, hints, freezes, coins, diamonds, items}), or {} when it cannot
## be bought.
func buy(product: String, hints: HintStore, daily: DailyStore, currency: String = MONEY) -> Dictionary:
	var held := daily.freezes() if daily != null else 0
	if not can_buy(product, held, currency):
		return {}
	if currency == MONEY and not test_purchases:
		return {}
	if currency != MONEY and short_of(product, currency) > 0:
		return {}
	match currency:
		COINS:
			_coins -= cost_of(product, COINS)
		DIAMONDS:
			_diamonds -= cost_of(product, DIAMONDS)
	var info: Dictionary = PRODUCTS[product]
	var grant := {"product": product, "hints": int(info.get("hints", 0)), "freezes": 0, "coins": int(info.get("coins", 0)), "diamonds": int(info.get("diamonds", 0)), "items": []}
	_coins += grant["coins"]
	_diamonds += grant["diamonds"]
	if grant["hints"] > 0 and hints != null:
		hints.add_hints(grant["hints"], "shop")
	for _i: int in int(info.get("freezes", 0)):
		if daily != null and daily.add_freeze():
			grant["freezes"] += 1
	for item: String in info.get("items", []):
		_owned[item] = true
		grant["items"].append(item)
	if info.get("once", false):
		_bought[product] = true
	save_shop()
	changed.emit()
	for kind: String in [COINS, DIAMONDS]:
		if int(grant[kind]) > 0:
			Analytics.event("earn_virtual_currency", {"virtual_currency_name": kind, "value": int(grant[kind]), "source": "shop"})
	if currency == MONEY:
		var price := String(info.get("price", "$0")).trim_prefix("$").to_float()
		Analytics.event("purchase", {"item_id": product, "currency": "USD", "value": price, "test": test_purchases})
	else:
		Analytics.event("spend_virtual_currency", {"virtual_currency_name": currency, "value": cost_of(product, currency), "item_name": product})
	if not grant["items"].is_empty():
		items_granted.emit(grant["items"])
	return grant


# --- 7-day check-in ----------------------------------------------------------

## The check-in day (1-7) shown on [param today]: today's, claimed or not.
func checkin_day(today: String) -> int:
	if _check_day == today:
		return maxi(_check_count, 1)
	if _check_count < 7 and DailyDate.is_valid(_check_day) and DailyDate.add_days(_check_day, 1) == today:
		return _check_count + 1
	return 1


## True while today's check-in waits to be collected.
func gift_ready(today: String) -> bool:
	return _check_day != today


## What day [param day]'s check-in gives: {coins, diamonds}.
static func checkin_reward(day: int) -> Dictionary:
	var index := clampi(day, 1, 7) - 1
	return {"coins": CHECKIN_COINS[index], "diamonds": CHECKIN_DIAMONDS[index]}


## Collects today's check-in. Returns {day, coins, diamonds}, or {} when it
## was already collected.
func claim_checkin(today: String) -> Dictionary:
	if not gift_ready(today):
		return {}
	var day := checkin_day(today)
	var reward := checkin_reward(day)
	_check_count = day
	_check_day = today
	_coins += int(reward["coins"])
	_diamonds += int(reward["diamonds"])
	save_shop()
	changed.emit()
	reward["day"] = day
	Analytics.event("checkin_claim", {"day": day, "coins": int(reward["coins"]), "diamonds": int(reward["diamonds"])})
	for kind: String in [COINS, DIAMONDS]:
		if int(reward[kind]) > 0:
			Analytics.event("earn_virtual_currency", {"virtual_currency_name": kind, "value": int(reward[kind]), "source": "checkin"})
	return reward


# --- Starter Bundle ----------------------------------------------------------

## Starts the Starter Bundle's month the first time the Shop opens.
func start_starter(now: int) -> void:
	if _starter_start == 0:
		_starter_start = now
		save_shop()


## Seconds left to buy the Starter Bundle; 0 once it is gone (bought, or
## its month is over).
func starter_seconds_left(now: int) -> int:
	if bought(STARTER) or _starter_start == 0:
		return 0
	return maxi(_starter_start + STARTER_SECONDS - now, 0)


## Restores one-time purchases from the store. Offline (no billing yet)
## everything bought is already here, so this reports how many there are.
func restore() -> int:
	return _bought.size()


func reset() -> void:
	_owned.clear()
	_bought.clear()
	_starter_start = 0
	_coins = 0
	_diamonds = WELCOME_DIAMONDS
	_check_count = 0
	_check_day = ""
	save_shop()
