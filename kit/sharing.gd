class_name Sharing
extends RefCounted
## Hands text to the phone's share sheet. Anywhere else, or if that fails, it goes to the clipboard.


## Returns true when the share sheet opened, false when the text was copied instead.
static func share(text: String) -> bool:
	if _share_android(text):
		return true
	DisplayServer.clipboard_set(text)
	return false


static func _share_android(text: String) -> bool:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return false
	var activity: Variant = Engine.get_singleton("AndroidRuntime").call("getActivity")
	var intents: Variant = JavaClassWrapper.wrap("android.content.Intent")
	if activity == null or intents == null:
		return false
	var intent: Variant = intents.Intent()
	intent.setAction(intents.ACTION_SEND)
	intent.putExtra(intents.EXTRA_TEXT, text)
	intent.setType("text/plain")
	activity.startActivity(intent)
	return JavaClassWrapper.get_exception() == null
