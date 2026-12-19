class_name ShopStore
extends RefCounted
## The Shop's offline state, saved in user://shop.cfg: what the player owns,
## the day the Free Daily Gift was last claimed and when the Starter Bundle's
## month began. Hints and Streak Freezes bought here go straight into
## HintStore and DailyStore.
##
## Payment is not connected yet: while [member test_purchases] is true a
## purchase completes at once with no charge, so the Shop can be tried out.
## Google Play / App Store billing replaces [method buy]'s payment step later.

signal changed

const DEFAULT_PATH := "user://shop.cfg"
const SECTION := "shop"
const FORMAT_VERSION := 1
## The Starter Bundle is offered for this long after the Shop first opens.
const STARTER_SECONDS := 30 * 24 * 3600
const GIFT_HINTS := 1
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

## Every product. "price" is the US placeholder shown until the store gives
## local prices. "once": bought one time (owned for good). "hints" /
## "freezes": what a purchase adds. "items": what it unlocks.
const PRODUCTS: Dictionary[String, Dictionary] = {
	HINTS_5: {"name": "5 Hints", "price": "$0.99", "hints": 5},
	HINTS_20: {"name": "20 Hints", "price": "$2.99", "hints": 20},
	HINTS_100: {"name": "100 Hints", "price": "$9.99", "hints": 100},
	FREEZE_1: {"name": "1 Streak Freeze", "price": "$0.99", "freezes": 1},
	FREEZE_3: {"name": "3 Streak Freezes", "price": "$1.99", "freezes": 3},
	REMOVE_ADS: {"name": "Remove Ads", "price": "$3.99", "once": true, "items": [REMOVE_ADS]},
	STARTER: {"name": "Welcome pack", "price": "$4.99", "worth": "$7.97", "once": true, "hints": 20, "freezes": 1, "items": [REMOVE_ADS]},
	ROYAL_SET: {"name": "The Royal Set", "price": "$21.99", "worth": "$23.98", "once": true, "items": [SOVEREIGN_CROWN, ROYAL_PLATE]},
	SOVEREIGN_CROWN: {"name": "Sovereign Crown", "price": "$19.99", "once": true, "items": [SOVEREIGN_CROWN]},
	THEME_EMBER: {"name": "Ember Forge", "price": "$1.99", "once": true, "items": [THEME_EMBER]},
	THEME_MOONLIT: {"name": "Moonlit", "price": "$1.99", "once": true, "items": [THEME_MOONLIT]},
	THEME_CORAL: {"name": "Coral Reef", "price": "$1.99", "once": true, "items": [THEME_CORAL]},
	THEME_BLACK: {"name": "Astralite Cosmic", "price": "$1.99", "once": true, "items": [THEME_BLACK]},
	CHAIN_BUTTERFLY: {"name": "Butterfly Court", "price": "$2.99", "once": true, "items": [CHAIN_BUTTERFLY]},
	CHAIN_PHOENIX: {"name": "Phoenix Flight", "price": "$2.99", "once": true, "items": [CHAIN_PHOENIX]},
}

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
var _gift_day: String = ""
var _starter_start: int = 0


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


func load_shop() -> void:
	_owned.clear()
	_bought.clear()
	_gift_day = ""
	_starter_start = 0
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
	var gift: Variant = file.get_value(SECTION, "gift_day", "")
	_gift_day = gift if gift is String else ""
	var start: Variant = file.get_value(SECTION, "starter_start", 0)
	_starter_start = maxi(start, 0) if start is int else 0


func save_shop() -> bool:
	var file := ConfigFile.new()
	file.set_value(SECTION, "version", FORMAT_VERSION)
	file.set_value(SECTION, "owned", _owned.keys())
	file.set_value(SECTION, "bought", _bought.keys())
	file.set_value(SECTION, "gift_day", _gift_day)
	file.set_value(SECTION, "starter_start", _starter_start)
	var result := file.save(path)
	if result != OK:
		push_warning("ShopStore: could not save %s (%s)." % [path, error_string(result)])
	return result == OK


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
const ROYAL_UPGRADE_PRICE := "$3.99"


## The price shown for [param product] (the Royal Set drops once the
## Sovereign Crown is owned).
func price_of(product: String) -> String:
	if product == ROYAL_SET and holds(SOVEREIGN_CROWN):
		return ROYAL_UPGRADE_PRICE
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
func can_buy(product: String, freezes_held: int = 0) -> bool:
	if not PRODUCTS.has(product):
		return false
	var info: Dictionary = PRODUCTS[product]
	if info.get("once", false) and bought(product):
		return false
	# Nothing left to unlock (e.g. Remove Ads that came in the Welcome pack).
	if product != STARTER and owns_all(product):
		return false
	if product.begins_with("freeze_"):
		return freezes_held + int(info["freezes"]) <= DailyStore.MAX_FREEZES
	return true


## Buys [param product] and hands out what it holds. Returns the grant
## ({product, hints, freezes, items}), or {} when it cannot be bought.
func buy(product: String, hints: HintStore, daily: DailyStore) -> Dictionary:
	var held := daily.freezes() if daily != null else 0
	if not can_buy(product, held) or not test_purchases:
		return {}
	var info: Dictionary = PRODUCTS[product]
	var grant := {"product": product, "hints": int(info.get("hints", 0)), "freezes": 0, "items": []}
	if grant["hints"] > 0 and hints != null:
		hints.add_hints(grant["hints"])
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
	return grant


# --- Free Daily Gift ---------------------------------------------------------

func gift_ready(today: String) -> bool:
	return _gift_day != today


## Claims today's gift into [param hints]; false if it was already claimed.
func claim_gift(today: String, hints: HintStore) -> bool:
	if not gift_ready(today):
		return false
	_gift_day = today
	if hints != null:
		hints.add_hints(GIFT_HINTS)
	save_shop()
	changed.emit()
	return true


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
	_gift_day = ""
	_starter_start = 0
	save_shop()
