extends RefCounted

## Saved progress (308): where each player got to, so they can carry on later: the level reached, lives, score and
## difficulty, kept per account on this device ("guest" without a login). Saved after every level; a game over
## clears it.

const FILE = "user://numnom_progress.cfg"

static func _who(account:String) -> String:
	return account if account != "" else "guest"

## {difficulty, level, lives, score}, or {} if account has nothing saved.
static func load_for(account:String, file:String = FILE) -> Dictionary:
	var cfg = ConfigFile.new()
	if cfg.load(file) != OK or !cfg.has_section(_who(account)):
		return {}
	var out = {}
	for k in ["difficulty", "level", "lives", "score", "saved_at"]:
		out[k] = cfg.get_value(_who(account), k, null)
	return out if out.level != null else {}

static func save_for(account:String, state:Dictionary, file:String = FILE) -> void:
	var cfg = ConfigFile.new()
	cfg.load(file)
	for k in ["difficulty", "level", "lives", "score"]:
		cfg.set_value(_who(account), k, state.get(k))
	cfg.set_value(_who(account), "saved_at", int(Time.get_unix_time_from_system()))
	cfg.save(file)

static func clear_for(account:String, file:String = FILE) -> void:
	var cfg = ConfigFile.new()
	if cfg.load(file) == OK and cfg.has_section(_who(account)):
		cfg.erase_section(_who(account))
		cfg.save(file)
