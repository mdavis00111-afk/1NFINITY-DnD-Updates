extends RefCounted
## Shared read snapshot. Writers publish invalidation only after a successful save.
const PATH = "user://settings.cfg"
static var snapshot: ConfigFile

static func get_value(section: String, key: String, fallback: Variant) -> Variant:
	if snapshot == null:
		var loaded = ConfigFile.new()
		if loaded.load(PATH) == OK:
			snapshot = loaded
		else:
			return fallback
	var value = snapshot.get_value(section, key, fallback)
	if value is Array or value is Dictionary:
		return value.duplicate(true)
	return value

static func save(config: ConfigFile) -> Error:
	var error = config.save(PATH)
	if error == OK:
		snapshot = null
	return error
