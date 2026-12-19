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


func test_daily_gift_once_a_day() -> void:
	var stores := _stores("shop_gift")
	var shop: ShopStore = stores[0]
	var hints: HintStore = stores[1]
	var start := hints.get_hints()
	check(shop.gift_ready("2026-12-14"), "a gift waits on a new day")
	check(shop.claim_gift("2026-12-14", hints), "claimed")
	check_eq(hints.get_hints(), start + ShopStore.GIFT_HINTS, "one free hint")
	check(not shop.claim_gift("2026-12-14", hints), "only once a day")
	check(shop.gift_ready("2026-12-15"), "a new gift tomorrow")
	var again := ShopStore.new(shop.path)
	again.load_shop()
	check(not again.gift_ready("2026-12-14"), "the claim is saved")
	_cleanup("shop_gift")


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
	check_eq(shop.price_of(ShopStore.ROYAL_SET), "$21.99", "the Royal Set's full price")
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
