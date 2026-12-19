class_name ChainSkin
extends RefCounted
## Chain & lock skins: the Vault's (VaultTrack KIND_SKIN prizes) and the
## Shop's premium ones. Worn on every arrow theme, they replace the theme's
## chain links and padlocks. Two premium styles come with a theme instead
## (see ArrowTheme "chain"): Inferno Energy with Ember Forge, Total Eclipse
## with Black.
##
## A skin is colours plus a link style. The style rides along as one extra
## colour after the chain's three (its "mark"), so everything that already
## passes the chain metal around (ChainLayer, ChainSegment, the breaking
## chain, ArrowView's padlock) carries the skin without new plumbing; Stamp
## reads the mark when it paints a link or a padlock.

const NONE := ""
const METAL := "metal"
const ROPE := "rope"
const CRYSTAL := "crystal"
const ROYAL := "royal"
## Premium styles: drawn and broken by PremiumChain.
const BUTTERFLY := "butterfly"
const PHOENIX := "phoenix"
const ECLIPSE := "eclipse"
const INFERNO := "inferno"
## Each style's mark (alpha 0: never drawn; red channel tells them apart).
const MARKS: Dictionary[String, Color] = {
	ROPE: Color(0.1, 0.0, 0.0, 0.0),
	CRYSTAL: Color(0.2, 0.0, 0.0, 0.0),
	ROYAL: Color(0.3, 0.0, 0.0, 0.0),
	BUTTERFLY: Color(0.4, 0.0, 0.0, 0.0),
	PHOENIX: Color(0.5, 0.0, 0.0, 0.0),
	ECLIPSE: Color(0.6, 0.0, 0.0, 0.0),
	INFERNO: Color(0.7, 0.0, 0.0, 0.0),
}

## id: [name, chain [base, lit, shaded], padlock [body, lit, shaded, rim
## and keyhole], style].
const SKINS: Dictionary[String, Array] = {
	# Braided hemp rope and a wooden lock with iron bands.
	"rope": ["Rope", [Color("D2A15A"), Color("FBE3AE"), Color("6E4518")], [Color("A0703E"), Color("CF9F66"), Color("5E3B1C"), Color("2A1808")], ROPE],
	# Clear ice-glass links and a frosted crystal lock.
	"crystal": ["Crystal", [Color("9FF6FF"), Color("FFFFFF"), Color("2FB8D8")], [Color("B8F7FF"), Color("FFFFFF"), Color("4CC6E0"), Color("0E4A5C")], CRYSTAL],
	# Polished gold links, each set with a ruby, and a gold lock with a
	# ruby keyhole.
	"royal_gold": ["Royal Gold", [Color("FFC93C"), Color("FFF6CF"), Color("B07214")], [Color("F2C14E"), Color("FFF4C4"), Color("A8701C"), Color("8A1424")], ROYAL],
	# Shop: gold and stained-glass butterflies that fly away.
	"butterfly_court": ["Butterfly Court", [Color("F0B93A"), Color("E9DCFF"), Color("8A5CC8")], [Color("8A6BE0"), Color("D9C9FF"), Color("4A2F8A"), Color("F0B93A")], BUTTERFLY],
	# Shop: fire feathers; a firebird rises from the lock.
	"phoenix_flight": ["Phoenix Flight", [Color("FF8A1E"), Color("FFE08A"), Color("B0240C")], [Color("E0521A"), Color("FFC25A"), Color("8A1A08"), Color("F6C343")], PHOENIX],
}
## The Shop item that gives a skin (the others are Vault prizes).
const SHOP_ITEMS: Dictionary[String, String] = {
	"butterfly_court": ShopStore.CHAIN_BUTTERFLY,
	"phoenix_flight": ShopStore.CHAIN_PHOENIX,
}


## Styles that catch the light: a glint travels along their chains.
static func shines(metal: PackedColorArray) -> bool:
	return style_of(metal) in [CRYSTAL, ROYAL] or is_premium(metal)


## True when [param metal] is a premium style, with its own lock and break.
static func is_premium(metal: PackedColorArray) -> bool:
	return PremiumChain.has(style_of(metal))


static func is_shop(id: String) -> bool:
	return SHOP_ITEMS.has(id)


## True when the player bought [param id] in the Shop.
static func is_bought(id: String) -> bool:
	return is_shop(id) and ShopStore.player_has(SHOP_ITEMS[id])


## The skin [param item] (a ShopStore item) gives, or "".
static func of_shop_item(item: String) -> String:
	var id: Variant = SHOP_ITEMS.find_key(item)
	return id if id != null else ""


static func exists(id: String) -> bool:
	return SKINS.has(id)


## What the chains [param theme] comes with are called.
static func theme_chains(theme: Dictionary) -> String:
	match style_of(ArrowTheme.chain_of(theme)):
		INFERNO:
			return "Inferno Energy"
		ECLIPSE:
			return "Total Eclipse"
	return "Theme default"


static func name_of(id: String) -> String:
	return String(SKINS[id][0]) if SKINS.has(id) else "Theme default"


## [param theme] wearing skin [param id] (a copy; the theme itself when
## [param id] is "" or unknown).
static func dress(theme: Dictionary, id: String) -> Dictionary:
	if not SKINS.has(id):
		return theme
	var skin: Array = SKINS[id]
	var dressed := theme.duplicate()
	var chain: Array = (skin[1] as Array).duplicate()
	chain.append(MARKS[skin[3]])
	dressed["chain"] = chain
	dressed["padlock"] = skin[2]
	return dressed


## The link style a chain metal carries (METAL when it has no mark).
static func style_of(metal: PackedColorArray) -> String:
	if metal.size() < 4:
		return METAL
	for style: String in MARKS:
		if absf(MARKS[style].r - metal[3].r) < 0.02 and metal[3].a < 0.01:
			return style
	return METAL
