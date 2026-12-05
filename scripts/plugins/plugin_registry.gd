extends Node
## Hook registry foundation for future trusted GDScript plugins.

var _hooks: Dictionary = {}
var _plugin_metadata: Dictionary = {}

func register_plugin(plugin_id: String, metadata: Dictionary = {}) -> bool:
	if plugin_id.is_empty() or _plugin_metadata.has(plugin_id):
		return false
	_plugin_metadata[plugin_id] = metadata.duplicate(true)
	return true

func register_hook(plugin_id: String, hook_name: String, callback: Callable) -> bool:
	if not _plugin_metadata.has(plugin_id) or not callback.is_valid():
		return false
	if not _hooks.has(hook_name):
		_hooks[hook_name] = []
	_hooks[hook_name].append({"plugin_id": plugin_id, "callback": callback})
	return true

func call_hook(hook_name: String, payload: Dictionary = {}) -> Array:
	var results: Array = []
	for entry in _hooks.get(hook_name, []):
		var callback: Callable = entry["callback"]
		if callback.is_valid():
			results.append(callback.call(payload.duplicate(true)))
	return results

func get_plugins() -> Dictionary:
	return _plugin_metadata.duplicate(true)
