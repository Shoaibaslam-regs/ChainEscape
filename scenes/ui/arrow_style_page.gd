class_name ArrowStylePage
extends Control
## Settings → Arrow style: a bar of four icon tabs, Theme (tiles), Trail and
## Chains (rows) and Locks, with the choices under it. A tap on something
## owned puts it on at once; a locked one shows what opens it. The bar at the
## bottom names what was last tapped, and PREVIEW shows it on a full board.

signal back_requested
## Something was put on (already saved).
signal style_changed
## PREVIEW: show what was last tapped ([param id], "" = the theme's own) on a
## full board dressed as [param look].
signal preview_requested(tab: Tab, id: String, look: Dictionary)

enum Tab { THEME, TRAIL, CHAINS, LOCKS }

const TAB_WORDS: Array[String] = ["Theme", "Trail", "Chains", "Locks"]
const TAB_ICONS: Array[Texture2D] = [
	preload("res://assets/icons/theme_icon.svg"),
	preload("res://assets/icons/trail_icon.svg"),
	preload("res://assets/icons/chains_icon.svg"),
	preload("res://assets/icons/locks_icon.svg"),
]
const TAB_KINDS: Array[String] = [VaultTrack.KIND_THEME, VaultTrack.KIND_TRAIL, VaultTrack.KIND_SKIN, VaultTrack.KIND_BREAK]
const NOTES: Array[String] = [
	"Every first clear earns points toward the next theme.",
	"Locked ones are found in Vault chests.",
	"Locked ones are in Vault chests or the Shop.",
	"Locked ones are found in Vault chests.",
]
## Rarity words on light cards (dark mode keeps the Vault's own colours).
const RARITY_INK: Dictionary[String, Color] = {
	"common": Color("3F6E92"), "rare": Color("7A3FC4"), "epic": Color("7A3FC4"), "legendary": Color("9C6B1C"),
}
const TABS_HEIGHT := IconTabs.HEIGHT / DesignKit.K
const FOOT_HEIGHT := 78.0
const TILE_HEIGHT := 116.0
const ROW_HEIGHT := 82.0
const GAP := 10.0
const INNER := 358.0

## Plays the equip sound, if set (SettingsPanel).
var feedback: Feedback
var _settings: SettingsStore
var _profile: ProfileStore
var _points := 0
var _owned := PackedStringArray()
var _tab: Tab = Tab.THEME
## The last tap on each tab ("" = the theme's own).
var _shown: Array[String] = [ArrowTheme.DEFAULT_ID, "", "", ""]

var _guard := TapGuard.new()
var _canvas := Control.new()
var _back: Button
var _points_label: Label
var _points_pill: Panel
var _foot: Panel
var _foot_canvas := Control.new()
var _name: Label
var _status: Label
var _preview_button: Button
## The same bar as Customize's.
var _tabs := IconTabs.new()
var _gifts: Array[GiftBadge] = []
var _scroll := ScrollContainer.new()
var _pages: Array[Control] = []
## Per tab: id → its tile.
var _tiles: Array[Dictionary] = [{}, {}, {}, {}]
var _lock_previews: Array[LockBreak] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_guard)
	var background := (load("res://scenes/ui/screen_background.tscn") as PackedScene).instantiate() as Control
	background.name = "PageBackground"
	add_child(background)
	_canvas.name = "Page"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_build_header()
	_build_tabs()
	_build_scroll()
	_build_foot()
	_build_themes()
	_build_trails()
	_build_chains()
	_build_locks()
	resized.connect(_fit)
	visibility_changed.connect(_run_previews)
	_fit()


# --- For Settings and the tests -----------------------------------------------

func open(settings: SettingsStore, points: int, profile: ProfileStore, owned: PackedStringArray) -> void:
	_settings = settings
	_points = points
	_profile = profile
	_owned = owned
	_shown = [_theme()["id"], get_chosen(Tab.TRAIL), get_chosen(Tab.CHAINS), get_chosen(Tab.LOCKS)]
	refresh_gifts()
	show_tab(_tab)


## Something was bought: the tiles show it, what was last tapped stays.
func refresh() -> void:
	_refresh()


func show_tab(tab: Tab) -> void:
	_tab = tab
	for index: int in _pages.size():
		_pages[index].visible = index == tab
	_tabs.choose(tab)
	_scroll.scroll_vertical = 0
	_refresh()


func get_tab() -> Tab:
	return _tab


func get_tile(tab: Tab, id: String) -> Button:
	return _tiles[tab].get(id)


## A tap on a tile (tests use this like a player's).
func choose(tab: Tab, id: String) -> void:
	_on_tile(tab, id)


func get_shown_name() -> String:
	return _name.text


## The line under the name: "In use", "580 points to go", "In the Shop"...
func get_status() -> String:
	return _status.text


func get_tab_gifts() -> Array[GiftBadge]:
	return _gifts


func get_back_button() -> Button:
	return _back


func get_preview_button() -> Button:
	return _preview_button


# --- What is owned and worn ---------------------------------------------------

func _theme() -> Dictionary:
	return ArrowTheme.resolve(_settings.arrow_theme, _points) if _settings != null else ArrowTheme.THEMES[0]


func owns(tab: Tab, id: String) -> bool:
	if tab == Tab.THEME:
		return ArrowTheme.is_unlocked(id, _points)
	return id.is_empty() or _owned.has(id) or ChainSkin.is_bought(id)


## What is in use on [param tab] ("" = the theme's own).
func get_chosen(tab: Tab) -> String:
	if tab == Tab.THEME:
		return _theme()["id"]
	if _profile == null:
		return ""
	var id := ""
	match tab:
		Tab.TRAIL:
			id = _profile.trail_id
		Tab.CHAINS:
			id = _profile.chain_skin_id
		Tab.LOCKS:
			# A premium chain skin starts with its own break.
			_profile.premium_worn = _wears_premium()
			id = _profile.lock_choice()
	return id if owns(tab, id) else ""


func _wears_premium() -> bool:
	return ChainSkin.is_premium(ArrowTheme.chain_of(_dressed()))


## The theme in use, wearing the chain skin in use.
func _dressed() -> Dictionary:
	return ChainSkin.dress(_theme(), get_chosen(Tab.CHAINS))


func _name_of(tab: Tab, id: String) -> String:
	if tab == Tab.THEME:
		return ArrowTheme.find(id)["name"]
	if id.is_empty():
		return "Skin's own" if tab == Tab.LOCKS and _wears_premium() else "Theme default"
	match tab:
		Tab.TRAIL:
			return TrailFx.name_of(id)
		Tab.CHAINS:
			return ChainSkin.name_of(id)
	return LockBreak.name_of(id).replace("Gold Coin Burst", "Coin Burst")


func _rarity(id: String) -> String:
	return String(VaultTrack.prize(id)["rarity"])


## The small line under a tile's name, and its colour.
func _note_of(tab: Tab, id: String) -> Array:
	var theme := _theme()
	if tab == Tab.THEME:
		if id == theme["id"]:
			return ["In use", DesignKit.MUTED]
		if owns(tab, id):
			return ["Open", DesignKit.MUTED]
		var other := ArrowTheme.find(id)
		return ["In the Shop" if ArrowTheme.is_shop(other) else "%s points" % SkinUnlockPanel._thousands(int(other["points"])), DesignKit.MUTED]
	if not id.is_empty():
		if ChainSkin.is_shop(id):
			return ["From the Shop" if owns(tab, id) else "In the Shop", DesignKit.KICKER]
		var key := _rarity(id)
		return [VaultTrack.RARITY_NAMES[key], [RARITY_INK.get(key, Color("9C6B1C")), VaultTrack.RARITY_COLORS[key]]]
	match tab:
		Tab.TRAIL:
			if not ArrowTheme.exit_trail_of(theme).is_empty():
				return ["Comes with %s" % theme["name"], DesignKit.MUTED]
			return ["Rocket flame" if ArrowTheme.style_of(theme) == "rocket" else "No trail with %s" % theme["name"], DesignKit.MUTED]
		Tab.CHAINS:
			var own := ChainSkin.theme_chains(theme)
			return ["Comes with %s" % theme["name"] if own == "Theme default" else own, DesignKit.MUTED]
	return ["Breaks its own way" if _wears_premium() else "The lock just opens", DesignKit.MUTED]


# --- Taps ---------------------------------------------------------------------

func _on_tile(tab: Tab, id: String) -> void:
	if _settings == null:
		return
	_shown[tab] = id
	if GiftBadge.is_new(id):
		GiftBadge.seen(id)
		refresh_gifts()
	if not owns(tab, id):
		_refresh()
		return
	if id != get_chosen(tab):
		if feedback != null:
			feedback.play(Feedback.Sound.EQUIP)
		Analytics.event("equip", {"item_id": id, "kind": ["theme", "trail", "chain", "lock_break"][clampi(int(tab), 0, 3)], "from": "settings"})
	match tab:
		Tab.THEME:
			_settings.arrow_theme = id
			_settings.save_settings()
		Tab.TRAIL:
			if _profile != null:
				_profile.set_trail(id)
		Tab.CHAINS:
			if _profile != null:
				_profile.set_chain_skin(id)
		Tab.LOCKS:
			if _profile != null:
				get_chosen(tab)
				_profile.set_lock_break(id)
	_refresh()
	# An open level takes it right away.
	style_changed.emit()


## The tabs' counts and the gift on each new prize's tile.
func refresh_gifts() -> void:
	for index: int in _gifts.size():
		_gifts[index].count = GiftBadge.count_of([TAB_KINDS[index]])
	for tab: int in range(0, 4):
		for id: String in _tiles[tab]:
			var tile := _tiles[tab][id] as Control
			var badge := tile.get_node_or_null("GiftBadge") as GiftBadge
			if GiftBadge.is_new(id) and badge == null:
				GiftBadge.attach(tile, 30.0, true, true)
			elif not GiftBadge.is_new(id) and badge != null:
				badge.queue_free()


# --- Showing it ---------------------------------------------------------------

func _refresh() -> void:
	if _settings == null:
		return
	_points_label.text = "%s points" % SkinUnlockPanel._thousands(_points)
	_hug(_points_pill, _points_label, INNER + 16.0, 12.0)
	for id: String in _tiles[_tab]:
		_dress_tile(_tab, id)
	_show_preview()
	_run_previews()


func _dress_tile(tab: Tab, id: String) -> void:
	var tile := _tiles[tab][id] as Button
	var used := id == get_chosen(tab)
	var owned := owns(tab, id)
	var tapped := id == _shown[tab]
	var style := DesignKit.box(DesignKit.TILE, DesignKit.EDGE, 18)
	if used:
		style = DesignKit.box(DesignKit.CREAM, DesignKit.GOLD, 18, 2)
	elif tapped:
		style = DesignKit.box([Color("FFF8E8"), Color("211D15")], DesignKit.GOLD, 18, 1.5)
	DesignKit.dress(tile, style)
	(tile.get_node("Tick") as Control).visible = used
	(tile.get_node("Lock") as Control).visible = not owned
	(tile.get_node("Art") as Control).modulate.a = 1.0 if owned or tapped else 0.5
	(tile.get_node("Name") as Label).text = _name_of(tab, id)
	var note := _note_of(tab, id)
	var label := tile.get_node("Note") as Label
	label.text = note[0]
	DesignKit.ink(label, note[1])
	var art := tile.get_node("Art") as Control
	var show := art as TrailShow
	if show != null:
		show.kind = id if not id.is_empty() else ArrowTheme.exit_trail_of(_theme())
		show.show_theme(_theme())
	art.queue_redraw()


## The bar at the bottom: what was last tapped and its state.
func _show_preview() -> void:
	var id := _shown[_tab]
	_name.text = _name_of(_tab, id)
	var theme := ArrowTheme.find(id) if _tab == Tab.THEME else _theme()
	var words := "In use"
	if not owns(_tab, id):
		if _tab == Tab.THEME and not ArrowTheme.is_shop(theme):
			words = "%s points to go" % SkinUnlockPanel._thousands(maxi(int(theme["points"]) - _points, 0))
		elif _tab == Tab.THEME or ChainSkin.is_shop(id):
			words = "In the Shop"
		else:
			words = "Found in Vault chests"
	_status.text = words


## What PREVIEW shows: the theme last tapped, or the theme in use wearing the
## trail, chains or lock break last tapped.
func _look() -> Dictionary:
	var id := _shown[_tab]
	if _tab == Tab.THEME:
		return ChainSkin.dress(ArrowTheme.find(id), get_chosen(Tab.CHAINS))
	var look := ChainSkin.dress(_theme(), id if _tab == Tab.CHAINS else get_chosen(Tab.CHAINS)).duplicate()
	if _tab == Tab.TRAIL and not id.is_empty():
		look["exit_trail"] = id
	look["lock_break"] = id if _tab == Tab.LOCKS else get_chosen(Tab.LOCKS)
	return look


## Only what is on the screen moves.
func _run_previews() -> void:
	var calm := _settings != null and _settings.reduced_motion
	var here := is_visible_in_tree()
	for preview: LockBreak in _lock_previews:
		preview.set_process(here and _tab == Tab.LOCKS and not calm)
	for tile: Button in _tiles[Tab.TRAIL].values():
		(tile.get_node("Art") as TrailShow).moving = not calm
	var dressed := _dressed()
	var premium := ChainSkin.is_premium(ArrowTheme.chain_of(dressed))
	for preview: LockBreak in _lock_previews:
		preview.body_metal = ArrowTheme.padlock_of(dressed)
		preview.shackle_metal = ArrowTheme.chain_of(dressed)
		if preview.style in [LockBreak.DEFAULT, LockBreak.OWN]:
			preview.style = LockBreak.OWN if premium else LockBreak.DEFAULT
		preview.queue_redraw()


# --- Layout -------------------------------------------------------------------

## The tabs sit right under the heading, the tiles scroll below them and the
## preview bar stays at the bottom.
func _fit() -> void:
	if size.x <= 0.0 or _back == null:
		return
	var fit := DesignKit.fit_of(size.x)
	_canvas.scale = Vector2(fit, fit)
	_canvas.position.x = (size.x - DesignKit.px(DesignKit.WIDTH) * fit) * 0.5
	var tall := size.y / (DesignKit.K * fit)
	var top := DesignKit.top_of(tall)
	_back.position.y = DesignKit.px(top)
	DesignKit.set_y(_canvas.get_node("Title") as Label, top)
	_points_pill.position.y = DesignKit.px(top + 9)
	var y := top + 64
	_tabs.position.y = DesignKit.px(y)
	_scroll.position = Vector2(0, DesignKit.px(y + TABS_HEIGHT))
	_scroll.size = Vector2(DesignKit.px(DesignKit.WIDTH), DesignKit.px(maxf(tall - y - TABS_HEIGHT - FOOT_HEIGHT, 60)))
	_foot.size = Vector2(size.x, DesignKit.px(FOOT_HEIGHT) * fit)
	_foot.position = Vector2(0, size.y - _foot.size.y)
	_foot_canvas.scale = Vector2(fit, fit)
	_foot_canvas.position.x = _canvas.position.x


## A pill as wide as its words, its right end at [param right].
func _hug(pill: Panel, label: Label, right: float, pad: float) -> void:
	var wide := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	pill.size.x = wide + DesignKit.px(pad * 2.0)
	label.position.x = 0.0
	label.size.x = pill.size.x
	pill.position.x = DesignKit.px(right) - pill.size.x


# --- Building -----------------------------------------------------------------

func _build_header() -> void:
	_back = DesignKit.back_button("StyleBack")
	_canvas.add_child(_back)
	_back.position.x = DesignKit.px(16)
	_back.pressed.connect(back_requested.emit)
	var title := DesignKit.text("Arrow style", 900, 28, DesignKit.INK)
	title.name = "Title"
	DesignKit.line(title, 76, 46, 210, 46, _canvas)
	_points_pill = DesignKit.panel(DesignKit.box(DesignKit.CREAM, Color.TRANSPARENT, 14))
	DesignKit.place(_points_pill, 289, 55, 85, 28, _canvas)
	_points_label = DesignKit.text("", 800, 13, DesignKit.CREAM_INK)
	DesignKit.line(_points_label, 0, 0, 85, 28, _points_pill, HORIZONTAL_ALIGNMENT_CENTER)


## Like the Shop preview's buy bar: the name and state, and PREVIEW.
func _build_foot() -> void:
	var box := DesignKit.box(DesignKit.TILE, DesignKit.EDGE, 0)
	box.set_border_width_all(0)
	box.border_width_top = 2
	_foot = DesignKit.panel(box)
	_foot.name = "PreviewBar"
	_foot.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_foot)
	_foot_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot.add_child(_foot_canvas)
	_name = DesignKit.text("", 900, 18, DesignKit.INK)
	_name.name = "ShownName"
	DesignKit.line(_name, 20, 18, 190, 22, _foot_canvas)
	_status = DesignKit.text("", 700, 12, DesignKit.MUTED)
	_status.name = "Status"
	DesignKit.line(_status, 20, 43, 190, 15, _foot_canvas)
	_preview_button = DesignKit.button("PreviewThemeButton", DesignKit.box(DesignKit.GOLD, Color.TRANSPARENT, 18))
	DesignKit.place(_preview_button, 224, 14, 150, 50, _foot_canvas)
	DesignKit.line(DesignKit.text("PREVIEW", 900, 16, DesignKit.GOLD_INK, 0.6), 0, 0, 150, 50, _preview_button, HORIZONTAL_ALIGNMENT_CENTER)
	_preview_button.pressed.connect(func() -> void: preview_requested.emit(_tab, _shown[_tab], _look()))


func _build_tabs() -> void:
	_tabs.name = "Tabs"
	DesignKit.place(_tabs, 16, 346, INNER, TABS_HEIGHT, _canvas)
	for index: int in TAB_WORDS.size():
		var button := Button.new()
		_tabs.add_tab(button, TAB_WORDS[index], TAB_ICONS[index])
		button.pressed.connect(show_tab.bind(index as Tab))
		_gifts.append(GiftBadge.attach(button, 37.0))


func _build_scroll() -> void:
	_scroll.name = "Options"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	_canvas.add_child(_scroll)
	_canvas.move_child(_scroll, 0)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_PASS
	stack.add_theme_constant_override("separation", 0)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(stack)
	for index: int in TAB_WORDS.size():
		var page := Control.new()
		page.name = TAB_WORDS[index] + "Page"
		page.mouse_filter = Control.MOUSE_FILTER_PASS
		stack.add_child(page)
		_pages.append(page)


## Closes a page: the note under its last tile, at [param y].
func _end_page(tab: Tab, y: float) -> void:
	var note := DesignKit.text(NOTES[tab], 700, 12, DesignKit.MUTED)
	DesignKit.line(note, 16, y + 4, INNER, 16, _pages[tab], HORIZONTAL_ALIGNMENT_CENTER)
	_pages[tab].custom_minimum_size = Vector2(0, DesignKit.px(y + 44))


## A square tile: the art, the name and a note under it.
func _tile(tab: Tab, id: String, slot: int, y: float, art: Control) -> Button:
	var wide := (INNER - GAP * 2.0) / 3.0
	var tile := _button(tab, id)
	DesignKit.place(tile, 16 + (wide + GAP) * (slot % 3), y, wide, TILE_HEIGHT, _pages[tab])
	art.name = "Art"
	DesignKit.place(art, (wide - 56) * 0.5, 13, 56, 56, tile)
	var label := DesignKit.text("", 800, 13, DesignKit.INK)
	label.name = "Name"
	DesignKit.line(label, 3, 72, wide - 6, 18, tile, HORIZONTAL_ALIGNMENT_CENTER)
	var note := DesignKit.text("", 700, 11, DesignKit.MUTED)
	note.name = "Note"
	DesignKit.line(note, 3, 89, wide - 6, 15, tile, HORIZONTAL_ALIGNMENT_CENTER)
	_marks(tile, wide - 29, 7)
	return tile


## A wide row: the name and a note on the left, the art on the right.
func _row(tab: Tab, id: String, y: float, art: Control) -> Button:
	var tile := _button(tab, id)
	DesignKit.place(tile, 16, y, INNER, ROW_HEIGHT, _pages[tab])
	art.name = "Art"
	DesignKit.place(art, 151, 11, 160, 60, tile)
	var label := DesignKit.text("", 800, 15, DesignKit.INK)
	label.name = "Name"
	DesignKit.line(label, 17, 22, 134, 20, tile)
	var note := DesignKit.text("", 700, 12, DesignKit.MUTED)
	note.name = "Note"
	DesignKit.line(note, 17, 42, 134, 17, tile)
	_marks(tile, 321, 30)
	return tile


func _button(tab: Tab, id: String) -> Button:
	var tile := DesignKit.button("%s_%s" % [TAB_WORDS[tab], id if not id.is_empty() else "default"])
	tile.clip_contents = true
	_guard.tap(tile, _on_tile.bind(tab, id))
	_tiles[tab][id] = tile
	return tile


func _marks(tile: Button, x: float, y: float) -> void:
	for tick: bool in [true, false]:
		var mark := DesignKit.mark("Tick" if tick else "Lock", tick)
		mark.position = Vector2(DesignKit.px(x), DesignKit.px(y))
		tile.add_child(mark)


func _build_themes() -> void:
	var y := 14.0
	for index: int in ArrowTheme.THEMES.size():
		var theme := ArrowTheme.THEMES[index]
		var art := ThemeSwatch.new()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.art_only = true
		art.custom_minimum_size = Vector2.ZERO
		art.colors = ArrowTheme.colors_of(theme)
		if theme.has("icon"):
			art.icon_texture = load(theme["icon"])
		_tile(Tab.THEME, theme["id"], index, y + (TILE_HEIGHT + GAP) * floorf(index / 3.0), art)
	_end_page(Tab.THEME, y + (TILE_HEIGHT + GAP) * ceilf(ArrowTheme.THEMES.size() / 3.0))


func _build_trails() -> void:
	var ids: Array[String] = [""]
	for trail: Dictionary in TrailFx.VAULT_TRAILS:
		ids.append(trail["id"])
	var y := 14.0
	for id: String in ids:
		var show := TrailShow.new()
		show.half = DesignKit.px(17)
		show.at = Vector2(0.86, 0.5)
		show.time = 0.37 * y
		_row(Tab.TRAIL, id, y, show)
		y += ROW_HEIGHT + GAP
	_end_page(Tab.TRAIL, y)


func _build_chains() -> void:
	var ids: Array[String] = [""]
	ids.append_array(ChainSkin.SKINS.keys())
	var y := 14.0
	for id: String in ids:
		var art := Control.new()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.draw.connect(_draw_chain.bind(art, id))
		_row(Tab.CHAINS, id, y, art)
		y += ROW_HEIGHT + GAP
	_end_page(Tab.CHAINS, y)


## A padlock with a piece of its chain (the theme's own for "").
func _draw_chain(art: Control, id: String) -> void:
	var theme := ChainSkin.dress(_theme(), id)
	var chain := ArrowTheme.chain_of(theme)
	var cell := art.size.y * 1.15
	var lock := Vector2(art.size.x * 0.26, art.size.y * 0.5)
	ChainLayer.draw_chain(art, lock - Vector2(cell * ChainLayer.END_INSET_CELLS, 0), Vector2(art.size.x, lock.y), cell, chain)
	Stamp.draw_badge(art, Stamp.padlock_badge(ArrowTheme.padlock_of(theme), chain), lock, cell * 0.0135, 1.0)


func _build_locks() -> void:
	var y := 14.0
	_row(Tab.LOCKS, "", y, _lock_art(LockBreak.DEFAULT))
	y += ROW_HEIGHT + GAP
	var slot := 0
	for id: String in LockBreak.STYLES:
		_tile(Tab.LOCKS, id, slot, y + (TILE_HEIGHT + GAP) * floorf(slot / 3.0), _lock_art(id))
		slot += 1
	_end_page(Tab.LOCKS, y + (TILE_HEIGHT + GAP) * ceilf(slot / 3.0))


## The padlock breaking over and over.
func _lock_art(id: String) -> Control:
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var effect := LockBreak.new()
	effect.style = id
	effect.loop = true
	effect.particle_seed = 11 + _lock_previews.size()
	effect.set_process(false)
	stage.add_child(effect)
	_lock_previews.append(effect)
	stage.resized.connect(func() -> void:
		effect.position = stage.size * 0.5
		effect.cell_size = minf(stage.size.x, stage.size.y) * 1.9)
	return stage
