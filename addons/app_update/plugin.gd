@tool
extends EditorPlugin
## Adds the bridge from native/app_update and the Play library to Gradle exports.
## Exports without Gradle ignore both, so that game has no AppUpdate singleton.

var _export: BridgeExport = BridgeExport.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


class BridgeExport:
	extends EditorExportPlugin

	## Relative to res://addons. Built by tools/build_release.sh.
	const AAR: String = "app_update/bin/app_update.aar"
	## Keep in step with native/app_update/build.gradle.kts.
	const PLAY_LIBRARY: String = "com.google.android.play:app-update:2.1.0"


	func _get_name() -> String:
		return "AppUpdate"


	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid


	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		if not FileAccess.file_exists("res://addons/" + AAR):
			push_error("No %s. Export with tools/build_release.sh, which builds it." % AAR)
		return PackedStringArray([AAR])


	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([PLAY_LIBRARY])
