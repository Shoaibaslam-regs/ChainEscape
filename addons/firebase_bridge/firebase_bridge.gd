@tool
extends EditorPlugin
## Adds the Firebase bridge (android_plugins/firebase_bridge) and the Firebase
## libraries to Android exports that use the Gradle build, and writes the
## Firebase settings for the exported package from google-services.json
## (Firebase reads them as Android resources; no Google services Gradle plugin).

var _export: AndroidExport


func _enter_tree() -> void:
	_export = AndroidExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class AndroidExport extends EditorExportPlugin:
	const AAR := "firebase_bridge/bin/firebase_bridge-release.aar"
	## crashlytics-ndk: crashes inside the engine (C++), not only Java ones.
	const LIBS: PackedStringArray = ["com.google.firebase:firebase-analytics:24.0.0", "com.google.firebase:firebase-crashlytics:21.1.1", "com.google.firebase:firebase-crashlytics-ndk:21.1.1"]
	## Kept outside the project's files (build/ is not committed).
	const SERVICES := "res://build/android/chainescape/google-services.json"
	const VALUES := "res://android/build/res/values/firebase_bridge_values.xml"

	func _get_name() -> String:
		return "FirebaseBridge"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _gradle() -> bool:
		return bool(get_option("gradle_build/use_gradle_build"))

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([AAR]) if _gradle() else PackedStringArray()

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return LIBS if _gradle() else PackedStringArray()

	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		if not get_export_platform() is EditorExportPlatformAndroid or not _gradle():
			return
		var package := String(get_option("package/unique_name"))
		var services: Variant = JSON.parse_string(FileAccess.get_file_as_string(SERVICES))
		if not services is Dictionary:
			push_warning("FirebaseBridge: no %s, analytics left out of the settings" % SERVICES)
			return
		var info: Dictionary = services["project_info"]
		for client: Dictionary in services["client"]:
			if String(client["client_info"]["android_client_info"]["package_name"]) != package:
				continue
			var key := String(client["api_key"][0]["current_key"])
			var values := {
				"google_app_id": String(client["client_info"]["mobilesdk_app_id"]),
				"gcm_defaultSenderId": String(info["project_number"]),
				"google_api_key": key,
				"google_crash_reporting_api_key": key,
				"project_id": String(info["project_id"]),
				"google_storage_bucket": String(info.get("storage_bucket", "")),
				# Crashlytics wants a build id (normally from its Gradle plugin).
				"com.google.firebase.crashlytics.mapping_file_id": String(package + "-" + str(Time.get_unix_time_from_system())).sha256_text().substr(0, 32),
			}
			var xml := "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<!-- Written by addons/firebase_bridge at export, for %s. -->\n<resources>\n" % package
			for name: String in values:
				xml += "    <string name=\"%s\" translatable=\"false\">%s</string>\n" % [name, String(values[name]).xml_escape()]
			xml += "</resources>\n"
			DirAccess.make_dir_recursive_absolute(VALUES.get_base_dir())
			var file := FileAccess.open(VALUES, FileAccess.WRITE)
			file.store_string(xml)
			file.close()
			return
		push_warning("FirebaseBridge: %s is not in google-services.json" % package)
