class_name PlayUpdater
extends AppUpdater
## Updates from Google Play, over the AppUpdate Android plugin (native/app_update).
## The plugin only reports and starts updates. Every choice is made here.

const PLUGIN: String = "AppUpdate"
const IMMEDIATE_PRIORITY: int = 4
const LATER_SECONDS: int = 3 * 24 * 60 * 60

enum Kind { NONE, FLEXIBLE, IMMEDIATE }

var _plugin: Object
var _kind: Kind = Kind.NONE
var _version_code: int = 0
## The version turned down since the game started.
var _declined: int = 0


func _init(plugin: Object) -> void:
	_plugin = plugin
	_plugin.connect("checked", _on_checked)
	_plugin.connect("progressed", _on_progressed)


## Immediate only for an urgent update, flexible for all others.
static func kind_for(priority: int, flexible_ok: bool, immediate_ok: bool) -> Kind:
	if priority >= IMMEDIATE_PRIORITY and immediate_ok:
		return Kind.IMMEDIATE
	return Kind.FLEXIBLE if flexible_ok else Kind.NONE


## False for three days after Later, unless a newer version is out. A clock set back ends the wait.
static func may_offer(version_code: int, later_code: int, later_at: int, now: int) -> bool:
	return version_code > later_code or now < later_at or now - later_at >= LATER_SECONDS


func check() -> void:
	_plugin.call("check")


func update() -> void:
	_start(_kind == Kind.IMMEDIATE)


func restart() -> void:
	_plugin.call("complete")


## A downloaded update asks again at the next start. The others wait three days.
func later() -> void:
	_declined = _version_code
	if state != State.READY_TO_INSTALL and not required:
		Save.set_update_later(_version_code, _now())
	_set_state(State.NONE)


func _start(immediate: bool) -> void:
	if immediate:
		Save.set_value("update_immediate_code", _version_code)
	_set_state(State.DOWNLOADING)
	_plugin.call("start", immediate)


func _on_checked(status: String, version_code: int, priority: int, flexible_ok: bool, immediate_ok: bool) -> void:
	# An update the player has started reports its own end, so a new check must not hide it.
	var busy: bool = state == State.DOWNLOADING or state == State.FAILED
	if busy and (status == "available" or status == "none"):
		return
	_version_code = version_code
	match status:
		"available":
			_kind = kind_for(priority, flexible_ok, immediate_ok)
			required = _kind == Kind.IMMEDIATE
			var offer: bool = required or may_offer(version_code, int(Save.get_value("update_later_code", 0)),
					int(Save.get_value("update_later_at", 0)), _now())
			_set_state(State.AVAILABLE if offer and _kind != Kind.NONE and version_code != _declined else State.NONE)
		"in_progress":
			var was_immediate: bool = version_code == int(Save.get_value("update_immediate_code", 0))
			_kind = Kind.IMMEDIATE if was_immediate and immediate_ok else Kind.FLEXIBLE
			required = _kind == Kind.IMMEDIATE
			if required:
				_start(true)
			else:
				_set_state(State.DOWNLOADING)
		"downloaded":
			_set_state(State.NONE if version_code == _declined else State.READY_TO_INSTALL)
		_:
			_set_state(State.NONE)


func _on_progressed(status: String) -> void:
	match status:
		"downloading":
			_set_state(State.DOWNLOADING)
		"downloaded":
			_set_state(State.READY_TO_INSTALL)
		"cancelled":
			later()
		"failed":
			_set_state(State.FAILED)


func _now() -> int:
	return int(Time.get_unix_time_from_system())
