class_name AppUpdater
extends RefCounted
## Where an app update stands, without saying which store it comes from. This base class never
## finds one, so it serves every build that has no store behind it.

signal changed

enum State { NONE, AVAILABLE, DOWNLOADING, READY_TO_INSTALL, FAILED }

var state: State = State.NONE
## True when the waiting update is urgent, so the prompt offers no Later.
var required: bool = false


## Asks the store for an update. The answer comes later as a state change, or not at all.
func check() -> void:
	pass


## Starts the waiting update, or tries a failed one again.
func update() -> void:
	pass


## Restarts the game into a downloaded update.
func restart() -> void:
	pass


## The player closed the prompt.
func later() -> void:
	pass


func _set_state(to: State) -> void:
	if state != to:
		state = to
		changed.emit()
