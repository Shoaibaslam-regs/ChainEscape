extends TestSuite
## The Shop's store: gift, purchases, one-time items, freezes, Starter week.


func _stores(name: String) -> Array:
	var shop := ShopStore.new(temp_save_path(name))
	shop.reset()
	var hints := HintStore.new(temp_save_path(name + "_hints"))
	hints.reset()
	var daily := DailyStore.new(temp_save_path(name + "_daily"))
	daily.reset()
	return [shop, hints, daily]


func _cleanup(name: String) -> void:
	for suffix: String in ["", "_hints", "_daily"]:
		remove_file(temp_save_path(name + suffix))


func test_checkin_week_and_restart() -> void:
	var stores := _stores("shop_checkin")
	var shop: ShopStore = stores[0]
	check_eq(shop.coins(), 0, "no coins at first")
	check_eq(shop.diamonds(), ShopStore.WELCOME_DIAMONDS, "10 welcome diamonds")
	check(shop.gift_ready("2026-12-14"), "a check-in waits")
	check_eq(shop.checkin_day("2026-12-14"), 1, "day 1")
	var got := shop.claim_checkin("2026-12-14")
	check_eq(got["coins"], 20, "20 coins on day 1")
	check(shop.claim_checkin("2026-12-14").is_empty() and not shop.gift_ready("2026-12-14"), "once a day")
	var day := "2026-12-14"
	for next: int in range(2, 8):
		day = DailyDate.add_days(day, 1)
		check_eq(shop.checkin_day(day), next, "day %d follows" % next)
		shop.claim_checkin(day)
	check_eq(shop.coins(), 350, "a week is 350 coins")
	check_eq(shop.diamonds(), ShopStore.WELCOME_DIAMONDS + 10, "and 10 diamonds on day 7")
	check_eq(shop.checkin_day(DailyDate.add_days(day, 1)), 1, "a full week starts again")
	check_eq(shop.checkin_day(DailyDate.add_days(day, 2)), 1, "missing a day starts again")
	var again := ShopStore.new(shop.path)
	again.load_shop()
	check(again.coins() == 350 and not again.gift_ready(day) and again.checkin_day(day) == 7, "the week is saved")
	_cleanup("shop_checkin")


func test_coins_and_diamonds_buy_items() -> void:
	var stores := _stores("shop_wallet")
	var shop: ShopStore = stores[0]
	var hints: HintStore = stores[1]
	var daily: DailyStore = stores[2]
	check(shop.buy(ShopStore.HINT_COIN, hints, daily, ShopStore.COINS).is_empty(), "no coins, no hint")
	check(not shop.can_buy(ShopStore.HINT_COIN), "hints are not sold for money")
	shop.buy(ShopStore.COINS_600, hints, daily)
	check_eq(shop.coins(), 600, "a coin pack adds coins")
	var start := hints.get_hints()
	shop.buy(ShopStore.HINT_COIN, hints, daily, ShopStore.COINS)
	check(hints.get_hints() == start + 1 and shop.coins() == 500, "a hint for 100 coins")
	shop.buy(ShopStore.FREEZE_COIN, hints, daily, ShopStore.COINS)
	check(daily.freezes() == 2 and shop.coins() == 100, "a freeze for 400 coins")
	check_eq(shop.short_of(ShopStore.THEME_MOONLIT, ShopStore.COINS), 3400, "Moonlit needs 3,500 coins (100 held)")
	check_eq(shop.short_of(ShopStore.CHAIN_PHOENIX, ShopStore.DIAMONDS), 60, "Phoenix needs 60 more diamonds")
	check_eq(ShopStore.pack_for(60), ShopStore.GEMS_85, "the smallest pack that covers it")
	check(not shop.can_buy(ShopStore.CHAIN_PHOENIX, 0, ShopStore.COINS), "chains are not sold for coins")
	shop.buy(ShopStore.GEMS_85, hints, daily)
	shop.buy(ShopStore.CHAIN_PHOENIX, hints, daily, ShopStore.DIAMONDS)
	check(shop.owns(ShopStore.CHAIN_PHOENIX) and shop.diamonds() == 25, "Phoenix for 70 diamonds")
	check(not shop.can_buy(ShopStore.CHAIN_PHOENIX) and not shop.can_buy(ShopStore.CHAIN_PHOENIX, 0, ShopStore.DIAMONDS), "owned either way")
	shop.buy(ShopStore.ROYAL_PLATE, hints, daily)
	check(shop.owns(ShopStore.ROYAL_PLATE), "the plate is sold on its own")
	check_eq(shop.price_of(ShopStore.ROYAL_SET), "$14.99", "then the set costs the crown's price")
	var again := ShopStore.new(shop.path)
	again.load_shop()
	check(again.diamonds() == 25 and again.coins() == 100, "the wallet is saved")
	check_eq(ShopScreen._amount(13000), "13,000", "numbers with commas")
	_cleanup("shop_wallet")


func test_purchases_grant_and_one_time_items_stay_owned() -> void:
	var stores := _stores("shop_buy")
	var shop: ShopStore = stores[0]
	var hints: HintStore = stores[1]
	var daily: DailyStore = stores[2]
	var start := hints.get_hints()
	var grant := shop.buy(ShopStore.HINTS_20, hints, daily)
	check_eq(grant["hints"], 20, "20 hints granted")
	check_eq(hints.get_hints(), start + 20, "added to the hints")
	check(shop.can_buy(ShopStore.HINTS_20), "hint packs can be bought again")
	check(not shop.ads_removed(), "ads not removed yet")
	shop.buy(ShopStore.REMOVE_ADS, hints, daily)
	check(shop.ads_removed(), "Remove Ads owned")
	check(not shop.can_buy(ShopStore.REMOVE_ADS), "Remove Ads only once")
	check(shop.buy(ShopStore.REMOVE_ADS, hints, daily).is_empty(), "a second buy does nothing")
	check_eq(shop.price_of(ShopStore.ROYAL_SET), "$15.99", "the Royal Set's full price")
	shop.buy(ShopStore.SOVEREIGN_CROWN, hints, daily)
	check_eq(shop.price_of(ShopStore.ROYAL_SET), ShopStore.ROYAL_UPGRADE_PRICE, "owning the crown drops the set to the plate's price")
	check(shop.can_buy(ShopStore.ROYAL_SET), "the set can still be bought for the rest")
	check(shop.only_plate_left(), "just the plate is left")
	shop.buy(ShopStore.ROYAL_SET, hints, daily)
	check(shop.owns(ShopStore.SOVEREIGN_CROWN) and shop.owns(ShopStore.ROYAL_PLATE), "the Royal Set unlocks the crown and the plate")
	check(not shop.only_plate_left(), "nothing left")
	check(not shop.owns(ShopStore.THEME_EMBER), "Ember Forge is sold on its own")
	check(not shop.owns(ShopStore.THEME_SOVEREIGN), "Sovereign Arrows are no longer in the set")
	check(not shop.can_buy(ShopStore.SOVEREIGN_CROWN), "the crown is already owned")
	var again := ShopStore.new(shop.path)
	again.load_shop()
	check(again.ads_removed() and again.bought(ShopStore.ROYAL_SET), "purchases are saved")
	check(not ShopStore.new("").owns_crown(99) and ShopStore.new("").owns_crown(ShopStore.CROWN_STREAK), "a 100-day streak earns the crown")
	_cleanup("shop_buy")


func test_freezes_fit_under_the_most_held() -> void:
	var stores := _stores("shop_freeze")
	var shop: ShopStore = stores[0]
	var daily: DailyStore = stores[2]
	check_eq(daily.freezes(), DailyStore.STARTING_FREEZES, "one to start")
	check(not shop.can_buy(ShopStore.FREEZE_3, daily.freezes()), "3 more would pass the most held")
	var grant := shop.buy(ShopStore.FREEZE_1, null, daily)
	check_eq(grant["freezes"], 1, "one freeze added")
	check_eq(daily.freezes(), 2, "holding two")
	shop.buy(ShopStore.FREEZE_1, null, daily)
	check_eq(daily.freezes(), DailyStore.MAX_FREEZES, "full")
	check(shop.buy(ShopStore.FREEZE_1, null, daily).is_empty(), "no buying past full")
	_cleanup("shop_freeze")


func test_starter_bundle_lasts_a_month_and_sells_once() -> void:
	var stores := _stores("shop_starter")
	var shop: ShopStore = stores[0]
	var hints: HintStore = stores[1]
	var daily: DailyStore = stores[2]
	check_eq(shop.starter_seconds_left(1000), 0, "not offered before the Shop opens")
	shop.start_starter(1000)
	shop.start_starter(5000)
	check_eq(shop.starter_seconds_left(1000), ShopStore.STARTER_SECONDS, "a full month from the first visit")
	check_eq(ShopStore.STARTER_SECONDS, 30 * 86400, "30 days")
	check_eq(shop.starter_seconds_left(1000 + ShopStore.STARTER_SECONDS), 0, "gone after a month")
	var start := hints.get_hints()
	var grant := shop.buy(ShopStore.STARTER, hints, daily)
	check_eq(hints.get_hints(), start + 20, "20 hints")
	check_eq(grant["freezes"], 1, "a Streak Freeze")
	check(shop.ads_removed(), "ads removed")
	check(not shop.can_buy(ShopStore.REMOVE_ADS), "Remove Ads shows owned")
	check_eq(shop.starter_seconds_left(2000), 0, "bought: no longer offered")
	_cleanup("shop_starter")


func test_tester_build_owns_the_shop_items() -> void:
	check(not ShopStore.unlock_all and not ArrowTheme.unlock_all and not VaultTrack.unlock_all and not FrameCatalog.unlock_all and not AvatarCatalog.unlock_all, "without the tester's tag everything is locked")
	var shop := ShopStore.new("user://test_shop_tester.cfg")
	check(not shop.owns(ShopStore.THEME_EMBER), "a theme is locked at first")
	ShopStore.unlock_all = true
	for item: String in [ShopStore.THEME_EMBER, ShopStore.THEME_BLACK, ShopStore.CHAIN_PHOENIX, ShopStore.SOVEREIGN_CROWN, ShopStore.ROYAL_PLATE]:
		check(shop.owns(item), "the tester owns %s" % item)
	check(not shop.can_buy(ShopStore.ROYAL_SET), "so it is not sold again")
	check(not shop.ads_removed() and shop.can_buy(ShopStore.REMOVE_ADS) and shop.can_buy(ShopStore.STARTER), "Remove Ads can still be tried")
	ShopStore.unlock_all = false


## Free diamonds: 2 for every achievement (and 10 / 20 / 40 coins by its
## medal), and a top-10 week in a tier's group.
func test_achievements_and_top_weeks_pay_diamonds() -> void:
	check_eq([ShopStore.achievement_coins(1), ShopStore.achievement_coins(2), ShopStore.achievement_coins(3)], [10, 20, 40], "coins by medal")
	check_eq(ShopStore.ACHIEVEMENT_DIAMONDS, 2, "2 diamonds each")
	check_eq([ShopStore.tier_diamonds(Tiers.BRONZE, 1), ShopStore.tier_diamonds(Tiers.SILVER, 10), ShopStore.tier_diamonds(Tiers.GOLD, 4), ShopStore.tier_diamonds(Tiers.AMETHYST, 7)], [3, 5, 8, 10], "Bronze to Amethyst: the whole top 10")
	check_eq([ShopStore.tier_diamonds(Tiers.BRONZE, 11), ShopStore.tier_diamonds(Tiers.AMETHYST, 0)], [0, 0], "nothing past 10th or without points")
	check_eq([ShopStore.tier_diamonds(Tiers.DIAMOND, 1), ShopStore.tier_diamonds(Tiers.DIAMOND, 2), ShopStore.tier_diamonds(Tiers.DIAMOND, 3), ShopStore.tier_diamonds(Tiers.DIAMOND, 4)], [30, 20, 10, 0], "Diamond: the top 3")
	check_eq([ShopStore.tier_diamonds(Tiers.LEGEND, 1), ShopStore.tier_diamonds(Tiers.LEGEND, 2), ShopStore.tier_diamonds(Tiers.LEGEND, 3), ShopStore.tier_diamonds(Tiers.LEGEND, 10)], [50, 30, 25, 10], "Legend: 50 / 30 / 25, then 10")
	var tracker := AchievementTracker.new(temp_save_path("prize_achievements"))
	var paid: Array[String] = []
	tracker.on_unlock = func(definition: Dictionary) -> void: paid.append(String(definition["id"]))
	tracker.record_level_cleared(1, 1)
	check(paid.has("first_key"), "an unlock is paid")
	var board := LeaderboardStore.new(temp_save_path("prize_board"))
	var won: Array[int] = []
	board.on_prize = func(diamonds: int) -> void: won.append(diamonds)
	board.join()
	board.tell_tier_news(3, Tiers.LEGEND, Tiers.LEGEND, 2, 900)
	board.tell_tier_news(4, Tiers.GOLD, Tiers.GOLD, 41, 100)
	check_eq(won, [30], "a top-10 week pays once; 41st nothing")


## The rule: buying an item straight is always cheaper than buying the coins
## or diamonds for it, whatever mix of packs is used.
func test_direct_price_beats_buying_the_currency() -> void:
	for id: String in ShopStore.PRODUCTS:
		var info: Dictionary = ShopStore.PRODUCTS[id]
		if not info.has("price"):
			continue
		for pay: Array in [["coin_cost", ShopStore.COIN_PACKS, "coins"], ["diamond_cost", ShopStore.GEM_PACKS, "diamonds"]]:
			var need := int(info.get(pay[0], 0))
			if need <= 0:
				continue
			var direct := _dollars(String(info["price"]))
			var packs := _cheapest_packs(need, pay[1], pay[2])
			check(packs > direct, "%s: $%.2f straight < $%.2f for %d %s" % [info["name"], direct, packs, need, pay[2]])


func _dollars(price: String) -> float:
	return price.trim_prefix("$").to_float()


## The least money that buys at least [param need] of the currency.
func _cheapest_packs(need: int, packs: Array, key: String) -> float:
	var best: Array[float] = []
	best.resize(need + 1)
	best.fill(INF)
	best[0] = 0.0
	for amount: int in range(1, need + 1):
		for pack: String in packs:
			var info: Dictionary = ShopStore.PRODUCTS[pack]
			var before := maxi(amount - int(info[key]), 0)
			best[amount] = minf(best[amount], best[before] + _dollars(String(info["price"])))
	return best[need]


func test_analytics_counts_buys_and_spends() -> void:
	var stores := _stores("shop_analytics")
	var shop: ShopStore = stores[0]
	shop.add_coins(5000, "test")
	check(not shop.buy(ShopStore.THEME_MOONLIT, stores[1], stores[2], ShopStore.COINS).is_empty(), "Moonlit bought with coins")
	var spent: Dictionary = Analytics.last("spend_virtual_currency")["params"]
	check(spent["item_name"] == ShopStore.THEME_MOONLIT and int(spent["value"]) == 3500, "the coin buy is counted (%s)" % [spent])
	check(shop.spend_coins(10, "extra_move"), "spend 10 coins")
	check_eq(Analytics.last("spend_virtual_currency")["params"]["item_name"], "extra_move", "with what for")
	shop.buy(ShopStore.COINS_600, stores[1], stores[2])
	var pack: Dictionary = Analytics.last("earn_virtual_currency")["params"]
	check(pack["source"] == "shop" and int(pack["value"]) == 600, "pack coins are counted as earned from the shop (%s)" % [pack])
	(stores[1] as HintStore).add_hints(2, "vault_chest")
	check_eq(Analytics.last("earn_virtual_currency")["params"]["virtual_currency_name"], "hints", "hints earned are counted too")
	Analytics.event("long", {"text": "x".repeat(300), "list": [1, 2]})
	var long: Dictionary = Analytics.last("long")["params"]
	check(String(long["text"]).length() == Analytics.MAX_TEXT and long["list"] is String, "values are cut to Google's limits")
	_cleanup("shop_analytics")
