extends Logger
## Telemetry's error counter (Godot 4.5+ Logger). May be called from any thread: hand over with call_deferred.


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
		error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		Telemetry.warning.call_deferred()
		return
	var text := "%s (%s:%d %s)" % [rationale if rationale != "" else code, file.get_file(), line, function]
	Telemetry.error.call_deferred(text)


func _log_message(_message: String, _error: bool) -> void:
	pass
