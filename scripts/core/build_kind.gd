class_name BuildKind
extends RefCounted
## Which game this is. The export preset decides it with a custom feature:
## - "everything_unlocked": the tester's game, where every theme, skin,
##   frame, avatar, Vault prize and Shop item is open;
## - "player_like": locked as players get it, with no test tools in Settings.
## Without either (the editor, the tests) it is locked, with the test tools.

const UNLOCKED := "everything_unlocked"
const PLAYER_LIKE := "player_like"


static func is_unlocked() -> bool:
	return OS.has_feature(UNLOCKED)


static func has_test_tools() -> bool:
	return OS.is_debug_build() and not OS.has_feature(PLAYER_LIKE)
