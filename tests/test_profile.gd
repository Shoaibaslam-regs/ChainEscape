extends TestSuite
## The saved profile (player name).


func test_names_are_cleaned() -> void:
	check_eq(ProfileStore.clean_name("  Ali   Raza "), "Ali Raza", "spaces tidied")
	check_eq(ProfileStore.clean_name("Escape<>Artist!"), "EscapeArtist", "symbols dropped")
	check_eq(ProfileStore.clean_name("a"), "", "too short")
	check_eq(ProfileStore.clean_name("ABCDEFGHIJKLMNOPQRSTUVWXYZ"), "ABCDEFGHIJKLMNOP", "at most 16 characters")
	check_eq(ProfileStore.clean_name("علی رضا"), "علی رضا", "Arabic-script names are kept")
	check_eq(ProfileStore.clean_name("Ali 😀"), "Ali", "emoji dropped (the font has none)")


func test_profile_saves_and_survives_bad_files() -> void:
	var path := temp_save_path("profile_store")
	var store := ProfileStore.new(path)
	store.load_profile()
	check_eq(store.player_name, ProfileStore.DEFAULT_NAME, "default name")
	check(store.set_player_name("Shoaib"), "a good name is accepted")
	var again := ProfileStore.new(path)
	again.load_profile()
	check_eq(again.player_name, "Shoaib", "the name is saved")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[profile]\nname=42\n")
	file.close()
	again.load_profile()
	check_eq(again.player_name, ProfileStore.DEFAULT_NAME, "a bad value falls back to the default name")
	remove_file(path)
